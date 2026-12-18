import Foundation
import OSLog

private let apiAuthLog = Logger(subsystem: "com.triptrack", category: "api-auth")

@MainActor
final class APIClient {
    static let shared = APIClient()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder
    private let tokenStore: TokenStore
    private let logger = APILogger()
    private var refreshTask: Task<Void, Error>?

    /// Invoked when the session is definitively dead: the refresh token was
    /// rejected, the keychain has no refresh token, or a freshly-refreshed
    /// access token still bounces. Injected so tests can observe session
    /// death without triggering the real flow. The default is the SOFT
    /// expiry — `AuthService.sessionExpired()` keeps every byte of local
    /// data (trips, sync queue, Cloud Sync consent, display name) and asks
    /// for a fresh SIWA sign-in, unlike the old destructive `forceSignOut`
    /// that wiped the queue and stranded never-uploaded trips.
    var sessionDeathHandler: @MainActor () -> Void = { AuthService.shared.sessionExpired() }

    /// Обратная сторона `sessionDeathHandler`: рефреш прошёл. Мягкая смерть
    /// сессии оставляет refresh-токен в keychain (сервер держит осиротевший
    /// токен к повтору 30 суток), и первый же удачный рефреш обязан снять
    /// «войдите снова» молча. Инъекция — ради наблюдения в тестах.
    var sessionRecoveryHandler: @MainActor () -> Void = { AuthService.shared.sessionRecovered() }

    /// Backoff schedule for the background refresh recovery armed after a
    /// TRANSIENT refresh failure (timeout / connection loss). Internal so
    /// tests can shrink the delays. See `scheduleRefreshRecovery`.
    var refreshRecoveryDelays: [Duration] = [.seconds(5), .seconds(30), .seconds(120)]
    private var refreshRecoveryTask: Task<Void, Never>?
    /// Bumped on every successful refresh — an armed recovery loop compares
    /// it against the value captured at arm time and stands down when some
    /// other path already fixed the session.
    private var refreshSuccessEpoch = 0
    /// Bumped by `sessionBoundaryCrossed()` on sign-out, soft expiry, and
    /// sign-in. A refresh (or recovery attempt) started before the boundary
    /// must not apply its result after it: a stale in-flight refresh
    /// resolving after a sign-out + fresh sign-in would otherwise clobber
    /// the NEW session's tokens or soft-expire the new session.
    private var sessionGeneration = 0

    /// Called by AuthService whenever the session identity changes hands
    /// (sign-out, soft expiry, successful sign-in). Invalidates every
    /// in-flight refresh and armed recovery loop of the previous session.
    func sessionBoundaryCrossed() {
        sessionGeneration += 1
        refreshTask?.cancel()
        refreshTask = nil
        refreshRecoveryTask?.cancel()
        refreshRecoveryTask = nil
    }

    init(session: URLSession = .shared, tokenStore: TokenStore = .shared) {
        // iOS picks HTTP/3 automatically via Alt-Svc header from server
        // (Cloudflare advertises `alt-svc: h3=":443"`). On flaky RU networks
        // QUIC sometimes survives where HTTP/2 over TCP gets reset because
        // the operator's DPI box doesn't fingerprint UDP/QUIC handshakes
        // as aggressively. Use shared session — earlier custom-session
        // experiments (waitsForConnectivity + long timeouts) made
        // everything fail with -1005, so we stay conservative.
        #if DEBUG && targetEnvironment(simulator)
        self.session = DebugForeignTripFixture.isRequested ? DebugForeignTripFixture.session : session
        #else
        self.session = session
        #endif
        self.tokenStore = tokenStore
        self.decoder = JSONDecoder()
        self.encoder = JSONEncoder()

        // Codable strategies use the dedicated `ISODate` helpers below, which
        // wrap explicit `DateFormatter`s pinned to UTC + `en_US_POSIX`. We
        // moved off `ISO8601DateFormatter` because under iOS 18 concurrency
        // it intermittently parsed `Z`-suffixed timestamps as if they were
        // device-local time, surfacing as a "3 hours ago" reaction in MSK.
        decoder.dateDecodingStrategy = .custom { d in
            let c = try d.singleValueContainer()
            let s = try c.decode(String.self)
            if let date = ISODate.parse(s) { return date }
            throw APIError.decoding("invalid ISO8601: \(s)")
        }
        encoder.dateEncodingStrategy = .custom { date, enc in
            var c = enc.singleValueContainer()
            try c.encode(ISODate.format(date))
        }
    }

