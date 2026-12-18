import Foundation
import Combine
import OSLog

private let socialLog = Logger(subsystem: "com.triptrack", category: "social")

@MainActor
final class SocialFeedStore: ObservableObject {
    /// Which server-side feed composition this instance mirrors.
    enum FeedType: String {
        case discovery
        case following
    }

    typealias FeedFetcher = @MainActor (SocialFeedRequest) async throws -> SocialFeedResponse
    typealias HiddenIDsProvider = @MainActor ([UUID], Bool) -> Set<UUID>
    typealias SeenEntriesProvider = @MainActor () -> [SocialFeedSeenEntry]

    /// Global discovery feed («Интересное») — the instance every reaction/
    /// privacy/photo consumer references; its name must stay `shared`.
    static let shared = SocialFeedStore(type: .discovery)
    /// «Подписки» — chronological feed of followed authors (`published_at DESC`).
    /// Separate instance so both segments keep independent pages/cursors; all
    /// notification-driven self-healing applies to both.
    static let following = SocialFeedStore(type: .following)

    private let feedType: FeedType
    private let fetcher: FeedFetcher
    private let hiddenIDsProvider: HiddenIDsProvider
    private let seenEntriesProvider: SeenEntriesProvider
    private let isOfflineProvider: () -> Bool
    private let onClearSeen: () -> Void

    @Published private(set) var trips: [SocialFeedTrip] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var lastError: APIError?
    /// True when the server reports `FEED_CURSOR_EXPIRED` during pagination.
    /// Existing cards remain intact; the UI renders an explicit refresh banner
    /// instead of silently appending page 1 or clearing the scroll view.
    @Published private(set) var cursorExpired = false
    /// Published so `FeedView` can offer a continuation control if local hiding
    /// emptied the first `maxHiddenSkipHops` pages while more pages exist.
    @Published private(set) var hasMore = true

    private var nextCursor: String?
    private var currentTask: Task<Void, Never>?
    private var loadMoreTask: Task<Void, Never>?
    private var reconcileTask: Task<Void, Never>?
    private var coldStartRetryTask: Task<Void, Never>?
    /// Monotonic counter incremented on each refresh or clear.
    private var refreshGeneration: Int = 0
    /// Monotonic counter incremented on each in-place photo reconciliation.
    private var reconcileGeneration: Int = 0
    /// Monotonic counter incremented on `clear()` (sign-out / account switch)
    /// so in-flight reactions or retries never write back into a fresh session.
    private var sessionGeneration: Int = 0
    private var pendingPhotoReconcile = false
    /// Fallback flag for older servers that do not recognize `type: "discovery"`
    /// yet and respond with `VALIDATION_FAILED`. Flipped only after the fallback
    /// request succeeds, and reset on `clear()`.
    private var legacyDiscoveryFallback = false
    /// Wall-clock timestamp of the last successful fetch.
    private var lastLoadedAt: Date?
    private let staleness: TimeInterval = 15 * 60
    private var cancellables = Set<AnyCancellable>()
    /// Debounce hub for server-confirmed photo refreshes.
    private let serverPhotoRefresh = PassthroughSubject<Void, Never>()
    private var coldStartRetries = 0
    private let maxColdStartRetries = 2
    /// Upper bound on automatic continuation hops when `withoutLocallyHidden`
    /// strips every trip from a fetched page.
    private let maxHiddenSkipHops = 3
    /// Last-known `myReaction` per trip id, remembered for EVERY trip a feed
    /// page ever served.
    private var knownReactions: [UUID: String?] = [:]

