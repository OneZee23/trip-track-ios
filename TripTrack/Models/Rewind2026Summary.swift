import CoreLocation
import Foundation

/// Offline-first 2026 year-in-review summary computed strictly from the user's
/// local trip library. Never requires network, cloud sync, or PRO.
struct Rewind2026Summary: Equatable {
    enum Tier: Equatable {
        /// No completed trips in 2026 yet — warm community & 2027 roadmap deck.
        case zeroTrips
        /// 1–2 trips in 2026 — compact celebratory deck + Veteran 2026 badge.
        case starter
        /// 3+ trips in 2026 — full Spotify-Wrapped-style 8-slide story deck.
        case full
    }

    enum Persona: Equatable {
        case nightOwl
        case earlyBird
        case explorer
        case steadyDriver
        case firstSteps
    }

    struct TopVehicle: Equatable {
        let id: UUID
        let name: String
        let avatarImageName: String?
        let avatarEmoji: String
        let totalMetres: Double
        let tripCount: Int
    }

    struct HighlightTrip: Equatable {
        let id: UUID
        let title: String?
        let startDate: Date
        let metres: Double
        let durationSeconds: TimeInterval
        let region: String?
        /// Only populated if the photo passes `HiddenPartsResolver.photoIsHidden == false`
        /// (both Home Privacy Zone and trip hidden segments).
        let safePhotoFilename: String?
    }

    let year: Int
    let isFinalized: Bool
    let tier: Tier
    let displayName: String?

    let tripCount: Int
    let totalMetres: Double
    let totalDurationSeconds: TimeInterval

    /// 12 buckets (index 0 = Jan ... 11 = Dec) of distance in metres.
    let monthlyMetres: [Double]
    let monthlyTripCounts: [Int]
    let bestMonthIndex: Int?

    let longestStreakDays: Int
    let uniqueRegions: Int
    let topRegions: [String]
    let uniqueCountries: Int

    let topVehicle: TopVehicle?
    let longestTrip: HighlightTrip?
    let firstTripDate: Date?

    let nightTripsCount: Int
    let dawnTripsCount: Int
    let persona: Persona

    let hasTimelapseRoutes: Bool

    var eligibleForVeteran2026: Bool { tripCount >= 1 }

    var totalHoursRounded: Int {
        Int((totalDurationSeconds / 3600.0).rounded())
    }

    static func build(
        trips: [Trip],
        vehicles: [Vehicle],
        displayName: String?,
        homeZone: Zone? = HomeSettings.load().activeZone,
        defaultEdgeMetres: Int = PrivacySettings.load().edgeMetres ?? 0,
        now: Date = Date(),
        calendar: Calendar = .current,
        countryCode: (CLLocationCoordinate2D) -> String? = { RegionAtlas.shared.region(containing: $0)?.countryCode }
    ) -> Rewind2026Summary {
        let year = 2026
        let finalized = WinterSeason.isRewind2026Finalized(date: now, calendar: calendar)
        let cleanedName: String? = {
            guard let raw = displayName?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !raw.isEmpty,
                  !RandomDisplayName.isPlaceholder(raw) else { return nil }
            return raw
        }()

        let eligible = trips
            .filter { trip in
                trip.endDate != nil
                    && trip.confirmation == .confirmed
                    && calendar.component(.year, from: trip.startDate) == year
            }
            .sorted { $0.startDate < $1.startDate }

        let tier: Tier = {
            switch eligible.count {
            case 0: return .zeroTrips
            case 1...2: return .starter
            default: return .full
            }
        }()

        var totalMetres: Double = 0
        var totalDuration: TimeInterval = 0
        var monthlyMetres = Array(repeating: 0.0, count: 12)
        var monthlyCounts = Array(repeating: 0, count: 12)
        var regionCounts: [String: Int] = [:]
        var countries = Set<String>()
        var vehicleMetres: [UUID: Double] = [:]
        var vehicleTrips: [UUID: Int] = [:]
        var activeDays = Set<Date>()
        var nightTrips = 0
        var dawnTrips = 0
        var hasRoute = false

        for trip in eligible {
            let metres = max(0, trip.distance)
            totalMetres += metres
            let dur = max(0, (trip.endDate ?? trip.startDate).timeIntervalSince(trip.startDate))
            totalDuration += dur

            let monthIdx = max(0, min(11, calendar.component(.month, from: trip.startDate) - 1))
            monthlyMetres[monthIdx] += metres
            monthlyCounts[monthIdx] += 1

            activeDays.insert(calendar.startOfDay(for: trip.startDate))

            if let region = trip.region?.trimmingCharacters(in: .whitespacesAndNewlines), !region.isEmpty {
                regionCounts[region, default: 0] += 1
            }

            // Sample route coordinates for country count & timelapse readiness
            let coords: [CLLocationCoordinate2D]
            if !trip.trackPoints.isEmpty {
                coords = trip.trackPoints.map(\.coordinate)
                hasRoute = true
            } else {
                coords = trip.previewCoordinates
                if coords.count >= 2 { hasRoute = true }
            }
            if !coords.isEmpty {
                let sampleIndices = Set([0, coords.count / 2, coords.count - 1])
                for idx in sampleIndices {
                    if let code = countryCode(coords[idx]) {
                        countries.insert(code)
                    }
                }
            }

            if !trip.isTransfer, let vid = trip.vehicleId {
                vehicleMetres[vid, default: 0] += metres
                vehicleTrips[vid, default: 0] += 1
            }

            // Night / dawn check using SunCalculator when a coordinate exists, else wall-clock hour
            let startHour = calendar.component(.hour, from: trip.startDate)
            if let firstCoord = coords.first {
                if SunCalculator.isNight(at: firstCoord, date: trip.startDate) {
                    nightTrips += 1
                }
            } else if startHour >= 22 || startHour < 5 {
                nightTrips += 1
            }
            if startHour >= 5 && startHour < 8 {
                dawnTrips += 1
            }
        }

        let bestMonthIndex: Int? = {
            guard !eligible.isEmpty else { return nil }
            return monthlyMetres.enumerated().max { lhs, rhs in
                if lhs.element != rhs.element { return lhs.element < rhs.element }
                return monthlyCounts[lhs.offset] < monthlyCounts[rhs.offset]
            }?.offset
        }()

        let longestStreak = computeLongestStreak(days: activeDays, calendar: calendar)

        let topRegions = regionCounts
            .sorted { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value > rhs.value }
                return lhs.key < rhs.key
            }
            .prefix(3)
            .map(\.key)