    /// Encodes (and gzips large) request bodies OFF the main actor. APIClient is
    /// `@MainActor`, but JSON-encoding a trip payload runs the custom date
    /// strategy — a `DateFormatter` call per track point, thousands on a long
    /// drive — and `gzipped()` runs a byte-wise CRC over the whole body. That is
    /// pure CPU; on the main actor it froze the UI while the Cloud-Sync queue
    /// drained every trip back-to-back. A `nonisolated async` method runs on the
    /// cooperative pool, not the caller's actor (SE-0338), so awaiting it here
    /// hops the work off the main thread. A fresh `JSONEncoder` is built per call
    /// — `JSONEncoder` isn't safe to share across the hop.
    ///
    /// Gzip rationale (unchanged): Russian ISPs DPI-throttle TLS streams >16KB to
    /// foreign DC IPs, so trip JSON (which compresses ~80%) is gzipped above 4KB
    /// to slip under the threshold; backend nginx has `gunzip on;`.
    nonisolated private func serializeBody<Req: Encodable>(_ body: Req) async throws -> (raw: Data, wire: Data, gzipped: Bool) {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .custom { date, e in
            var c = e.singleValueContainer()
            try c.encode(ISODate.format(date))
        }
        let raw = try enc.encode(body)
        if raw.count >= 4_096, let gz = raw.gzipped() {
            return (raw, gz, true)
        }
        return (raw, raw, false)
    }

    /// Decodes the response envelope OFF the main actor — same reasoning and
    /// shape as `serializeBody` above. `JSONDecoder.decode` runs the custom
    /// ISO8601 date strategy through a `DateFormatter` call per timestamp
    /// field; on a `/sync/pull` response carrying hundreds of trips that is
    /// real CPU work, and it used to run synchronously on `@MainActor`
    /// `APIClient`. A fresh `JSONDecoder` per call, for the same reason
    /// `serializeBody` builds a fresh `JSONEncoder`: neither type is formally
    /// `Sendable`, so nothing here is shared across the hop to the
    /// cooperative pool (SE-0338) — good enough on Swift 5.9, where
    /// `@concurrent` does not exist yet.
    nonisolated private func decodeEnvelope<Res: Decodable>(_ data: Data) async throws -> APIEnvelope<Res> {
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .custom { d in
            let c = try d.singleValueContainer()
            let s = try c.decode(String.self)
            if let date = ISODate.parse(s) { return date }
            throw APIError.decoding("invalid ISO8601: \(s)")
        }
        return try dec.decode(APIEnvelope<Res>.self, from: data)
    }

    /// `singleAttempt` opts a call out of the transport-level retry loop.
    /// Use it for NON-IDEMPOTENT writes (e.g. comment create): -1001/-1005
    /// can fire after the server already processed the request, and an
    /// automatic re-send would duplicate the row server-side.
    func post<Req: Encodable, Res: Decodable>(_ path: String, body: Req, requiresAuth: Bool = true, singleAttempt: Bool = false) async throws -> Res {
        try await performPost(path: path, body: body, requiresAuth: requiresAuth, isRetry: false, singleAttempt: singleAttempt)
    }

    func get<Res: Decodable>(_ path: String, requiresAuth: Bool = true) async throws -> Res {
        try await performGet(path: path, requiresAuth: requiresAuth, isRetry: false)
    }

    func uploadMultipart<Res: Decodable>(
        _ path: String,
        fields: [(name: String, value: String)],
        file: (name: String, filename: String, mimeType: String, data: Data)
    ) async throws -> Res {
        try await performMultipart(path: path, fields: fields, file: file, isRetry: false)
    }

    func getBytes(url: URL) async throws -> Data {
        // Host whitelist for SSRF defense. `getBytes` only ever fetches
        // photos from R2 presigned URLs (issued by our own backend). If the
        // backend were ever compromised or a man-in-the-middle injected a
        // malicious URL into a `/sync/pull` payload, an unrestricted fetch
        // could be used to probe internal services on the user's network
        // (`http://router.local/admin`) or sniff via tracking pixels.
        // Allow only HTTPS to known R2/Cloudflare hosts.
        guard url.scheme == "https",
              let host = url.host?.lowercased(),
              Self.isAllowedPhotoHost(host) else {
            throw APIError.transport("disallowed photo host: \(url.host ?? "?")")
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.invalidHTTPStatus((response as? HTTPURLResponse)?.statusCode ?? -1)
        }
        return data
    }

    /// Allowlist of hosts that legit photo URLs can come from. Adjust here
    /// if the storage backend changes (e.g. moving to R2 custom domain).
    private static func isAllowedPhotoHost(_ host: String) -> Bool {
        host.hasSuffix(".r2.cloudflarestorage.com") ||
        host.hasSuffix(".r2.dev") ||
        host == "trip-track.app" ||
        host.hasSuffix(".trip-track.app")
    }

    // MARK: - Core request path

