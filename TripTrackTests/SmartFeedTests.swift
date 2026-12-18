import XCTest
import CoreData
@testable import TripTrack

final class SmartFeedTests: XCTestCase {

    // MARK: - Helpers

    private static func makeAuthor(id: UUID = UUID()) -> SocialAuthor {
        SocialAuthor(
            id: id,
            displayName: "Driver",
            avatarEmoji: "🚗",
            profileLevel: 5,
            isPlus: false,
            avatarFrame: nil
        )
    }

    private static func makeFeedTrip(
        id: UUID = UUID(),
        startDate: Date = Date(timeIntervalSince1970: 1_700_000_000),
        photoCount: Int = 0,
        firstPhotoThumbnailUrl: String? = nil,
        publishedAt: Date? = nil,
        discoveryAt: Date? = nil,
        source: TripOrigin? = .recorded,
        previewBreaks: [Int]? = [2]
    ) -> SocialFeedTrip {
        SocialFeedTrip(
            id: id,
            author: makeAuthor(),
            title: "Mountain Pass",
            description: "Great drive",
            startDate: startDate,
            endDate: startDate.addingTimeInterval(3600),
            distance: 42_000,
            duration: 3600,
            maxSpeed: 30,
            elevation: 650,
            maxAltitude: 1200,
            drivingTime: 3400,
            stoppedTime: 200,
            region: "Altai",
            isPrivate: false,
            previewPolyline: nil,
            previewBreaks: previewBreaks,
            photoCount: photoCount,
            firstPhotoThumbnail: nil,
            firstPhotoThumbnailUrl: firstPhotoThumbnailUrl,
            vehicle: nil,
            reactionCount: 1,
            reactionBreakdown: [ReactionTally(emoji: "🔥", count: 1)],
            myReaction: nil,
            badgeIds: [],
            commentCountRaw: 2,
            journey: nil,
            source: source,
            publishedAt: publishedAt,
            discoveryAt: discoveryAt
        )
    }

    // MARK: - 1. Backend Contract & Networking

    func testAPIClientErrorEnvelopeParses410FeedCursorExpired() throws {
        let json = """
        {"status":"error","code":"FEED_CURSOR_EXPIRED","message":"Feed cursor expired"}
        """
        let error = APIClient.errorEnvelope(from: Data(json.utf8))
        if case .feedCursorExpired = error {
            // Expected
        } else {
            XCTFail("Expected .feedCursorExpired, got \(String(describing: error))")
        }
    }

    func testAPIClientErrorEnvelopeIgnoresOkEnvelope() {
        let json = """
        {"status":"ok","data":{"trips":[]}}
        """
        XCTAssertNil(APIClient.errorEnvelope(from: Data(json.utf8)))
    }

