#if DEBUG && targetEnvironment(simulator)
import Foundation
import CoreLocation
import UIKit

/// Offline regression fixture for Feed → someone else's trip. No local trip
/// row, credentials or production traffic; the real navigation and detail
/// loading paths remain in use. Unavailable on physical devices and Release.
enum DebugForeignTripFixture {
    static var isRequested: Bool {
        ProcessInfo.processInfo.arguments.contains("-debug-foreign-trip")
    }

    static var slowTrips: Bool {
        ProcessInfo.processInfo.arguments.contains("-debug-slow-foreign-trips")
    }

    /// The author's public profile, offline, for reviewing it in every state:
    /// `-debug-foreign-profile pro|free|new|longname|hugename` (default `pro`);
    /// `longname` needs a smaller size for one line, `hugename` two lines even
    /// at half size. Both names are invented. `pro` wears a
    /// premium background and frame; `new` is the zero-trip newcomer.
    static var profileVariant: String {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-debug-foreign-profile"), i + 1 < args.count else { return "pro" }
        return args[i + 1]
    }

    private static let authorId = "D37A2000-0000-4000-8000-000000000081"

    static var session: URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [ForeignTripURLProtocol.self]
        return URLSession(configuration: config)
    }

    private static let preview: String = {
        let coordinates = (0..<3300).map { i in
            let progress = Double(i) / 3299
            return CLLocationCoordinate2D(
                latitude: 55.75 + progress * 1.2,
                longitude: 37.62 + progress * 2.1 + sin(progress * 32) * 0.025)
        }
        return Trip.encodePolyline(coordinates).base64EncodedString()
    }()

    /// The author's public map, offline (12 Oct 2026). `-debug-foreign-map`
    /// picks the library: `france` (default) — two long drives through France,
    /// the case behind «0 регионов» while the atlas split twenty countries (the
    /// world atlas of 13 Oct splits France too; the rule now lives in
    /// `PublicMapRegionsTileTests`); `heavy` — hundreds of long drives across Russia (a stress
    /// load, nine times the points of any real map); `real` — the shape of the
    /// heaviest real public map, the one that ran a phone hot on 13 Oct.
    static var mapVariant: String {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-debug-foreign-map"), i + 1 < args.count else { return "france" }
        return args[i + 1]
    }

    static let realShape = DebugAtlasLoadProfile.realShape

    private static func publicTrips() -> [[String: Any]] {
        let iso = ISO8601DateFormatter()
        func trip(_ index: Int, from: CLLocationCoordinate2D, to: CLLocationCoordinate2D,
                  points: Int, wiggle: Double, km: Double, region: String,
                  title: String? = nil) -> [String: Any] {
            let coordinates = (0..<points).map { i in
                let p = Double(i) / Double(points - 1)
                return CLLocationCoordinate2D(
                    latitude: from.latitude + (to.latitude - from.latitude) * p + sin(p * 40 + Double(index)) * wiggle,
                    longitude: from.longitude + (to.longitude - from.longitude) * p + cos(p * 33 + Double(index)) * wiggle)
            }
            let start = Date(timeIntervalSince1970: 1_790_000_000 - Double(index) * 86_400)
            return [
                "id": String(format: "D37A2001-0000-4000-8000-%012d", index),
                "startDate": iso.string(from: start),
                "endDate": iso.string(from: start.addingTimeInterval(km * 40)),
                "distance": km * 1000,
                "duration": Int(km * 40),
                "region": region,
                // Названия (0.9.1): строки поездок региона на чужой карте.
                "title": title ?? "Поездка \(index + 1)",
                "previewPolyline": Trip.encodePolyline(coordinates).base64EncodedString(),
            ]
        }
        if mapVariant == "real" {
            // The shape of the heaviest real public map (13 Oct 2026): 43
            // trips, the same preview sizes and distances, 103 797 points,
            // spread over 50–60° N and 48–130° E. Counts only — no person's
            // coordinates are copied; the routes are synthetic.
            return realShape.enumerated().map { i, t in
                let a = Double(i)
                let from = CLLocationCoordinate2D(latitude: 50 + (a * 3.7).truncatingRemainder(dividingBy: 10),
                                                  longitude: 48 + (a * 19).truncatingRemainder(dividingBy: 82))
                // ~1 degree per 70 km eastward, as a long drive goes.
                let to = CLLocationCoordinate2D(latitude: from.latitude + sin(a) * 2,
                                                longitude: from.longitude + t.km / 70)
                return trip(i, from: from, to: to, points: t.points, wiggle: 0.04, km: t.km, region: "Russia")
            }
        }
        if mapVariant == "heavy" {
            // A library like the heaviest real one: ~600 long drives criss-
            // crossing European Russia, 1 500 preview points each.
            return (0..<600).map { i in
                let a = Double(i)
                let from = CLLocationCoordinate2D(latitude: 45 + (a * 7).truncatingRemainder(dividingBy: 15),
                                                  longitude: 30 + (a * 11).truncatingRemainder(dividingBy: 30))
                let to = CLLocationCoordinate2D(latitude: 45 + (a * 13).truncatingRemainder(dividingBy: 15),
                                                longitude: 30 + (a * 5).truncatingRemainder(dividingBy: 30))
                return trip(i, from: from, to: to, points: 1500, wiggle: 0.05, km: 400 + a, region: "Russia")
            }
        }
        return [
            trip(0, from: CLLocationCoordinate2D(latitude: 43.4, longitude: 1.0),
                 to: CLLocationCoordinate2D(latitude: 50.65, longitude: 3.1),
                 points: 2400, wiggle: 0.03, km: 896.3, region: "Occitanie",
                 title: "Toulouse → Lille"),
            trip(1, from: CLLocationCoordinate2D(latitude: 50.6, longitude: 3.0),
                 to: CLLocationCoordinate2D(latitude: 45.8, longitude: 1.3),
                 points: 2400, wiggle: 0.03, km: 945.7, region: "Hauts-de-France",
                 title: "Lille → Limoges"),
        ]
    }

    /// `-debug-foreign-journey`: поездка — плечо публичного путешествия
    /// автора (0.9.2), чтобы экран поездки показал «Часть путешествия».
    private static var withJourney: Bool {
        ProcessInfo.processInfo.arguments.contains("-debug-foreign-journey")
    }

    private static func trip(refreshed: Bool) -> [String: Any] {
        var item = tripItem(refreshed: refreshed)
        if withJourney {
            item["journey"] = ["id": "D37A4000-0000-4000-8000-000000000081", "title": "Тверская петля",
                               "startDate": "2026-09-23T08:00:00Z", "endDate": "2026-09-25T20:00:00Z"]
        }
        return item
    }

    private static func tripItem(refreshed: Bool) -> [String: Any] {
        [
            "id": "D37A1000-0000-4000-8000-000000000081",
            "author": [
                "id": authorId,
                "displayName": "Test Traveller", "avatarEmoji": "🚙", "profileLevel": 21,
                "isPlus": profileVariant == "pro",
                "avatarFrame": profileVariant == "pro" ? "frame_gold" : NSNull()
            ],
            "title": refreshed ? "Foreign trip updated" : "Foreign trip preview",
            "description": "Offline navigation regression fixture.",
            "startDate": "2026-09-24T09:00:00Z",
            "endDate": "2026-09-24T13:00:00Z",
            "distance": 240000, "duration": 14400,
            "maxSpeed": 28, "drivingTime": 13500, "stoppedTime": 900,
            "isPrivate": false, "previewPolyline": preview,
            "photoCount": 0, "reactionCount": 0, "reactionBreakdown": [],
            "badgeIds": [], "commentCount": 0,
            // The car the trip was driven in — the same one the garage holds,
            // with its id, so the chip opens its page (0.9.0).
            "vehicle": ["id": "D37A3000-0000-4000-8000-000000000081", "name": "Jolion",
                        "avatarEmoji": "🚙", "avatarStyle": NSNull()]
        ]
    }

    private static func profile() -> [String: Any] {
        let variant = profileVariant
        let isNew = variant == "new"
        let trips: [[String: Any]] = isNew ? [] : (0..<3).map { i in
            [
                "id": "D37A1000-0000-4000-8000-00000000008\(i + 2)",
                "title": ["Москва → Тверь", "По Подмосковью", "Тверь → Москва"][i],
                "startDate": "2026-09-2\(i)T09:00:00Z",
                "distance": [182_000, 64_000, 179_000][i],
                "duration": [9_600, 4_200, 9_300][i],
                "endDate": "2026-09-2\(i)T12:00:00Z",
                "region": "Moscow Oblast",
                "previewPolyline": preview,
                "isPrivate": false
            ]
        }
        return [
            "id": authorId,
            "displayName": isNew ? "Vixor66" : variant == "longname" ? "Ярослав Подзаборовский" : variant == "hugename" ? "Константин Константинопольский-Преображенский" : "Test Traveller",
            "avatarEmoji": isNew ? "🤠" : "🚙",
            "profileLevel": isNew ? 1 : 21,
            // Inside level 21 (25 000 … 28 500): «Уровни» draws its bar (0.9.1).
            "profileXp": isNew ? 0 : 26_400,
            "profileBackground": variant == "free" ? NSNull() : "plus_nebula",
            "currentStreak": isNew ? 0 : 4, "bestStreak": isNew ? 0 : 12,
            "stats": [
                "totalKm": isNew ? 0 : 12_840, "tripCount": isNew ? 0 : 214,
                "regionsCount": isNew ? 0 : 9, "publicTripCount": isNew ? 0 : 37
            ],
            "activeVehicle": isNew ? NSNull() : [
                "id": "D37A3000-0000-4000-8000-000000000081", "name": "Jolion",
                "level": 7, "odometerKm": 12_840, "avatarEmoji": "🚙", "avatarStyle": NSNull()
            ],
            "recentBadges": isNew ? [] : ["marathon_42", "night_rider", "early_bird", "long_shift", "first_trip"],
            "recentTrips": trips,
            "pinnedTrips": variant == "pro" ? Array(trips.prefix(2)) : [],
            "photos": variant == "pro" ? (0..<5).map { i in
                ["id": String(format: "D37A9200-0000-4000-8000-%012d", i),
                 "thumbnailUrl": "https://profile-fixture.invalid/profile-card/\(i).jpg",
                 "originalUrl": "https://profile-fixture.invalid/profile-card/\(i).jpg"]
            } : [],
            "followerCount": isNew ? 1 : 48, "followingCount": isNew ? 0 : 23,
            "isFollowing": true,
            "bio": isNew ? NSNull() : "Езжу по выходным, люблю старые дороги",
            "isPlus": variant == "pro" || variant == "longname" || variant == "hugename",
            "avatarFrame": variant == "pro" ? "frame_gold" : NSNull()
        ]
    }

    private static func garageVehicle() -> [String: Any] {
        [
            "id": "D37A3000-0000-4000-8000-000000000081", "name": "Jolion",
            "avatarEmoji": "pixel_car_red", "avatarStyle": "crossover", "vehicleType": "car",
            "make": "Haval", "model": "Jolion", "year": 2022, "bodyType": "crossover",
            "level": 7, "odometerKm": 12840, "about": NSNull(),
            "isArchived": false, "soldAt": NSNull(), "plate": NSNull(),
            "mapVisible": true, "photosVisible": true, "createdAt": "2025-03-01T12:00:00Z",
            "drive2Url": "https://www.drive2.ru/r/haval/jolion/123456789/",
            "cardStyle": profileVariant == "pro" ? "card_gold" : "",
            "paintFinish": profileVariant == "pro" ? "matte" : "gloss",
            "modTags": profileVariant == "pro" ? ["CarPlay"] : [],
            "catalogModelId": "haval-jolion", "catalogGenerationId": "haval-jolion-2021",
            "catalogVariantId": "haval-jolion-2021-15t-143-dct7",
            "mods": [
                ["id": "D37A9100-0000-4000-8000-000000000001", "title": "CarPlay", "date": "2026-03-12", "odometerKm": 12000, "photos": []],
                ["id": "D37A9100-0000-4000-8000-000000000002", "title": "Зимние шины", "date": "2025-11-03", "odometerKm": 9000, "photos": []]
            ]
        ]
    }

    private static func suggestedUser(_ i: Int, name: String, emoji: String, level: Int,
                                      reason: String, km: Double) -> [String: Any] {
        ["id": i == 0 ? authorId : "D37A4000-0000-4000-8000-00000000008\(i)",
         "displayName": name, "avatarEmoji": emoji, "profileLevel": level,
         "matchReason": reason, "totalKm": km,
         // The first suggestion is the PRO traveller of the trip fixture.
         "isPlus": i == 0, "avatarFrame": i == 0 ? "frame_gold" : NSNull()]
    }

    static func response(path: String) throws -> Data {
        if path.contains("/profile-card/"),
           let index = Int(URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent),
           let image = DebugProfileCardSeed.image(index) { return image }
        let payload: [String: Any]
        if path.hasSuffix(APIEndpoint.socialFeed) {
            payload = ["trips": [trip(refreshed: false)]]
        } else if path.hasSuffix(APIEndpoint.socialTrip) {
            payload = ["item": trip(refreshed: true), "track": []]
        } else if path.hasSuffix(APIEndpoint.socialTripPhotos) {
            payload = ["photos": []]
        } else if path.hasSuffix(APIEndpoint.socialReactions) {
            payload = ["reactions": []]
        } else if path.hasSuffix(APIEndpoint.socialComments) {
            payload = ["comments": []]
        } else if path.hasSuffix("/profile"), path.contains(authorId.lowercased()) || path.contains(authorId) {
            payload = profile()
        } else if path.contains("/vehicles/"), path.contains(authorId.lowercased()) || path.contains(authorId) {
            return try JSONSerialization.data(withJSONObject: ["status": "ok", "payload": garageVehicle()])
        } else if path.contains("/garage"), path.contains(authorId.lowercased()) || path.contains(authorId) {
            payload = ["vehicles": profileVariant == "new" ? [] : [garageVehicle()]]
        } else if path.hasSuffix("/badges"), path.contains(authorId.lowercased()) || path.contains(authorId) {
            // The whole collection (0.9.1): twice the five `recentBadges`, one
            // of them an earned secret, so the card's count and the screen's
            // grid both read past the preview.
            payload = ["badges": profileVariant == "new" ? [] : [
                "marathon_42", "night_rider", "early_bird", "long_shift", "first_trip",
                "road_regular", "century", "iron_butt", "explorer_5", "streak_3"
            ]]
        } else if path.hasSuffix("/trips"), path.contains(authorId.lowercased()) || path.contains(authorId) {
            payload = ["trips": publicTrips(), "nextCursor": NSNull()]
        } else if path.contains("/journeys"), path.contains(authorId.lowercased()) || path.contains(authorId) {
            payload = ["journeys": [], "nextCursor": NSNull()]
        } else if path.hasSuffix(APIEndpoint.companionsList) {
            payload = ["items": [], "isOwnerView": false]
        } else if path.hasSuffix(APIEndpoint.socialSuggested) {
            // «Найти людей» for review: three suggestions with each rationale.
            payload = ["users": [
                suggestedUser(0, name: "Test Traveller", emoji: "🚙", level: 21, reason: "sharedRegion", km: 12_840),
                suggestedUser(1, name: "Марина К.", emoji: "🏍️", level: 9, reason: "nearby", km: 3_120),
                suggestedUser(2, name: "Alexander Konstantinopolsky", emoji: "🚐", level: 34, reason: "popular", km: 48_900),
            ]]
        } else if path.hasSuffix(APIEndpoint.socialSearch) {
            payload = ["users": [
                ["id": authorId, "displayName": "Test Traveller", "avatarEmoji": "🚙", "profileLevel": 21,
                 "isPlus": true, "avatarFrame": "frame_gold"],
            ]]
        } else {
            // Catch every other API request too: this fixture never falls
            // through to a real server, including incidental startup writes.
            return try JSONSerialization.data(withJSONObject: [
                "status": "error", "code": "FIXTURE_UNSUPPORTED",
                "message": "Endpoint is outside the offline trip fixture"
            ])
        }
        return try JSONSerialization.data(withJSONObject: ["status": "ok", "payload": payload])
    }
}