    private func performPost<Req: Encodable, Res: Decodable>(path: String, body: Req, requiresAuth: Bool, isRetry: Bool, singleAttempt: Bool = false) async throws -> Res {
        let url = AppConfig.apiBaseURL.appendingPathComponent(path)
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let hasToken = tokenStore.accessToken != nil
        if requiresAuth, let token = tokenStore.accessToken {
            req.setValue(token, forHTTPHeaderField: "x-access-token")
        }
        if requiresAuth {
            apiAuthLog.notice("POST \(path, privacy: .public) hasToken=\(hasToken) isRetry=\(isRetry)")
        }
        // Encode (and gzip large bodies) OFF the main actor — see serializeBody.
        // This is the hot path the Cloud-Sync drain hammers: JSON-encoding a trip
        // with thousands of track points (a DateFormatter call per timestamp) plus
        // the byte-wise gzip CRC is pure CPU that froze the UI when the queue
        // uploaded every trip back-to-back. Keeping it off @MainActor is the fix.
        let encoded = try await serializeBody(body)
        let rawJsonData = encoded.raw
        let jsonData = encoded.wire
        let rawSize = encoded.raw.count
        let bodySize = encoded.wire.count
        // Tiered per-request ceiling. Reads (tiny request bodies — feed,
        // profile, reactions) get 30s so a stalled cold connection on a RU
        // network errors fast and the auto-retry path below has time to
        // recover within a single user "load" wait. Uploads (large bodies)
        // keep the original 90s headroom — shaving them aborts perfectly
        // healthy slow-mobile POSTs mid-stream.
        req.timeoutInterval = rawSize >= 4_096 ? 90 : 30
        if encoded.gzipped {
            req.setValue("gzip", forHTTPHeaderField: "Content-Encoding")
            apiAuthLog.notice("POST \(path, privacy: .public) gzipped \(rawSize)→\(bodySize) bytes")
        }
        let isLargeBody = bodySize >= 10_000
        if isLargeBody {
            apiAuthLog.notice("POST \(path, privacy: .public) bodySize=\(bodySize) bytes (large, upload task)")
        }
        // Log the original (un-gzipped) JSON for human readability — gzipped
        // bytes would just be opaque binary in the diagnostic log.
        // Only the head goes to the log (`APILogger.previewLimit`); decoding the
        // whole multi-megabyte body into a String here cost the main actor too.
        logger.log(request: req, bodyPreview: APILogger.previewText(of: rawJsonData))

        let start = Date()
        // Multi-attempt retry for transient TLS/connection failures. -1005
        // (NSURLErrorNetworkConnectionLost) hits when a pooled HTTP/2 stream
        // got reset by server-side keepalive; -1001 (timedOut) hits on cold
        // RU connections where TLS handshake to Cloudflare exceeds the
        // per-request ceiling before the response lands. Both heal on a
        // fresh ephemeral session — usually first retry, but in production
        // we observed two consecutive -1005s on /auth/login with a single
        // retry, leaving the user permanently locked out at the sign-in
        // screen. Three total attempts (1 + 2 retries) with progressive
        // backoff lets a flaky RU network recover within a single user
        // wait without making large-body uploads waste bandwidth on repeat
        // sends — those keep the original 1-retry budget.
        // singleAttempt is set by the refresh path so the auth-token rotation
        // call doesn't burn 90+ seconds on its own retries while everyone
        // else is awaiting the refreshTask. Large bodies get 2 attempts (one
        // retry's worth of bandwidth is enough for 100KB+ uploads); small
        // bodies get 3 attempts (cheap to retry, helpful on flaky RU TLS).
        let maxAttempts = singleAttempt ? 1 : (isLargeBody ? 2 : 3)
        let (data, response) = try await retrying(
            maxAttempts: maxAttempts, label: "POST \(path)"
        ) { attemptSession in
            try await self.sendOnce(req: req, body: jsonData, isLargeBody: isLargeBody, session: attemptSession)
        }
        logger.log(response: response, data: data, duration: Date().timeIntervalSince(start))

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            if let throttled = Self.throttleError(status: status, data: data) { throw throttled }
            if status == 410,
               path == APIEndpoint.socialFeed,
               let envelopeErr = Self.errorEnvelope(from: data),
               case .feedCursorExpired = envelopeErr {
                throw envelopeErr
            }
            throw APIError.invalidHTTPStatus(status)
        }
        let envelope: APIEnvelope<Res>
        do {
            envelope = try await decodeEnvelope(data)
        } catch {
            throw APIError.decoding("\(error)")
        }