    private convenience init(type: FeedType) {
        self.init(
            type: type,
            fetcher: { req in
                try await APIClient.shared.post(
                    APIEndpoint.socialFeed,
                    body: req,
                    requiresAuth: AuthService.shared.isSignedIn
                )
            },
            hiddenIDsProvider: { ids, includeDiscoveryExcluded in
                TripManager.locallyHiddenTripIds(
                    among: ids,
                    includeDiscoveryExcluded: includeDiscoveryExcluded
                )
            },
            seenEntriesProvider: {
                FeedSeenTracker.shared.payloadEntries()
            },
            isOfflineProvider: {
                CacheManager.shared.isOffline
            },
            onClearSeen: {
                FeedSeenTracker.shared.clear()
            },
            observeNotifications: true
        )
    }

    /// Designated initializer exposed `internal` so unit tests can drive
    /// `SocialFeedStore` deterministically without live networking or shared
    /// CoreData/notification side-effects.
    init(
        type: FeedType,
        fetcher: @escaping FeedFetcher,
        hiddenIDsProvider: @escaping HiddenIDsProvider = { _, _ in [] },
        seenEntriesProvider: @escaping SeenEntriesProvider = { [] },
        isOfflineProvider: @escaping () -> Bool = { false },
        onClearSeen: @escaping () -> Void = {},
        observeNotifications: Bool = false
    ) {
        self.feedType = type
        self.fetcher = fetcher
        self.hiddenIDsProvider = hiddenIDsProvider
        self.seenEntriesProvider = seenEntriesProvider
        self.isOfflineProvider = isOfflineProvider
        self.onClearSeen = onClearSeen

        guard observeNotifications else { return }

        // Network came back: reload if we're sitting on an offline error.
        CacheManager.shared.networkRestored
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in
                guard let self, self.trips.isEmpty, self.lastError != nil else { return }
                Task { @MainActor in
                    self.coldStartRetries = 0
                    await self.refresh()
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .tripPrivacyChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in
                guard let self, let payload = note.object as? PrivacyChangePayload else { return }
                if payload.isPrivate {
                    self.removeOptimistically(tripId: payload.tripId)
                } else if payload.excludeFromDiscovery == true && self.feedType == .discovery {
                    // Public trip muted from «Интересное»: drop immediately from
                    // discovery while staying visible in profile and «Подписки».
                    self.removeOptimistically(tripId: payload.tripId)
                } else {
                    self.lastLoadedAt = nil
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .tripPhotosChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in
                guard let self else { return }
                if let tripId = note.userInfo?["tripId"] as? UUID,
                   let delta = note.userInfo?["delta"] as? Int {
                    self.bumpPhotoCount(tripId: tripId, delta: delta)
                } else {
                    self.serverPhotoRefresh.send(())
                }
            }
            .store(in: &cancellables)

        // THROTTLE (not debounce): reconcile server photo thumbnails/counts in
        // place without resetting the user's scroll position or pagination cursor.
        serverPhotoRefresh
            .throttle(for: .seconds(2), scheduler: DispatchQueue.main, latest: true)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.reconcilePhotosInPlace()
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .tripDeleted)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in
                guard let self else { return }
                if let tripId = note.object as? UUID {
                    self.removeOptimistically(tripId: tripId)
                } else {
                    self.lastLoadedAt = nil
                }
            }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: .tripCommentCountChanged)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] note in
                guard let self,
                      let tripId = note.userInfo?["tripId"] as? UUID,
                      let delta = note.userInfo?["delta"] as? Int else { return }
                self.bumpCommentCount(tripId: tripId, delta: delta)
            }
            .store(in: &cancellables)
    }

    /// Optimistic in-place bump of a feed card's `photoCount` so the user
    /// sees the indicator the instant they add/remove a photo, without
    /// waiting for upload + `/social/feed` round-trip.
    private func bumpPhotoCount(tripId: UUID, delta: Int) {
        guard let idx = trips.firstIndex(where: { $0.id == tripId }) else { return }
        var t = trips[idx]
        t.photoCount = max(0, t.photoCount + delta)
        if t.photoCount == 0 {
            t.firstPhotoThumbnail = nil
            t.firstPhotoThumbnailUrl = nil
        }
        trips[idx] = t
    }

    /// Optimistic in-place bump of a feed card's comment counter.
    private func bumpCommentCount(tripId: UUID, delta: Int) {
        guard let idx = trips.firstIndex(where: { $0.id == tripId }) else { return }
        let t = trips[idx]
        trips[idx] = t.with(commentCount: max(0, t.commentCount + delta))
    }

    /// Reconciles server-confirmed photo counts/thumbnails into currently loaded
    /// cards WITHOUT replacing `trips`, resetting `nextCursor`, or jumping the
    /// user's scroll position back to the top (Smart Feed bug fix #1).
    func reconcilePhotosInPlace() async {
        guard !isOfflineProvider() else { return }
        guard !trips.isEmpty else {
            await refresh()
            return
        }
        if isLoading {
            pendingPhotoReconcile = true
            return
        }
        reconcileTask?.cancel()
        reconcileGeneration &+= 1
        let myGen = refreshGeneration
        let myReconcileGen = reconcileGeneration
        let req = makeRequest(cursor: nil, includeSeen: false)

        let task = Task { [weak self] in
            guard let self else { return }
            do {
                let res = try await self.performFetch(req)
                try Task.checkCancellation()
                guard self.refreshGeneration == myGen,
                      self.reconcileGeneration == myReconcileGen else { return }
                let byId = Dictionary(res.trips.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                var updated = self.trips
                var changed = false
                for idx in updated.indices {
                    guard let fresh = byId[updated[idx].id] else { continue }
                    if updated[idx].photoCount != fresh.photoCount
                        || updated[idx].firstPhotoThumbnail != fresh.firstPhotoThumbnail
                        || updated[idx].firstPhotoThumbnailUrl != fresh.firstPhotoThumbnailUrl {
                        updated[idx].photoCount = fresh.photoCount
                        updated[idx].firstPhotoThumbnail = fresh.firstPhotoThumbnail
                        updated[idx].firstPhotoThumbnailUrl = fresh.firstPhotoThumbnailUrl
                        changed = true
                    }
                }
                if changed {
                    self.trips = updated
                }
            } catch is CancellationError {
                return
            } catch {
                // Silent background reconcile — keep existing cards intact.
                socialLog.debug("in-place photo reconcile skipped: \(error.localizedDescription)")
            }
        }
        reconcileTask = task
        await task.value
        if reconcileGeneration == myReconcileGen {
            reconcileTask = nil
        }
    }

    // MARK: - Load

    func loadIfNeeded() async {
        if currentTask != nil { return }
        if !trips.isEmpty, let last = lastLoadedAt,
           Date().timeIntervalSince(last) < staleness {
            return
        }
        await refresh()
    }

    func refresh() async {
        coldStartRetryTask?.cancel()
        coldStartRetryTask = nil
        reconcileTask?.cancel()
        reconcileTask = nil
        reconcileGeneration &+= 1
        loadMoreTask?.cancel()
        loadMoreTask = nil
        isLoadingMore = false

        if isOfflineProvider() {
            currentTask?.cancel()
            currentTask = nil
            isLoading = false
            if trips.isEmpty { lastError = .network(URLError(.notConnectedToInternet)) }
            return
        }
        currentTask?.cancel()
        refreshGeneration &+= 1
        let myGen = refreshGeneration
        isLoading = true

        // Notice: do NOT wipe `nextCursor` or `hasMore` before the response
        // arrives — `fetchPage(replace: true)` requests `cursor: nil` and swaps
        // `trips + nextCursor + hasMore + cursorExpired` atomically on success.
        let task = Task { [weak self] in
            guard let self else { return }
            await self.fetchPage(replace: true, generation: myGen)
        }
        currentTask = task
        await task.value
        if refreshGeneration == myGen {
            currentTask = nil
            isLoading = false
            if pendingPhotoReconcile {
                pendingPhotoReconcile = false
                await reconcilePhotosInPlace()
            }
        }
    }

    /// Drops trips this device has already marked hidden locally.
    static func withoutLocallyHidden(_ trips: [SocialFeedTrip]) -> [SocialFeedTrip] {
        let hidden = TripManager.locallyPrivateTripIds(among: trips.map(\.id))
        guard !hidden.isEmpty else { return trips }
        return trips.filter { !hidden.contains($0.id) }
    }

    private func filterLocallyHidden(_ items: [SocialFeedTrip]) -> [SocialFeedTrip] {
        let hidden = hiddenIDsProvider(items.map(\.id), feedType == .discovery)
        guard !hidden.isEmpty else { return items }
        return items.filter { !hidden.contains($0.id) }
    }

    func removeOptimistically(tripId: UUID) {
        trips.removeAll { $0.id == tripId }
        lastLoadedAt = nil
    }

    func loadMoreIfNeeded(currentItem: SocialFeedTrip) async {
        guard let last = trips.last, currentItem.id == last.id else { return }
        await loadMore()
    }

    /// Continues pagination from `nextCursor` — usable both from `.onAppear` on
    /// the last card and from an explicit continuation button when local hiding
    /// emptied the first `maxHiddenSkipHops` pages while `hasMore` is still true.
    func loadMore() async {
        // Guard against firing pagination while a refresh is in flight or after
        // the server snapshot cursor expired (Smart Feed bug fix #2).
        guard !isLoading, hasMore, !isLoadingMore, !cursorExpired else { return }
        let myGen = refreshGeneration
        isLoadingMore = true
        let task = Task { [weak self] in
            guard let self else { return }
            await self.fetchPage(replace: false, generation: myGen)
        }
        loadMoreTask = task
        await task.value
        if refreshGeneration == myGen {
            loadMoreTask = nil
            isLoadingMore = false
        }
    }

    private func makeRequest(cursor: String?, includeSeen: Bool) -> SocialFeedRequest {
        let requestType: String?
        switch feedType {
        case .following:
            requestType = FeedType.following.rawValue
        case .discovery:
            requestType = legacyDiscoveryFallback ? nil : FeedType.discovery.rawValue
        }
        let seenPayload: [SocialFeedSeenEntry]?
        if includeSeen && feedType == .discovery && !legacyDiscoveryFallback {
            let entries = seenEntriesProvider()
            seenPayload = entries.isEmpty ? nil : entries
        } else {
            seenPayload = nil
        }
        return SocialFeedRequest(
            limit: 20,
            cursor: cursor,
            type: requestType,
            seen: seenPayload
        )
    }

    private func performFetch(_ req: SocialFeedRequest) async throws -> SocialFeedResponse {
        do {
            return try await fetcher(req)
        } catch let e as APIError {
            // Backward compatibility: older backend versions only know
            // "all" / "following" and return VALIDATION_FAILED for "discovery"
            // on page 1. Only latch fallback AFTER the legacy request succeeds.
            if case .validationFailed = e,
               feedType == .discovery,
               !legacyDiscoveryFallback,
               req.cursor == nil,
               req.type == FeedType.discovery.rawValue {
                let fallbackReq = SocialFeedRequest(
                    limit: req.limit,
                    cursor: nil,
                    type: nil,
                    seen: nil
                )
                let fallbackRes = try await fetcher(fallbackReq)
                legacyDiscoveryFallback = true
                return fallbackRes
            }
            throw e
        }
    }

    private func fetchPage(replace: Bool, generation myGen: Int) async {
        var cursorToRequest: String? = replace ? nil : nextCursor
        var visitedCursors = Set<String>()
        if let initialCursor = cursorToRequest {
            visitedCursors.insert(initialCursor)
        }
        var accumulated: [SocialFeedTrip] = []
        var latestNextCursor: String? = nil
        var allFetchedForReactions: [SocialFeedTrip] = []
        let existingIds = replace ? Set<UUID>() : Set(trips.map(\.id))
        var seenInBatch = existingIds
        var hops = 0

        do {
            while true {
                let req = makeRequest(cursor: cursorToRequest, includeSeen: replace && hops == 0)
                let res = try await performFetch(req)
                try Task.checkCancellation()
                guard refreshGeneration == myGen else { return }

                allFetchedForReactions.append(contentsOf: res.trips)
                let served = filterLocallyHidden(res.trips)
                for item in served where !seenInBatch.contains(item.id) {
                    seenInBatch.insert(item.id)
                    accumulated.append(item)
                }
                latestNextCursor = res.nextCursor

                // Bug fix #3: if local privacy/discovery-mute filtering stripped
                // every card from this page (or all items were duplicates), keep
                // paging forward up to `maxHiddenSkipHops` while guarding against
                // a repeating cursor cycle.
                let needsContinuation = accumulated.isEmpty
                    && !res.trips.isEmpty
                    && latestNextCursor != nil
                    && hops < maxHiddenSkipHops
                if needsContinuation, let next = latestNextCursor {
                    if visitedCursors.contains(next) {
                        latestNextCursor = nil
                        break
                    }
                    visitedCursors.insert(next)
                    cursorToRequest = next
                    hops += 1
                    continue
                }
                break
            }

            guard refreshGeneration == myGen else { return }

            // Atomic commit of trips + nextCursor + hasMore + cursorExpired.
            if replace {
                trips = accumulated
                cursorExpired = false
            } else if !accumulated.isEmpty {
                trips.append(contentsOf: accumulated)
            }
            for t in allFetchedForReactions { knownReactions[t.id] = t.myReaction }
            nextCursor = latestNextCursor
            hasMore = latestNextCursor != nil
            lastError = nil
            lastLoadedAt = Date()
            coldStartRetries = 0
        } catch is CancellationError {
            scheduleColdStartRetry(replace: replace)
        } catch let e as APIError {
            guard refreshGeneration == myGen else { return }
            if case .network(let urlErr) = e, urlErr.code == .cancelled {
                scheduleColdStartRetry(replace: replace)
                return
            }
            if case .feedCursorExpired = e {
                if !replace {
                    // Snapshot TTL elapsed mid-scroll: preserve loaded cards,
                    // stop pagination, and surface explicit refresh banner.
                    cursorExpired = true
                    hasMore = false
                    lastError = nil
                } else {
                    lastError = e
                }
                return
            }
            lastError = e
            socialLog.error("feed fetch failed: \(String(describing: e))")

            let isTransient: Bool
            switch e {
            case .network: isTransient = true
            case .invalidHTTPStatus(let code): isTransient = code >= 500
            case .unknownServer, .tooManyRequests: isTransient = true
            default: isTransient = false
            }
            if isTransient { scheduleColdStartRetry(replace: replace) }
        } catch {
            socialLog.error("feed fetch error: \(error.localizedDescription)")
        }
    }

    private func scheduleColdStartRetry(replace: Bool) {
        guard !isOfflineProvider() else { return }
        guard replace, trips.isEmpty, coldStartRetries < maxColdStartRetries else { return }
        coldStartRetries += 1
        let attempt = coldStartRetries
        let maxAttempts = maxColdStartRetries
        let mySession = sessionGeneration
        coldStartRetryTask?.cancel()
        coldStartRetryTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled, let self else { return }
            guard self.sessionGeneration == mySession,
                  self.currentTask == nil,
                  self.trips.isEmpty else { return }
            socialLog.notice("feed cold-start auto-retry \(attempt)/\(maxAttempts)")
            await self.refresh()
        }
    }

    // MARK: - Reactions (optimistic)

    private var siblingStore: SocialFeedStore? {
        if self === Self.shared { return Self.following }
        if self === Self.following { return Self.shared }
        return nil
    }

    private func applyLocalReaction(tripId: UUID, countDelta: Int, myReaction: String?) {
        if let idx = trips.firstIndex(where: { $0.id == tripId }) {
            let currentTrip = trips[idx]
            let updatedCount = max(0, currentTrip.reactionCount + countDelta)
            trips[idx] = currentTrip.with(reactionCount: updatedCount, myReaction: myReaction)
        }
        knownReactions[tripId] = myReaction
    }

    func toggleReaction(
        for tripId: UUID,
        emoji: String,
        currentReactionHint: String?? = nil
    ) async {
        let mySession = sessionGeneration
        let current: String?
        if let hint = currentReactionHint {
            current = hint
        } else if let idx = trips.firstIndex(where: { $0.id == tripId }) {
            current = trips[idx].myReaction
        } else if let known = knownReactions[tripId] {
            current = known
        } else if let sibling = siblingStore {
            if let sIdx = sibling.trips.firstIndex(where: { $0.id == tripId }) {
                current = sibling.trips[sIdx].myReaction
            } else {
                current = sibling.knownReactions[tripId] ?? nil
            }
        } else {
            current = nil
        }

        let wasMine = current != nil
        let wasSameEmoji = current == emoji
        let newMine: String? = wasSameEmoji ? nil : emoji
        let countDelta: Int
        if wasSameEmoji {
            countDelta = -1
        } else if wasMine {
            countDelta = 0
        } else {
            countDelta = 1
        }

        applyLocalReaction(tripId: tripId, countDelta: countDelta, myReaction: newMine)
        siblingStore?.applyLocalReaction(tripId: tripId, countDelta: countDelta, myReaction: newMine)

        do {
            if wasSameEmoji {
                let _: SocialReactResponse = try await APIClient.shared.post(
                    APIEndpoint.socialUnreact, body: SocialUnreactRequest(tripId: tripId))
            } else {
                let _: SocialReactResponse = try await APIClient.shared.post(
                    APIEndpoint.socialReact, body: SocialReactRequest(tripId: tripId, emoji: emoji))
            }
            if sessionGeneration == mySession, !wasSameEmoji {
                FeedSeenTracker.shared.record(tripId: tripId, state: .engaged)
            }
        } catch {
            if sessionGeneration == mySession {
                applyLocalReaction(tripId: tripId, countDelta: -countDelta, myReaction: current)
                siblingStore?.applyLocalReaction(tripId: tripId, countDelta: -countDelta, myReaction: current)
            }
            socialLog.error("react toggle failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Clear (on sign out)

    func clear() {
        sessionGeneration &+= 1
        refreshGeneration &+= 1
        reconcileGeneration &+= 1
        currentTask?.cancel()
        currentTask = nil
        loadMoreTask?.cancel()
        loadMoreTask = nil
        reconcileTask?.cancel()
        reconcileTask = nil
        coldStartRetryTask?.cancel()
        coldStartRetryTask = nil
        pendingPhotoReconcile = false
        legacyDiscoveryFallback = false
        trips = []
        nextCursor = nil
        hasMore = true
        cursorExpired = false
        isLoading = false
        isLoadingMore = false
        lastError = nil
        lastLoadedAt = nil
        knownReactions = [:]
        onClearSeen()
    }
}

extension Notification.Name {
    /// Posted (userInfo: ["tripId": UUID, "delta": Int]) when the signed-in
    /// user posts (+1) or deletes (−1) a comment, so cached feed cards bump
    /// their «💬 N» counter without a `/social/feed` round-trip. Poster:
    /// `TripCommentsStore.post` / `.delete` on server-confirmed success.
    static let tripCommentCountChanged = Notification.Name("tripCommentCountChanged")
}

// The two `with(...)` rebuilds this store used to own privately now live in
// `SocialReactions.swift` — `PublicProfileView` draws the same card over its
// own array of trips and needs the identical optimistic bump.