    func testSeenEntryEncodesTripIdKey() throws {
        let id = UUID()
        let entry = SocialFeedSeenEntry(tripId: id, state: "opened")
        let data = try JSONEncoder().encode(entry)
        let dict = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: String])
        XCTAssertEqual(dict["tripId"], id.uuidString)
        XCTAssertEqual(dict["state"], "opened")
        XCTAssertNil(dict["id"], "Backend contract requires 'tripId', not 'id'")
    }

    func testSocialFeedTripDecodesSmartFeedAndLegacyPayloads() throws {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let tripId = UUID()
        let authorId = UUID()

        let fullJSON = """
        {
          "id": "\(tripId.uuidString)",
          "title": "Coast",
          "description": "Sunny",
          "startDate": "2026-06-01T10:00:00Z",
          "endDate": "2026-06-01T12:00:00Z",
          "distance": 55000,
          "maxSpeed": 28,
          "duration": 7200,
          "elevation": 320,
          "region": "Crimea",
          "photoCount": 3,
          "firstPhotoThumbnailUrl": "https://cdn.example.com/p/1.jpg?sig=abc",
          "author": {"id":"\(authorId.uuidString)","displayName":"Alex","profileLevel":4},
          "reactionCount": 2,
          "reactionBreakdown": [],
          "badgeIds": [],
          "commentCount": 1,
          "publishedAt": "2026-06-02T10:00:00Z",
          "discoveryAt": "2026-06-03T10:00:00Z"
        }
        """
        let full = try decoder.decode(SocialFeedTrip.self, from: Data(fullJSON.utf8))
        XCTAssertEqual(full.firstPhotoThumbnailUrl, "https://cdn.example.com/p/1.jpg?sig=abc")
        XCTAssertNotNil(full.publishedAt)
        XCTAssertNotNil(full.discoveryAt)
        XCTAssertEqual(full.effectivePublishDate, full.discoveryAt)

        let legacyJSON = """
        {
          "id": "\(tripId.uuidString)",
          "startDate": "2026-06-01T10:00:00Z",
          "distance": 12000,
          "maxSpeed": 20,
          "duration": 900,
          "elevation": 10,
          "photoCount": 0,
          "author": {"id":"\(authorId.uuidString)","profileLevel":1},
          "reactionCount": 0,
          "reactionBreakdown": [],
          "badgeIds": [],
          "commentCount": 0
        }
        """
        let legacy = try decoder.decode(SocialFeedTrip.self, from: Data(legacyJSON.utf8))
        XCTAssertNil(legacy.firstPhotoThumbnailUrl)
        XCTAssertNil(legacy.publishedAt)
        XCTAssertNil(legacy.discoveryAt)
        XCTAssertNil(legacy.effectivePublishDate)
    }

    func testSocialReactionsPreserveSmartFeedFields() {
        let published = Date(timeIntervalSince1970: 1_700_100_000)
        let discovery = Date(timeIntervalSince1970: 1_700_200_000)
        let original = Self.makeFeedTrip(
            photoCount: 4,
            firstPhotoThumbnailUrl: "https://cdn.example.com/thumb.jpg",
            publishedAt: published,
            discoveryAt: discovery,
            source: .manual,
            previewBreaks: [5, 9]
        )

        let withComment = original.with(commentCount: 7)
        XCTAssertEqual(withComment.commentCount, 7)
        XCTAssertEqual(withComment.firstPhotoThumbnailUrl, original.firstPhotoThumbnailUrl)
        XCTAssertEqual(withComment.publishedAt, published)
        XCTAssertEqual(withComment.discoveryAt, discovery)
        XCTAssertEqual(withComment.source, .manual)
        XCTAssertEqual(withComment.previewBreaks, [5, 9])

        let withReaction = original.with(reactionCount: 5, myReaction: "🔥")
        XCTAssertEqual(withReaction.reactionCount, 5)
        XCTAssertEqual(withReaction.myReaction, "🔥")
        XCTAssertEqual(withReaction.firstPhotoThumbnailUrl, original.firstPhotoThumbnailUrl)
        XCTAssertEqual(withReaction.publishedAt, published)
        XCTAssertEqual(withReaction.discoveryAt, discovery)
        XCTAssertEqual(withReaction.source, .manual)
        XCTAssertEqual(withReaction.previewBreaks, [5, 9])
    }

    // MARK: - 2. FeedSeenTracker

    @MainActor
    func testFeedSeenTrackerMonotonicPromotionTTLCapAndClear() {
        let suiteName = "SmartFeedTests.FeedSeenTracker.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var clock = Date(timeIntervalSince1970: 1_700_000_000)
        let tracker = FeedSeenTracker(
            defaults: defaults,
            storageKey: "seen_test",
            now: { clock }
        )

        let id = UUID()
        tracker.record(tripId: id, state: .viewed)
        XCTAssertEqual(tracker.payloadEntries().first?.state, "viewed")

        tracker.record(tripId: id, state: .opened)
        XCTAssertEqual(tracker.payloadEntries().first?.state, "opened")

        tracker.record(tripId: id, state: .engaged)
        XCTAssertEqual(tracker.payloadEntries().first?.state, "engaged")

        // Downgrades must be ignored
        tracker.record(tripId: id, state: .viewed)
        tracker.record(tripId: id, state: .opened)
        XCTAssertEqual(tracker.payloadEntries().first?.state, "engaged")

        // Cap at 200 entries
        for i in 0..<230 {
            clock = clock.addingTimeInterval(Double(i + 1))
            tracker.record(tripId: UUID(), state: .viewed)
        }
        XCTAssertEqual(tracker.payloadEntries().count, FeedSeenTracker.maxEntries)

        // 30-day TTL expires old entries
        clock = clock.addingTimeInterval(31 * 86_400)
        XCTAssertTrue(tracker.payloadEntries().isEmpty)

        // Clear removes everything
        tracker.record(tripId: UUID(), state: .opened)
        XCTAssertEqual(tracker.payloadEntries().count, 1)
        tracker.clear()
        XCTAssertTrue(tracker.payloadEntries().isEmpty)
    }

    // MARK: - 3. SocialFeedStore Behavior & Bug Fixes

    @MainActor
    func testStoreSendsSeenOnPageOneOnlyAndHandlesCursorExpired() async {
        var requests: [SocialFeedRequest] = []
        let seenTrip = UUID()
        let t1 = Self.makeFeedTrip()
        let t2 = Self.makeFeedTrip()

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { req in
                requests.append(req)
                if req.cursor == nil {
                    return SocialFeedResponse(trips: [t1, t2], nextCursor: "snap:1")
                }
                throw APIError.feedCursorExpired
            },
            seenEntriesProvider: { [SocialFeedSeenEntry(tripId: seenTrip, state: "opened")] }
        )

        await store.refresh()
        XCTAssertEqual(requests.count, 1)
        XCTAssertEqual(requests[0].type, "discovery")
        XCTAssertEqual(requests[0].seen?.count, 1)
        XCTAssertEqual(requests[0].seen?.first?.tripId, seenTrip)
        XCTAssertEqual(store.trips.map(\.id), [t1.id, t2.id])
        XCTAssertFalse(store.cursorExpired)

        // Trigger pagination → receives FEED_CURSOR_EXPIRED
        await store.loadMoreIfNeeded(currentItem: t2)
        XCTAssertEqual(requests.count, 2)
        XCTAssertNil(requests[1].seen, "seen must only be sent on page 1")
        XCTAssertEqual(requests[1].cursor, "snap:1")
        XCTAssertTrue(store.cursorExpired)
        XCTAssertEqual(store.trips.map(\.id), [t1.id, t2.id], "existing trips must stay put on cursor expiry")

        // Further loadMore calls are blocked until explicit refresh
        await store.loadMoreIfNeeded(currentItem: t2)
        XCTAssertEqual(requests.count, 2)

        // Explicit refresh clears cursorExpired
        await store.refresh()
        XCTAssertEqual(requests.count, 3)
        XCTAssertFalse(store.cursorExpired)
    }

    @MainActor
    func testStoreLegacyDiscoveryFallbackOnValidationFailed() async {
        var sentTypes: [String?] = []
        let t1 = Self.makeFeedTrip()

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { req in
                sentTypes.append(req.type)
                if req.type == "discovery" {
                    throw APIError.validationFailed("Invalid feed type")
                }
                return SocialFeedResponse(trips: [t1], nextCursor: nil)
            }
        )

        await store.refresh()
        XCTAssertEqual(sentTypes, ["discovery", nil])
        XCTAssertEqual(store.trips.map(\.id), [t1.id])

        // Subsequent refreshes remember the legacy server and skip "discovery"
        await store.refresh()
        XCTAssertEqual(sentTypes, ["discovery", nil, nil])
    }

    @MainActor
    func testStoreSkipsEmptyFilteredPagesAndStopsOnCursorCycle() async {
        let hidden1 = Self.makeFeedTrip()
        let hidden2 = Self.makeFeedTrip()
        let visible = Self.makeFeedTrip()
        var cursors: [String?] = []

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { req in
                cursors.append(req.cursor)
                switch req.cursor {
                case nil:
                    return SocialFeedResponse(trips: [hidden1], nextCursor: "c1")
                case "c1":
                    return SocialFeedResponse(trips: [hidden2], nextCursor: "c2")
                default:
                    return SocialFeedResponse(trips: [visible], nextCursor: nil)
                }
            },
            hiddenIDsProvider: { ids, includeDiscoveryExcluded in
                XCTAssertTrue(includeDiscoveryExcluded)
                return Set(ids).intersection([hidden1.id, hidden2.id])
            }
        )

        await store.refresh()
        XCTAssertEqual(cursors, [nil, "c1", "c2"])
        XCTAssertEqual(store.trips.map(\.id), [visible.id])

        // Cycle protection: repeating cursor terminates immediately
        var cycleCalls = 0
        let cyclicStore = SocialFeedStore(
            type: .discovery,
            fetcher: { _ in
                cycleCalls += 1
                return SocialFeedResponse(trips: [hidden1], nextCursor: "same")
            },
            hiddenIDsProvider: { _, _ in [hidden1.id] }
        )
        await cyclicStore.refresh()
        XCTAssertEqual(cycleCalls, 2, "Must break once a previously visited cursor repeats")
        XCTAssertTrue(cyclicStore.trips.isEmpty)
    }

    @MainActor
    func testStoreReconcilePhotosInPlacePreservesOrderAndPagination() async {
        let t1 = Self.makeFeedTrip(photoCount: 0, firstPhotoThumbnailUrl: nil)
        let t2 = Self.makeFeedTrip(photoCount: 1, firstPhotoThumbnailUrl: "https://cdn.example.com/old.jpg")
        let t3 = Self.makeFeedTrip(photoCount: 0, firstPhotoThumbnailUrl: nil)
        var page1CallCount = 0

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { req in
                if req.cursor == nil {
                    page1CallCount += 1
                    if page1CallCount == 1 {
                        return SocialFeedResponse(trips: [t1, t2], nextCursor: "c2")
                    }
                    // Photo reconcile returns updated counts/thumbnails on page 1
                    let updatedT1 = Self.makeFeedTrip(
                        id: t1.id,
                        photoCount: 2,
                        firstPhotoThumbnailUrl: "https://cdn.example.com/new1.jpg"
                    )
                    return SocialFeedResponse(trips: [updatedT1], nextCursor: "c2")
                }
                return SocialFeedResponse(trips: [t3], nextCursor: nil)
            }
        )

        await store.refresh()
        await store.loadMoreIfNeeded(currentItem: t2)
        XCTAssertEqual(store.trips.map(\.id), [t1.id, t2.id, t3.id])

        await store.reconcilePhotosInPlace()
        // All 3 trips remain in place (page 2 not wiped!) while t1's photo fields update.
        XCTAssertEqual(store.trips.map(\.id), [t1.id, t2.id, t3.id])
        XCTAssertEqual(store.trips[0].photoCount, 2)
        XCTAssertEqual(store.trips[0].firstPhotoThumbnailUrl, "https://cdn.example.com/new1.jpg")
    }

    @MainActor
    func testStoreClearCallsOnClearSeen() async {
        var clearedSeen = false
        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { _ in SocialFeedResponse(trips: [], nextCursor: nil) },
            onClearSeen: { clearedSeen = true }
        )
        store.clear()
        XCTAssertTrue(clearedSeen)
    }

    // MARK: - 4. Visibility, CoreData v26 & Sync Payload

    func testTripVisibilityFlagRoundTrip() {
        XCTAssertEqual(TripVisibility(isPrivate: true, excludeFromDiscovery: false), .onlyMe)
        XCTAssertEqual(TripVisibility(isPrivate: true, excludeFromDiscovery: true), .onlyMe)
        XCTAssertEqual(TripVisibility(isPrivate: false, excludeFromDiscovery: true), .profileAndFollowers)
        XCTAssertEqual(TripVisibility(isPrivate: false, excludeFromDiscovery: false), .profileAndDiscovery)

        XCTAssertTrue(TripVisibility.onlyMe.isPrivate)
        XCTAssertFalse(TripVisibility.profileAndFollowers.isPrivate)
        XCTAssertTrue(TripVisibility.profileAndFollowers.excludeFromDiscovery)
        XCTAssertFalse(TripVisibility.profileAndDiscovery.excludeFromDiscovery)
    }

    func testUpdateVisibilityPublicToPublicNeverUnpublishesAndSyncPayloadCarriesFlag() throws {
        let pc = PersistenceController(inMemory: true)
        let repo = CoreDataTripRepository(persistenceController: pc)

        let id = UUID()
        let entity = TripEntity(context: pc.container.viewContext)
        entity.id = id
        entity.startDate = Date()
        entity.endDate = Date().addingTimeInterval(600)
        entity.isPrivate = false
        entity.excludeFromDiscovery = false
        entity.serverCreatedAt = Date()
        entity.syncStatus = SyncStatus.synced.rawValue
        try pc.container.viewContext.save()

        repo.updateVisibility(for: id, isPrivate: false, excludeFromDiscovery: true)

        let fetched = try XCTUnwrap(repo.fetchTripDetail(id: id))
        XCTAssertEqual(fetched.isPrivate, false)
        XCTAssertEqual(fetched.excludeFromDiscovery, true)
        XCTAssertEqual(fetched.visibility, .profileAndFollowers)

        let refreshedEntity = try XCTUnwrap(repo.fetchEntity(id: id))
        XCTAssertNotNil(refreshedEntity.serverCreatedAt, "Public↔Public flip must never clear serverCreatedAt or unpublish")

        let payload = TripSyncPayload(trip: fetched, entity: refreshedEntity)
        XCTAssertEqual(payload.excludeFromDiscovery, true)
    }

    func testApplyRemoteTripRespectsLocalEditsForExcludeFromDiscovery() throws {
        let pc = PersistenceController(inMemory: true)
        let repo = CoreDataTripRepository(persistenceController: pc)
        let id = UUID()

        let remoteTrue = TripSyncPayload(
            id: id, title: "Road", description: nil,
            startDate: Date(), endDate: Date(),
            distance: 15_000, maxSpeed: 25, averageSpeed: 15, fuelUsed: 0, elevation: 0,
            maxAltitude: nil, drivingTime: nil, stoppedTime: nil, region: nil,
            isPrivate: false, excludeFromDiscovery: true,
            vehicleId: nil, fuelCurrency: nil, previewPolyline: nil,
            badgesJson: nil, xpEarned: 10,
            conflictVersion: 1, lastModifiedAt: Date(),
            serverCreatedAt: Date(), trackPoints: nil, photos: nil
        )
        repo.applyRemoteTrip(remoteTrue)
        XCTAssertEqual(repo.fetchTripDetail(id: id)?.excludeFromDiscovery, true)

        // Local pending edit flips it back to false; remote pull must not clobber it
        let e = try XCTUnwrap(repo.fetchEntity(id: id))
        e.excludeFromDiscovery = false
        e.syncStatus = SyncStatus.pendingUpload.rawValue
        try pc.container.viewContext.save()

        repo.applyRemoteTrip(remoteTrue)
        XCTAssertEqual(repo.fetchTripDetail(id: id)?.excludeFromDiscovery, false)
    }

    // MARK: - 5. Card Policies & Adaptive Finish Screen

    func testDelayedPublishDatePolicyThreshold() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertFalse(SocialFeedCardDatePolicy.isDelayedPublish(startDate: start, effectivePublishDate: nil))
        XCTAssertFalse(SocialFeedCardDatePolicy.isDelayedPublish(
            startDate: start,
            effectivePublishDate: start.addingTimeInterval(86_399)
        ))
        XCTAssertTrue(SocialFeedCardDatePolicy.isDelayedPublish(
            startDate: start,
            effectivePublishDate: start.addingTimeInterval(86_400)
        ))
    }

    func testFeedImpressionPolicyHalfViewportRule() {
        let viewport: CGFloat = 800
        // Fully inside viewport
        XCTAssertTrue(FeedImpressionPolicy.isQualifying(
            frame: CGRect(x: 0, y: 100, width: 360, height: 300),
            viewportHeight: viewport
        ))
        // Exactly 50% visible at top edge
        XCTAssertTrue(FeedImpressionPolicy.isQualifying(
            frame: CGRect(x: 0, y: -150, width: 360, height: 300),
            viewportHeight: viewport
        ))
        // Only 40% visible at bottom edge
        XCTAssertFalse(FeedImpressionPolicy.isQualifying(
            frame: CGRect(x: 0, y: 680, width: 360, height: 300),
            viewportHeight: viewport
        ))
        // Completely offscreen
        XCTAssertFalse(FeedImpressionPolicy.isQualifying(
            frame: CGRect(x: 0, y: 900, width: 360, height: 300),
            viewportHeight: viewport
        ))
    }

    func testFinishPromptModeClassification() {
        // Frequent road (>= 3 times) is always routine
        XCTAssertEqual(
            TripFinishPromptMode.classify(
                distanceMeters: 25_000,
                timesDriven: 3,
                photoCount: 2,
                discoveryCount: 1,
                isNewRegion: true
            ),
            .routine
        )
        // Short drive (< 10km) with no photos/discoveries/new region → routine
        XCTAssertEqual(
            TripFinishPromptMode.classify(
                distanceMeters: 4_500,
                timesDriven: 1,
                photoCount: 0,
                discoveryCount: 0,
                isNewRegion: false
            ),
            .routine
        )
        // Short drive WITH a photo → event
        XCTAssertEqual(
            TripFinishPromptMode.classify(
                distanceMeters: 4_500,
                timesDriven: 1,
                photoCount: 1,
                discoveryCount: 0,
                isNewRegion: false
            ),
            .event
        )
        // Short drive WITH a discovery or new region → event
        XCTAssertEqual(
            TripFinishPromptMode.classify(
                distanceMeters: 4_500,
                timesDriven: nil,
                photoCount: 0,
                discoveryCount: 1,
                isNewRegion: false
            ),
            .event
        )
        XCTAssertEqual(
            TripFinishPromptMode.classify(
                distanceMeters: 4_500,
                timesDriven: nil,
                photoCount: 0,
                discoveryCount: 0,
                isNewRegion: true
            ),
            .event
        )
        // Longer novel drive (>= 10km, < 3 times) → event
        XCTAssertEqual(
            TripFinishPromptMode.classify(
                distanceMeters: 12_000,
                timesDriven: 2,
                photoCount: 0,
                discoveryCount: 0,
                isNewRegion: false
            ),
            .event
        )
    }

    // MARK: - 6. Regression Tests (Codex 0.9.7 Review)

    func testApplyRemoteTripHigherVersionRebasesLocalExcludeFromDiscovery() throws {
        let pc = PersistenceController(inMemory: true)
        let repo = CoreDataTripRepository(persistenceController: pc)
        let id = UUID()
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)

        let remoteV1 = TripSyncPayload(
            id: id, title: "Pass v1", description: nil,
            startDate: t0, endDate: t0.addingTimeInterval(600),
            distance: 15_000, maxSpeed: 25, averageSpeed: 15, fuelUsed: 0, elevation: 0,
            maxAltitude: nil, drivingTime: nil, stoppedTime: nil, region: nil,
            isPrivate: false, excludeFromDiscovery: false,
            vehicleId: nil, fuelCurrency: nil, previewPolyline: nil,
            badgesJson: nil, xpEarned: 10,
            conflictVersion: 1, lastModifiedAt: t0,
            serverCreatedAt: t0, trackPoints: nil, photos: nil
        )
        repo.applyRemoteTrip(remoteV1)

        // Local user flips visibility to Profile & Followers (excludeFromDiscovery = true) offline
        repo.updateVisibility(for: id, isPrivate: false, excludeFromDiscovery: true)
        let localBefore = try XCTUnwrap(repo.fetchEntity(id: id))
        localBefore.lastModifiedAt = t0.addingTimeInterval(10)
        try pc.container.viewContext.save()

        // Meanwhile another device edits the title and server bumps conflictVersion = 2
        let remoteV2 = TripSyncPayload(
            id: id, title: "Pass v2 from iPad", description: "Edited elsewhere",
            startDate: t0, endDate: t0.addingTimeInterval(600),
            distance: 15_000, maxSpeed: 25, averageSpeed: 15, fuelUsed: 0, elevation: 0,
            maxAltitude: nil, drivingTime: nil, stoppedTime: nil, region: nil,
            isPrivate: false, excludeFromDiscovery: false,
            vehicleId: nil, fuelCurrency: nil, previewPolyline: nil,
            badgesJson: nil, xpEarned: 10,
            conflictVersion: 2, lastModifiedAt: t0.addingTimeInterval(60),
            serverCreatedAt: t0, trackPoints: nil, photos: nil
        )
        repo.applyRemoteTrip(remoteV2)

        let merged = try XCTUnwrap(repo.fetchEntity(id: id))
        XCTAssertEqual(merged.title, "Pass v2 from iPad", "Higher remote version metadata still applies")
        XCTAssertEqual(merged.excludeFromDiscovery, true, "Local pending excludeFromDiscovery must survive higher remote version")
        XCTAssertEqual(merged.conflictVersion, 2, "Must rebase conflictVersion so next push succeeds")
        XCTAssertEqual(merged.syncStatus, SyncStatus.pendingUpload.rawValue, "Must stay pendingUpload to push local flag")
        XCTAssertGreaterThan(
            merged.lastModifiedAt ?? .distantPast,
            remoteV2.lastModifiedAt,
            "Rebased lastModifiedAt must be strictly greater than server timestamp"
        )
    }

    @MainActor
    func testConcurrentLoadMoreAndRefreshDoesNotDeadlockPagination() async {
        let t1 = Self.makeFeedTrip()
        let t2 = Self.makeFeedTrip()
        let t3 = Self.makeFeedTrip()
        var page2Continuation: CheckedContinuation<SocialFeedResponse, Error>?
        var page2Requests = 0

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { req in
                if req.cursor == nil {
                    return SocialFeedResponse(trips: [t1], nextCursor: "c1")
                }
                page2Requests += 1
                if page2Requests == 1 {
                    return try await withTaskCancellationHandler {
                        try await withCheckedThrowingContinuation { cont in
                            page2Continuation = cont
                        }
                    } onCancel: {
                        Task { @MainActor in
                            page2Continuation?.resume(throwing: CancellationError())
                            page2Continuation = nil
                        }
                    }
                }
                return SocialFeedResponse(trips: [t2, t3], nextCursor: nil)
            }
        )

        await store.refresh()
        XCTAssertEqual(store.trips.map(\.id), [t1.id])

        // Start loadMore in background (hangs on page2Continuation)
        let loadMoreHandle = Task { @MainActor in
            await store.loadMoreIfNeeded(currentItem: t1)
        }
        // Yield so loadMore enters the fetcher
        while page2Continuation == nil {
            await Task.yield()
        }
        XCTAssertTrue(store.isLoadingMore)

        // Trigger refresh while loadMore is in flight
        await store.refresh()
        await loadMoreHandle.value

        XCTAssertFalse(store.isLoadingMore, "refresh() must cancel in-flight loadMore and clear isLoadingMore")
        XCTAssertTrue(store.hasMore)

        // Subsequent pagination must NOT be deadlocked
        await store.loadMoreIfNeeded(currentItem: t1)
        XCTAssertEqual(store.trips.map(\.id), [t1.id, t2.id, t3.id])
        XCTAssertFalse(store.hasMore)
    }

    @MainActor
    func testReconcilePhotosSerializesOverlappingRequests() async {
        let t1 = Self.makeFeedTrip(photoCount: 0, firstPhotoThumbnailUrl: nil)
        var callIndex = 0
        var firstReconcileCont: CheckedContinuation<SocialFeedResponse, Error>?

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { _ in
                callIndex += 1
                if callIndex == 1 {
                    return SocialFeedResponse(trips: [t1], nextCursor: nil)
                }
                if callIndex == 2 {
                    return try await withTaskCancellationHandler {
                        try await withCheckedThrowingContinuation { cont in
                            firstReconcileCont = cont
                        }
                    } onCancel: {
                        Task { @MainActor in
                            firstReconcileCont?.resume(throwing: CancellationError())
                            firstReconcileCont = nil
                        }
                    }
                }
                let newer = Self.makeFeedTrip(
                    id: t1.id,
                    photoCount: 3,
                    firstPhotoThumbnailUrl: "https://cdn.example.com/latest.jpg"
                )
                return SocialFeedResponse(trips: [newer], nextCursor: nil)
            }
        )

        await store.refresh()
        XCTAssertEqual(store.trips[0].photoCount, 0)

        let first = Task { @MainActor in
            await store.reconcilePhotosInPlace()
        }
        while firstReconcileCont == nil {
            await Task.yield()
        }

        // Start a second reconcile — must cancel the first so only latest wins
        await store.reconcilePhotosInPlace()
        await first.value

        XCTAssertEqual(store.trips[0].photoCount, 3)
        XCTAssertEqual(store.trips[0].firstPhotoThumbnailUrl, "https://cdn.example.com/latest.jpg")
    }

    @MainActor
    func testExpiredEngagedEntryDoesNotReviveOnNewView() {
        let suiteName = "SmartFeedTests.ExpiredSeen.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        var clock = Date(timeIntervalSince1970: 1_700_000_000)
        let tracker = FeedSeenTracker(
            defaults: defaults,
            storageKey: "seen_expiry_test",
            now: { clock }
        )

        let id = UUID()
        tracker.record(tripId: id, state: .engaged)
        XCTAssertEqual(tracker.payloadEntries().first?.state, "engaged")

        // Advance past 30-day TTL, then view the trip again (without calling payloadEntries first)
        clock = clock.addingTimeInterval(31 * 86_400)
        tracker.record(tripId: id, state: .viewed)

        let entries = tracker.payloadEntries()
        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries[0].state, "viewed", "Expired .engaged record must not revive on a fresh .viewed")
    }

    @MainActor
    func testLegacyFallbackDoesNotLatchOnFailedFallbackAndResetsOnClear() async {
        var sentTypes: [String?] = []
        var failLegacyFallback = true
        let t1 = Self.makeFeedTrip()

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { req in
                sentTypes.append(req.type)
                if req.type == "discovery" {
                    throw APIError.validationFailed("Invalid feed type")
                }
                if failLegacyFallback {
                    throw APIError.invalidHTTPStatus(503)
                }
                return SocialFeedResponse(trips: [t1], nextCursor: nil)
            }
        )

        // First attempt: discovery fails with validationFailed, fallback fails with serverError → must NOT latch
        await store.refresh()
        XCTAssertEqual(sentTypes, ["discovery", nil])

        // Second attempt: still probes "discovery" first, then fallback succeeds and latches
        failLegacyFallback = false
        await store.refresh()
        XCTAssertEqual(sentTypes, ["discovery", nil, "discovery", nil])

        // Third attempt: latched → skips "discovery"
        await store.refresh()
        XCTAssertEqual(sentTypes, ["discovery", nil, "discovery", nil, nil])

        // clear() resets legacy fallback so next session probes "discovery" again
        store.clear()
        await store.refresh()
        XCTAssertEqual(sentTypes, ["discovery", nil, "discovery", nil, nil, "discovery", nil])
    }

    @MainActor
    func testStoreLoadMoreContinuesWhenHiddenFilterEmptiesFirstFourPages() async {
        let hidden = (0..<4).map { _ in Self.makeFeedTrip() }
        let visible = Self.makeFeedTrip()
        let hiddenIds = Set(hidden.map(\.id))

        let store = SocialFeedStore(
            type: .discovery,
            fetcher: { req in
                switch req.cursor {
                case nil:
                    return SocialFeedResponse(trips: [hidden[0]], nextCursor: "c1")
                case "c1":
                    return SocialFeedResponse(trips: [hidden[1]], nextCursor: "c2")
                case "c2":
                    return SocialFeedResponse(trips: [hidden[2]], nextCursor: "c3")
                case "c3":
                    return SocialFeedResponse(trips: [hidden[3]], nextCursor: "c4")
                default:
                    return SocialFeedResponse(trips: [visible], nextCursor: nil)
                }
            },
            hiddenIDsProvider: { ids, _ in Set(ids).intersection(hiddenIds) }
        )

        // Initial refresh auto-skips up to maxHiddenSkipHops (3), leaving 0 visible trips but hasMore == true
        await store.refresh()
        XCTAssertTrue(store.trips.isEmpty)
        XCTAssertTrue(store.hasMore, "hasMore must remain true so UI can offer manual continuation")

        // Explicit loadMore() fetches page 5 and reveals the visible trip
        await store.loadMore()
        XCTAssertEqual(store.trips.map(\.id), [visible.id])
        XCTAssertFalse(store.hasMore)
    }
}