        switch envelope.status {
        case .ok:
            guard let payload = envelope.payload else {
                if let empty = EmptyResponse() as? Res { return empty }
                throw APIError.decoding("missing payload for ok status")
            }
            return payload
        case .error:
            let code = envelope.code ?? "UNKNOWN"
            let message = envelope.message ?? ""
            if code == "USER_NOT_AUTH", requiresAuth, !isRetry {
                try await refreshIfNeeded()
                // Forward `singleAttempt` — omitting it defaulted the
                // post-refresh re-send to false, silently re-arming the
                // 3-attempt transport retry for non-idempotent writes
                // (comment create could double-post when the first
                // attempt's response was lost to -1005 mid-re-send).
                return try await performPost(path: path, body: body, requiresAuth: requiresAuth, isRetry: true, singleAttempt: singleAttempt)
            }
            // Post-refresh USER_NOT_AUTH does NOT prove the session dead —
            // only `/auth/refresh` can say that. See `revalidateAfterRejectedRetry`.
            if code == "USER_NOT_AUTH", requiresAuth, isRetry {
                await revalidateAfterRejectedRetry("POST \(path)")
            }
            // UNKNOWN_SERVER_ERROR is the catch-all when the backend's
            // JsonRpcExceptionFilter sees a non-AppError exception (DB
            // connection blip, unhandled crash mid-handler, transient
            // pool exhaustion). These usually heal on a single retry —
            // retrying once at this layer means the upper-layer
            // SyncQueue stops parking ops to `failedQueue` for one-off
            // server hiccups, and the user sees a clean banner.
            //
            // `singleAttempt` calls are EXCLUDED: the caller declared the
            // request non-idempotent, and this catch-all can race a
            // committed INSERT (DB timeout after the row landed) — an
            // auto re-send would duplicate it. It also covers throttling:
            // a ThrottlerGuard rejection on JSON-RPC routes surfaces as
            // this same catch-all code, so re-sending would burn another
            // rate-limiter slot and just delay the failure.
            if code == "UNKNOWN_SERVER_ERROR", !isRetry, !singleAttempt {
                apiAuthLog.notice("POST \(path, privacy: .public) UNKNOWN_SERVER_ERROR — retrying once after 1s")
                try? await Task.sleep(for: .seconds(1))
                return try await performPost(path: path, body: body, requiresAuth: requiresAuth, isRetry: true, singleAttempt: singleAttempt)
            }
            postBanIfNeeded(code)
            let lastModified = envelope.serverLastModifiedAt.flatMap { ISODate.parse($0) }
            throw APIError.from(code: code, message: message, serverVersion: envelope.serverVersion, serverLastModifiedAt: lastModified)
        }
    }

    /// Собирает URL из базы и пути, КОРРЕКТНО обрабатывая query-строку.
    ///
    /// `URL.appendingPathComponent` считает весь аргумент одним сегментом пути:
    /// он кодирует `?` в `%3F` и повторно кодирует `%` в `%25`. До 0.6.3 это
    /// сходило с рук, потому что ни один эндпоинт не носил query-строку;
    /// `/users/:id/trips?cursor=…` — первый, и с наивной склейкой каждая
    /// вторая страница уходила бы в несуществующий путь. Отказ при этом
    /// невидим: пагинация просто останавливается, и чужая карта показывает
    /// первую сотню поездок как всё, что есть.
    nonisolated static func url(base: URL, path: String) -> URL? {
        guard let separator = path.firstIndex(of: "?") else {
            return base.appendingPathComponent(path)
        }
        let pathPart = String(path[path.startIndex..<separator])
        let queryPart = String(path[path.index(after: separator)...])
        var components = URLComponents(
            url: base.appendingPathComponent(pathPart), resolvingAgainstBaseURL: false)
        // Именно `percentEncodedQuery`: значение уже экранировано вызывающим,
        // и `query` закодировало бы его во второй раз.
        components?.percentEncodedQuery = queryPart
        return components?.url
    }

    private func performGet<Res: Decodable>(path: String, requiresAuth: Bool, isRetry: Bool) async throws -> Res {
        guard let url = Self.url(base: AppConfig.apiBaseURL, path: path) else {
            throw APIError.transport("bad url for \(path)")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        if requiresAuth, let token = tokenStore.accessToken {
            req.setValue(token, forHTTPHeaderField: "x-access-token")
        }
        logger.log(request: req, bodyPreview: nil)

        let start = Date()
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await session.data(for: req)
        } catch let e as URLError {
            throw APIError.network(e)
        }
        logger.log(response: response, data: data, duration: Date().timeIntervalSince(start))

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            if let throttled = Self.throttleError(status: status, data: data) { throw throttled }
            throw APIError.invalidHTTPStatus(status)
        }
        let envelope: APIEnvelope<Res>
        do {
            envelope = try await decodeEnvelope(data)
        } catch {
            throw APIError.decoding("\(error)")
        }

        switch envelope.status {
        case .ok:
            guard let payload = envelope.payload else {
                if let empty = EmptyResponse() as? Res { return empty }
                throw APIError.decoding("missing payload for ok status")
            }
            return payload
        case .error:
            let code = envelope.code ?? "UNKNOWN"
            if code == "USER_NOT_AUTH", requiresAuth, !isRetry {
                try await refreshIfNeeded()
                return try await performGet(path: path, requiresAuth: requiresAuth, isRetry: true)
            }
            // Mirrors performPost: ask `/auth/refresh`, don't conclude.
            if code == "USER_NOT_AUTH", requiresAuth, isRetry {
                await revalidateAfterRejectedRetry("GET \(path)")
            }
            // See performPost: retry-once on transient server errors.
            if code == "UNKNOWN_SERVER_ERROR", !isRetry {
                apiAuthLog.notice("GET \(path, privacy: .public) UNKNOWN_SERVER_ERROR — retrying once after 1s")
                try? await Task.sleep(for: .seconds(1))
                return try await performGet(path: path, requiresAuth: requiresAuth, isRetry: true)
            }
            postBanIfNeeded(code)
            throw APIError.from(code: code, message: envelope.message ?? "", serverVersion: envelope.serverVersion, serverLastModifiedAt: nil)
        }
    }

    private func performMultipart<Res: Decodable>(
        path: String, fields: [(name: String, value: String)],
        file: (name: String, filename: String, mimeType: String, data: Data),
        isRetry: Bool
    ) async throws -> Res {
        let url = AppConfig.apiBaseURL.appendingPathComponent(path)
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        if let token = tokenStore.accessToken {
            req.setValue(token, forHTTPHeaderField: "x-access-token")
        }

        var builder = MultipartFormDataBuilder()
        for f in fields { builder.append(field: f.name, value: f.value) }
        builder.append(fileField: file.name, filename: file.filename, mimeType: file.mimeType, data: file.data)
        builder.finalize()

        req.setValue(builder.contentType, forHTTPHeaderField: "Content-Type")
        req.httpBody = builder.body
        logger.log(request: req, bodyPreview: "<multipart \(builder.body.count) bytes>")

        let start = Date()
        let (data, response) = try await retrying(
            maxAttempts: 3, label: "MULTIPART \(path)"
        ) { attemptSession in
            try await attemptSession.data(for: req)
        }
        logger.log(response: response, data: data, duration: Date().timeIntervalSince(start))

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            if let throttled = Self.throttleError(status: status, data: data) { throw throttled }
            throw APIError.invalidHTTPStatus(status)
        }
        let envelope: APIEnvelope<Res> = try await decodeEnvelope(data)
        switch envelope.status {
        case .ok:
            guard let payload = envelope.payload else {
                if let empty = EmptyResponse() as? Res { return empty }
                throw APIError.decoding("missing payload")
            }
            return payload
        case .error:
            let code = envelope.code ?? "UNKNOWN"
            if code == "USER_NOT_AUTH", !isRetry {
                try await refreshIfNeeded()
                return try await performMultipart(path: path, fields: fields, file: file, isRetry: true)
            }
            // Mirrors performPost: ask `/auth/refresh`, don't conclude.
            if code == "USER_NOT_AUTH", isRetry {
                await revalidateAfterRejectedRetry("MULTIPART \(path)")
            }
            // See performPost: retry-once on transient server errors.
            if code == "UNKNOWN_SERVER_ERROR", !isRetry {
                apiAuthLog.notice("MULTIPART \(path, privacy: .public) UNKNOWN_SERVER_ERROR — retrying once after 1s")
                try? await Task.sleep(for: .seconds(1))
                return try await performMultipart(path: path, fields: fields, file: file, isRetry: true)
            }
            postBanIfNeeded(code)
            throw APIError.from(code: code, message: envelope.message ?? "", serverVersion: envelope.serverVersion, serverLastModifiedAt: nil)
        }
    }

    /// A request re-sent after a refresh still came back USER_NOT_AUTH.
    ///
    /// That used to soft-expire the session on the spot, and it signed the
    /// owner out on 21 Oct 2026: the re-sent `/sync/pull` hung 24 minutes on
    /// a weak network, its access token (15 min) expired in flight, and the
    /// late USER_NOT_AUTH was read as «the fresh token is rejected» — while a
    /// new refresh for the same session was already on the wire and was
    /// cancelled by the expiry (-999). The access token proves nothing about
    /// the session; the refresh token does. So the verdict belongs to
    /// `/auth/refresh` alone: ask it once more (single-flight, joins any
    /// refresh already in flight). A rejected refresh soft-expires the
    /// session inside `refreshIfNeeded`; a network failure keeps it and arms
    /// recovery. Nothing here signs anyone out by itself.
    private func revalidateAfterRejectedRetry(_ label: String) async {
        apiAuthLog.notice("\(label, privacy: .public) USER_NOT_AUTH after refresh — asking /auth/refresh again")
        try? await refreshIfNeeded()
    }

    /// Fan-out ban detection to any observer (notably `AuthService`, which
    /// triggers `signOut()`). Invoked at every error-path response — same
    /// hook regardless of whether the request was POST, GET, or multipart.
    private func postBanIfNeeded(_ code: String) {
        guard code == "USER_BANNED" else { return }
        NotificationCenter.default.post(name: .userBanned, object: nil)
    }

    // MARK: - Throttle (429) detection

    /// Nest's default error body for a `ThrottlerGuard` rejection —
    /// `{"statusCode":429,"message":"ThrottlerException: Too Many Requests"}`.
    /// It is NOT an `APIEnvelope`, so without an explicit mapping a throttled
    /// call surfaced as the opaque `invalidHTTPStatus(429)` →
    /// `unknownServer`-style generic failure.
    private struct NestThrottlerBody: Decodable {
        let statusCode: Int?
        let message: String?
    }

    /// Maps a raw (non-envelope) HTTP error response to `.tooManyRequests`
    /// when it is a rate-limit rejection: either the status line says 429 or
    /// the body matches Nest's throttler shape (defensive — a proxy may
    /// rewrite the status). Throttle rejections must NEVER be auto-retried;
    /// they are not: `retrying()` only re-sends on URLError (an HTTP 429 is
    /// a completed response), and the envelope-level UNKNOWN_SERVER_ERROR
    /// retry never runs because we throw before envelope decoding.
    private static func throttleError(status: Int, data: Data) -> APIError? {
        if status == 429 { return .tooManyRequests }
        guard let body = try? JSONDecoder().decode(NestThrottlerBody.self, from: data),
              body.statusCode == 429 || body.message?.contains("ThrottlerException") == true
        else { return nil }
        return .tooManyRequests
    }

    /// Parses a JSON-RPC error envelope returned on a non-200 4xx HTTP status
    /// (for example HTTP 410 `FEED_CURSOR_EXPIRED`). Returns nil when the body
    /// is not a structured error envelope so generic 4xx responses keep
    /// throwing `APIError.invalidHTTPStatus(status)`.
    nonisolated static func errorEnvelope(from data: Data) -> APIError? {
        guard !data.isEmpty else { return nil }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .custom { d in
            let c = try d.singleValueContainer()
            let s = try c.decode(String.self)
            if let date = ISODate.parse(s) { return date }
            throw APIError.decoding("invalid ISO8601: \(s)")
        }
        guard let envelope = try? dec.decode(APIEnvelope<EmptyResponse>.self, from: data),
              envelope.status == .error,
              let code = envelope.code, !code.isEmpty
        else { return nil }
        let lastModified = envelope.serverLastModifiedAt.flatMap { ISODate.parse($0) }
        return APIError.from(
            code: code,
            message: envelope.message ?? "",
            serverVersion: envelope.serverVersion,
            serverLastModifiedAt: lastModified
        )
    }

    // MARK: - HTTP transport helper

    /// Multi-attempt wrapper. -1005 (NSURLErrorNetworkConnectionLost) and
    /// -1001 (timedOut) are the dominant transient failures on RU mobile
    /// networks via Cloudflare; both heal on a fresh ephemeral session.
    /// First attempt uses the shared session (warm pool); subsequent
    /// attempts spin a fresh ephemeral session with a brief backoff. Other
    /// URLError codes (.cancelled, .dataNotAllowed) bail immediately.
    private func retrying(
        maxAttempts: Int,
        label: String,
        perform: (URLSession) async throws -> (Data, URLResponse)
    ) async throws -> (Data, URLResponse) {
        var lastError: URLError?
        for attempt in 0..<maxAttempts {
            let attemptSession: URLSession
            if attempt == 0 {
                attemptSession = session
            } else {
                let freshConfig = URLSessionConfiguration.ephemeral
                // Keep the injected transport on retries as well: dropping
                // URLProtocol handlers lets mocked requests reach the network.
                freshConfig.protocolClasses = session.configuration.protocolClasses
                freshConfig.timeoutIntervalForRequest = 90
                attemptSession = URLSession(configuration: freshConfig)
                // Backoff 0.8s, 1.2s before attempts 2 and 3 — formula
                // `attempt * 0.4 + 0.4`. Small enough not to compound, big
                // enough to let TLS state settle between cold reconnects.
                try? await Task.sleep(nanoseconds: UInt64((Double(attempt) * 0.4 + 0.4) * 1_000_000_000))
            }
            defer { if attempt > 0 { attemptSession.invalidateAndCancel() } }
            do {
                return try await perform(attemptSession)
            } catch let e as URLError where e.code == .networkConnectionLost || e.code == .timedOut
                                          || e.code == .cannotConnectToHost || e.code == .notConnectedToInternet {
                // -1005/-1001: pooled-stream reset / cold-TLS timeout (RU networks).
                // -1004/-1009: cold connect to a not-yet-warm host (a LAN/localhost
                // dev backend just launched, or a momentary no-route on app start) —
                // these heal on a fresh ephemeral session within the attempt budget,
                // so retry instead of failing the very first request after launch.
                apiAuthLog.notice("\(label, privacy: .public) attempt \(attempt + 1)/\(maxAttempts) \(e.code.rawValue)")
                lastError = e
                continue
            } catch let e as URLError {
                apiAuthLog.error("\(label, privacy: .public) non-retryable \(e.code.rawValue) \(e.localizedDescription, privacy: .public)")
                throw APIError.network(e)
            }
        }
        apiAuthLog.error("\(label, privacy: .public) all \(maxAttempts) attempts failed code=\(lastError?.code.rawValue ?? -1)")
        throw APIError.network(lastError ?? URLError(.networkConnectionLost))
    }

    /// Single HTTP roundtrip. Picks `upload(for:from:)` for large bodies and
    /// `data(for:)` for small ones — the upload variant tolerates ~80KB JSON
    /// POSTs that would hang via data(for:) on flakey connections.
    private func sendOnce(
        req: URLRequest, body: Data?, isLargeBody: Bool, session: URLSession,
    ) async throws -> (Data, URLResponse) {
        if let body, isLargeBody {
            return try await session.upload(for: req, from: body)
        }
        var req = req
        if let body { req.httpBody = body }
        return try await session.data(for: req)
    }

    // MARK: - Token refresh (single-flight)

    private func refreshIfNeeded() async throws {
        if let existing = refreshTask {
            apiAuthLog.notice("refresh: awaiting in-flight task")
            try await existing.value
            return
        }
        let task = Task<Void, Error> { [weak self] in
            guard let self else { return }
            defer { Task { @MainActor in self.refreshTask = nil } }
            // Everything below applies its outcome (token store, session
            // death, recovery arming) ONLY while the session it started for
            // is still the current one.
            let generation = self.sessionGeneration
            // «Нет записи» и «keychain не читается» — РАЗНЫЕ ответы, и раньше
            // они оба означали «сессия мертва». Второй случай — обычный
            // фоновый запуск по локации на телефоне, который перезагрузили и
            // не разблокировали: сессия жива, просто спросить нечем.
            let refresh: String
            switch self.tokenStore.refreshTokenRead {
            case .value(let data):
                guard let token = String(data: data, encoding: .utf8) else {
                    apiAuthLog.error("refresh: refresh token unreadable as utf8 — session dead")
                    self.sessionDeathHandler()
                    throw APIError.invalidRefreshToken
                }
                refresh = token
            case .missing:
                apiAuthLog.error("refresh: no refresh token in keychain — session dead")
                self.sessionDeathHandler()
                throw APIError.invalidRefreshToken
            case .unavailable(let status):
                apiAuthLog.notice("refresh: keychain unavailable status=\(status) — session unknown, keeping it and arming recovery")
                if self.sessionGeneration == generation { self.scheduleRefreshRecovery() }
                throw APIError.transport("keychain unavailable (\(status))")
            }
            apiAuthLog.notice("refresh: posting /auth/refresh")
            // Each POST is singleAttempt so it can't loop 3×30s and stall every
            // other in-flight authed call awaiting refreshTask.
            func postRefresh() async throws -> RefreshResponse {
                try await self.performPost(
                    path: APIEndpoint.refresh, body: RefreshRequest(refreshToken: refresh),
                    requiresAuth: false, isRetry: true, singleAttempt: true)
            }
            do {
                let res: RefreshResponse
                do {
                    res = try await postRefresh()
                } catch APIError.network(let lostErr) where lostErr.code == .networkConnectionLost {
                    // A lost rotation response leaves us holding the *old*
                    // refresh token. The backend honours it within a short
                    // rotation grace window (idempotent: the same old token
                    // re-derives the same successor), so one prompt re-attempt
                    // recovers the session instead of bricking it.
                    //
                    // Scoped to .networkConnectionLost ONLY — a fast-failing
                    // pooled-stream reset, the typical "response dropped" case.
                    // We deliberately do NOT re-attempt on .timedOut: that
                    // already burned the full ~30s timeout, and since refresh is
                    // single-flight (every other authed call awaits refreshTask),
                    // a second 30s attempt would stall the whole app ~60s. A
                    // timeout instead falls through to "keep session" below and
                    // lets the NEXT authed call refresh again — still within the
                    // 60s backend grace window for any normal user action.
                    apiAuthLog.notice("refresh: connection lost — one fast re-attempt within grace window")
                    try? await Task.sleep(for: .seconds(1))
                    res = try await postRefresh()
                }
                guard self.sessionGeneration == generation else {
                    apiAuthLog.notice("refresh: stale result dropped — session boundary crossed")
                    throw APIError.transport("stale refresh dropped")
                }
                self.tokenStore.set(accessToken: res.accessToken, refreshToken: res.refreshToken)
                self.refreshSuccessEpoch += 1
                apiAuthLog.notice("refresh: succeeded, new tokens stored")
                // Мягкая смерть refresh-токен не стирает, поэтому удачный
                // рефреш ПОСЛЕ неё — законное восстановление: карточка
                // «войдите снова» уходит сама, человек ничего не нажимал.
                self.sessionRecoveryHandler()
            } catch APIError.network(let urlErr) {
                // Transient network failure — keep session AND arm a
                // background recovery retry. Waiting for "the next authed
                // call" is not enough: during a trip recording there is no
                // authed traffic at all, so a refresh that died at drive
                // start (rotation committed server-side, response lost)
                // used to sit unrepaired until trip end — long past the
                // backend's rotation grace — and the session died with it.
                // The recovery loop replays the refresh in seconds instead.
                apiAuthLog.notice("refresh: network failure code=\(urlErr.code.rawValue) — keeping session, arming recovery")
                if self.sessionGeneration == generation { self.scheduleRefreshRecovery() }
                throw APIError.network(urlErr)
            } catch let error as APIError {
                // Whitelist of transient APIError cases that should NOT kill
                // the session. Everything else (including unknown server
                // codes the backend may add later) → sessionDeathHandler
                // (soft expiry). Inverting the default this way prevents
                // zombie sessions from new server error codes that no one
                // updated this switch for.
                let isTransient: Bool
                switch error {
                case .network, .decoding, .transport, .unknownServer, .tooManyRequests:
                    // Server-side hiccup (a DB blip during the refresh tx surfaces as
                    // UNKNOWN_SERVER_ERROR) and throttling (429 / TOO_MANY_REQUESTS on
                    // /auth/refresh) are NOT auth failures — keep the session; the next
                    // authed call retries the refresh. Only a definitive auth rejection
                    // (INVALID_REFRESH_TOKEN / USER_NOT_AUTH / banned, or a 4xx) signs out.
                    isTransient = true
                case .invalidHTTPStatus(let code):
                    // 5xx = server hiccup (retry later); 4xx = our auth is
                    // bad (sign out). Without this split a hypothetical 401
                    // response without the typed envelope would be treated
                    // as transient and leave a dead session forever.
                    isTransient = code >= 500
                default:
                    isTransient = false
                }
                guard self.sessionGeneration == generation else {
                    apiAuthLog.notice("refresh: stale failure ignored — session boundary crossed")
                    throw error
                }
                if isTransient {
                    apiAuthLog.notice("refresh: transient (\(String(describing: error), privacy: .public)) — keeping session, arming recovery")
                    self.scheduleRefreshRecovery()
                } else {
                    apiAuthLog.error("refresh: rejected (\(String(describing: error), privacy: .public)) — session dead")
                    self.sessionDeathHandler()
                }
                throw error
            } catch {
                apiAuthLog.notice("refresh: unknown error (\(String(describing: error), privacy: .public)) — keeping session")
                throw error
            }
        }
        refreshTask = task
        try await task.value
    }

    /// The silent way back from a soft expiry: one `/auth/refresh` with the
    /// refresh token the expiry deliberately kept. `sessionExpired()` wipes the
    /// access token and the signed-in marker, so after it NO authed call ever
    /// runs again — and the documented promise «the first successful refresh
    /// brings the session back without a tap» had nothing to keep it. On
    /// 21 Oct 2026 the owner sat on «Please sign in again» with a perfectly
    /// good refresh token in the keychain. Called on launch and on every
    /// return to the foreground while the re-login card is up; success goes
    /// through `sessionRecoveryHandler`, a rejection soft-expires (no-op, it is
    /// already expired), a network failure arms the usual recovery loop.
    func reviveSoftExpiredSession() async {
        guard case .value = tokenStore.refreshTokenRead else { return }
        apiAuthLog.notice("refresh: reviving a soft-expired session")
        try? await refreshIfNeeded()
    }

    /// Arms a background loop that re-posts `/auth/refresh` on a short
    /// backoff after a TRANSIENT refresh failure, instead of waiting for the
    /// next authed call (which, mid-recording, never comes). This is the
    /// client half of the lost-rotation fix: the backend keeps a rotated
    /// token replayable while its successor was never used, and this loop
    /// makes the client actually catch up within seconds.
    ///
    /// Stands down when: a refresh succeeded through any path (epoch moved),
    /// the session died (no refresh token left), or all attempts are spent —
    /// after which the next natural authed call re-arms it, so a fully
    /// offline stretch can't spin forever.
    private func scheduleRefreshRecovery() {
        guard refreshRecoveryTask == nil else { return }
        guard !refreshRecoveryDelays.isEmpty else { return }
        let epochAtArm = refreshSuccessEpoch
        let generationAtArm = sessionGeneration
        apiAuthLog.notice("refresh: recovery armed (\(self.refreshRecoveryDelays.count) attempts)")
        refreshRecoveryTask = Task { [weak self] in
            guard let self else { return }
            defer { Task { @MainActor in self.refreshRecoveryTask = nil } }
            for delay in self.refreshRecoveryDelays {
                try? await Task.sleep(for: delay)
                if Task.isCancelled { return }
                guard self.sessionGeneration == generationAtArm else {
                    apiAuthLog.notice("refresh: recovery standing down — session boundary crossed")
                    return
                }
                guard self.refreshSuccessEpoch == epochAtArm else {
                    apiAuthLog.notice("refresh: recovery standing down — already recovered elsewhere")
                    return
                }
                // Тот же трёхзначный вопрос, что и в `refreshIfNeeded`: пока
                // здесь стоял `refreshToken != nil`, петля СХЛОПЫВАЛА
                // «keychain не читается» в «сессии нет» и вставала насмерть
                // ровно в том случае, ради которого её и завели, — фоновый
                // запуск на телефоне, который перезагрузили и не
                // разблокировали (первый тик через 5 с, keychain ещё заперт).
                // Никто ничего при этом не стирал, и строка «session gone» в
                // логе была просто неправдой.
                switch self.tokenStore.refreshTokenRead {
                case .missing:
                    apiAuthLog.notice("refresh: recovery standing down — session gone")
                    return
                case .unavailable(let status):
                    apiAuthLog.notice("refresh: keychain unavailable status=\(status) — recovery waits for the next tick")
                    continue
                case .value:
                    break
                }
                do {
                    try await self.refreshIfNeeded()
                    apiAuthLog.notice("refresh: recovery succeeded")
                    return
                } catch {
                    // Transient again → next delay. A definitive rejection
                    // clears the keychain via sessionDeathHandler, so the
                    // token guard above ends the loop on the next pass.
                    apiAuthLog.notice("refresh: recovery attempt failed — \(String(describing: error), privacy: .public)")
                }
            }
            apiAuthLog.notice("refresh: recovery exhausted — next authed call re-arms")
        }
    }
}