        let topVehicle: TopVehicle? = {
            guard let best = vehicleMetres.max(by: { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value < rhs.value }
                return (vehicleTrips[lhs.key] ?? 0) < (vehicleTrips[rhs.key] ?? 0)
            }),
            let vehicle = vehicles.first(where: { $0.id == best.key }) else {
                return nil
            }
            return TopVehicle(
                id: vehicle.id,
                name: vehicle.name,
                avatarImageName: vehicle.avatarImageName,
                avatarEmoji: vehicle.avatarEmoji,
                totalMetres: best.value,
                tripCount: vehicleTrips[vehicle.id] ?? 0
            )
        }()

        let longestTrip: HighlightTrip? = {
            guard let best = eligible.max(by: { $0.distance < $1.distance }) else { return nil }
            let safePhoto = firstSafePhoto(
                for: best,
                homeZone: homeZone,
                defaultEdgeMetres: defaultEdgeMetres
            )
            return HighlightTrip(
                id: best.id,
                title: best.hasDisplayableName ? best.title : nil,
                startDate: best.startDate,
                metres: max(0, best.distance),
                durationSeconds: max(0, (best.endDate ?? best.startDate).timeIntervalSince(best.startDate)),
                region: best.region,
                safePhotoFilename: safePhoto
            )
        }()

        let persona: Persona = {
            guard eligible.count >= 3 else { return .firstSteps }
            let total = Double(eligible.count)
            if Double(nightTrips) / total >= 0.30 { return .nightOwl }
            if Double(dawnTrips) / total >= 0.25 { return .earlyBird }
            if regionCounts.count >= 4 || countries.count >= 2 { return .explorer }
            return .steadyDriver
        }()

        return Rewind2026Summary(
            year: year,
            isFinalized: finalized,
            tier: tier,
            displayName: cleanedName,
            tripCount: eligible.count,
            totalMetres: totalMetres,
            totalDurationSeconds: totalDuration,
            monthlyMetres: monthlyMetres,
            monthlyTripCounts: monthlyCounts,
            bestMonthIndex: bestMonthIndex,
            longestStreakDays: longestStreak,
            uniqueRegions: regionCounts.count,
            topRegions: topRegions,
            uniqueCountries: countries.count,
            topVehicle: topVehicle,
            longestTrip: longestTrip,
            firstTripDate: eligible.first?.startDate,
            nightTripsCount: nightTrips,
            dawnTripsCount: dawnTrips,
            persona: persona,
            hasTimelapseRoutes: hasRoute
        )
    }

    private static func computeLongestStreak(days: Set<Date>, calendar: Calendar) -> Int {
        guard !days.isEmpty else { return 0 }
        let sorted = days.sorted()
        var best = 1
        var current = 1
        for i in 1..<sorted.count {
            if let expected = calendar.date(byAdding: .day, value: 1, to: sorted[i - 1]),
               calendar.isDate(sorted[i], inSameDayAs: expected) {
                current += 1
                best = max(best, current)
            } else {
                current = 1
            }
        }
        return best
    }

    /// Picks the first photo on `trip` that does NOT violate Home Privacy Zone
    /// or hidden track segments.
    private static func firstSafePhoto(
        for trip: Trip,
        homeZone: Zone?,
        defaultEdgeMetres: Int
    ) -> String? {
        guard !trip.photos.isEmpty else { return nil }
        let resolution = HiddenPartsResolver.resolve(
            points: trip.trackPoints,
            recordingBreaks: trip.recordingBreaks,
            startMetres: trip.hiddenParts?.startMetres ?? defaultEdgeMetres,
            endMetres: trip.hiddenParts?.endMetres ?? defaultEdgeMetres,
            sections: trip.hiddenParts?.sections ?? [],
            zone: homeZone
        )
        let hasTrack = !trip.trackPoints.isEmpty
        for photo in trip.photos {
            let coord = photo.exifCoordinate
            if hasTrack {
                if HiddenPartsResolver.photoIsHidden(
                    capturedAt: photo.capturedAt,
                    coordinate: coord,
                    resolution: resolution,
                    points: trip.trackPoints,
                    zone: homeZone
                ) { continue }
            } else if let coord, let homeZone,
                      PrivacyZone.hides(coord, centre: homeZone.centre, radius: homeZone.radius) {
                continue
            }
            if PhotoStorageService.localFileExists(filename: photo.filename) {
                return photo.filename
            }
        }
        return nil
    }
}