private final class ForeignTripURLProtocol: URLProtocol {
    private var work: DispatchWorkItem?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let job = DispatchWorkItem { [weak self] in
            guard let self, let url = self.request.url else { return }
            do {
                let data = try DebugForeignTripFixture.response(path: url.path)
                let response = HTTPURLResponse(url: url, statusCode: 200,
                                               httpVersion: nil,
                                               headerFields: ["Content-Type": url.path.contains("/profile-card/") ? "image/jpeg" : "application/json"])!
                self.client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                self.client?.urlProtocol(self, didLoad: data)
                self.client?.urlProtocolDidFinishLoading(self)
            } catch {
                self.client?.urlProtocol(self, didFailWithError: error)
            }
        }
        work = job
        // A separate response after presentation must update the title; a
        // frozen SwiftUI graph can otherwise look like a successful render.
        // `-debug-slow-foreign-trips` holds the public trips (Stats, map) for
        // four seconds: offline they arrive within the push, and the loading
        // screen behind them could not be looked at at all.
        let path = request.url?.path ?? ""
        let delay = path.hasSuffix(APIEndpoint.socialTrip) ? 0.5
            : DebugForeignTripFixture.slowTrips && path.hasSuffix("/trips") ? 4 : 0.05
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + delay, execute: job)
    }

    override func stopLoading() { work?.cancel() }
}
#endif

#if DEBUG
/// Only counts are shared with physical-device layout tests. Networking and
/// the mock social profile above remain simulator-only.
enum DebugAtlasLoadProfile {
    /// Preview points and kilometres of each trip of the heaviest real public
    /// map, read as counts only on 13 Oct 2026.
    static let realShape: [(points: Int, km: Double)] = [
        (7405, 1592), (6896, 1618), (5026, 1132), (4406, 1144), (3989, 873), (3934, 629),
        (3322, 689), (3267, 770), (3223, 637), (3111, 781), (3080, 549), (3059, 571),
        (2836, 863), (2828, 853), (2792, 639), (2733, 825), (2713, 572), (2618, 631),
        (2570, 424), (2558, 638), (2537, 555), (2507, 552), (2006, 552), (1900, 253),
        (1733, 592), (1687, 336), (1585, 386), (1578, 445), (1485, 659), (1480, 340),
        (1426, 653), (1352, 359), (1311, 609), (1236, 401), (1227, 277), (1150, 278),
        (1075, 599), (995, 274), (827, 123), (772, 405), (732, 277), (471, 142), (359, 94),
    ]
}
#endif
