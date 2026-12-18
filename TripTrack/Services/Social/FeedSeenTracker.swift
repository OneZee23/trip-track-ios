import Foundation

/// Local ring-buffer tracker for feed seen-state (0.9.7 Smart Feed).
///
/// Tracks the strongest interaction observed for up to `maxEntries` trips
/// over a 30-day rolling TTL:
/// - `.viewed`: card remained ≥50% inside the feed scroll viewport for ≥1.5 s
/// - `.opened`: viewer opened the trip detail or comments sheet
/// - `.engaged`: viewer reacted to or commented on the trip
///
/// States are strictly monotonic (`viewed < opened < engaged`). Sent on page 1
/// of `POST /social/feed` (`type: "discovery"`) so the ranking engine applies
/// soft seen-decay instead of resurfacing already-read trips at the top.
@MainActor
final class FeedSeenTracker {
    enum State: String, Codable, Comparable {
        case viewed
        case opened
        case engaged

        private var rank: Int {
            switch self {
            case .viewed: return 1
            case .opened: return 2
            case .engaged: return 3
            }
        }

        static func < (lhs: State, rhs: State) -> Bool {
            lhs.rank < rhs.rank
        }
    }

    struct Record: Codable, Equatable {
        let id: UUID
        var state: State
        var updatedAt: Date
    }

    static let shared = FeedSeenTracker()
    static let maxEntries = 200
    static let ttl: TimeInterval = 30 * 24 * 60 * 60
    private static let defaultStorageKey = "triptrack.social.feed.seen.v1"

    private let defaults: UserDefaults
    private let storageKey: String
    private let now: () -> Date
    private var records: [UUID: Record] = [:]

    init(
        defaults: UserDefaults = .standard,
        storageKey: String = FeedSeenTracker.defaultStorageKey,
        now: @escaping () -> Date = Date.init
    ) {
        self.defaults = defaults
        self.storageKey = storageKey
        self.now = now
        load()
    }

    /// Records or monotonically promotes the seen state for `tripId`.
    func record(tripId: UUID, state: State) {
        let currentNow = now()
        if var existing = records[tripId],
           currentNow.timeIntervalSince(existing.updatedAt) <= Self.ttl {
            let promoted = state > existing.state
            let shouldRefreshTimestamp = currentNow.timeIntervalSince(existing.updatedAt) >= 60
            guard promoted || shouldRefreshTimestamp else { return }
            if promoted {
                existing.state = state
            }
            existing.updatedAt = currentNow
            records[tripId] = existing
        } else {
            records[tripId] = Record(id: tripId, state: state, updatedAt: currentNow)
        }
        pruneAndTrim(referenceDate: currentNow)
        save()
    }

    func state(for tripId: UUID) -> State? {
        let currentNow = now()
        guard let record = records[tripId] else { return nil }
        guard currentNow.timeIntervalSince(record.updatedAt) <= Self.ttl else { return nil }
        return record.state
    }

    /// Returns bounded, non-expired seen entries ordered newest-first for page 1
    /// of `/social/feed`.
    func payloadEntries(limit: Int = FeedSeenTracker.maxEntries) -> [SocialFeedSeenEntry] {
        let currentNow = now()
        let beforeCount = records.count
        pruneAndTrim(referenceDate: currentNow)
        if records.count != beforeCount {
            save()
        }
        let capped = max(0, min(limit, Self.maxEntries))
        guard capped > 0 else { return [] }
        return records.values
            .sorted { $0.updatedAt > $1.updatedAt }
            .prefix(capped)
            .map { SocialFeedSeenEntry(tripId: $0.id, state: $0.state.rawValue) }
    }

    /// Wipes local seen history (called on sign-out / account switch).
    func clear() {
        records.removeAll()
        defaults.removeObject(forKey: storageKey)
    }

    // MARK: - Persistence

    private func pruneAndTrim(referenceDate: Date) {
        let cutoff = referenceDate.addingTimeInterval(-Self.ttl)
        records = records.filter { $0.value.updatedAt >= cutoff }
        if records.count > Self.maxEntries {
            let keep = records.values
                .sorted { $0.updatedAt > $1.updatedAt }
                .prefix(Self.maxEntries)
            records = Dictionary(uniqueKeysWithValues: keep.map { ($0.id, $0) })
        }
    }

    private func load() {
        guard let data = defaults.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Record].self, from: data) else {
            records = [:]
            return
        }
        records = Dictionary(uniqueKeysWithValues: decoded.map { ($0.id, $0) })
        pruneAndTrim(referenceDate: now())
    }

    private func save() {
        let list = Array(records.values)
        guard let data = try? JSONEncoder().encode(list) else { return }
        defaults.set(data, forKey: storageKey)
    }
}
