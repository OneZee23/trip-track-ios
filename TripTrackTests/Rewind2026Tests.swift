import CoreLocation
import SwiftUI
import XCTest
@testable import TripTrack

final class Rewind2026Tests: XCTestCase {

    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    private func makeDate(year: Int, month: Int, day: Int, hour: Int = 12) -> Date {
        utcCalendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    // MARK: - WinterSeason Boundaries

    func testWinterSeasonWindowBoundaries() {
        let cal = utcCalendar
        XCTAssertFalse(
            WinterSeason.isActive(date: makeDate(year: 2026, month: 12, day: 14), calendar: cal, arguments: []))
        XCTAssertTrue(
            WinterSeason.isActive(date: makeDate(year: 2026, month: 12, day: 15), calendar: cal, arguments: []))
        XCTAssertTrue(
            WinterSeason.isActive(date: makeDate(year: 2026, month: 12, day: 31), calendar: cal, arguments: []))
        XCTAssertTrue(WinterSeason.isActive(date: makeDate(year: 2027, month: 1, day: 1), calendar: cal, arguments: []))
        XCTAssertTrue(
            WinterSeason.isActive(date: makeDate(year: 2027, month: 1, day: 15), calendar: cal, arguments: []))
        XCTAssertFalse(
            WinterSeason.isActive(date: makeDate(year: 2027, month: 1, day: 16), calendar: cal, arguments: []))

        // UI test launches disable snow unless explicitly requested so pixel baselines never drift.
        XCTAssertFalse(
            WinterSeason.isActive(
                date: makeDate(year: 2026, month: 12, day: 25),
                calendar: cal,
                arguments: ["-ui-testing"]
            ))
    }

    func testRewind2026BannerAndFinalizedState() {
        let cal = utcCalendar
        let dec18 = makeDate(year: 2026, month: 12, day: 18)
        let dec31 = makeDate(year: 2026, month: 12, day: 31)
        let jan1 = makeDate(year: 2027, month: 1, day: 1)
        let feb1 = makeDate(year: 2027, month: 2, day: 1)

        XCTAssertTrue(WinterSeason.showsRewind2026Banner(date: dec18, calendar: cal, arguments: []))
        XCTAssertFalse(WinterSeason.isRewind2026Finalized(date: dec31, calendar: cal))
        XCTAssertTrue(WinterSeason.isRewind2026Finalized(date: jan1, calendar: cal))
        XCTAssertTrue(WinterSeason.showsRewind2026Banner(date: jan1, calendar: cal, arguments: []))
        XCTAssertFalse(WinterSeason.showsRewind2026Banner(date: feb1, calendar: cal, arguments: []))
        XCTAssertTrue(WinterSeason.isRewind2026Available(date: feb1, calendar: cal, arguments: []))
    }

    // MARK: - Rewind2026Summary Aggregation

    func testZeroTripsProducesWarmZeroTierSummary() {
        let summary = Rewind2026Summary.build(
            trips: [],
            vehicles: [],
            displayName: "Nikita",
            homeZone: nil,
            now: makeDate(year: 2026, month: 12, day: 20),
            calendar: utcCalendar
        )
        XCTAssertEqual(summary.tier, .zeroTrips)
        XCTAssertFalse(summary.eligibleForVeteran2026)
        XCTAssertFalse(summary.isFinalized)
        XCTAssertEqual(summary.displayName, "Nikita")
        XCTAssertEqual(summary.tripCount, 0)
        XCTAssertEqual(summary.totalMetres, 0)
    }

    func testStarterTierForOneOrTwoTripsUnlocksVeteran() {
        let t1 = makeTrip(date: makeDate(year: 2026, month: 6, day: 10), metres: 42_000, region: "Краснодарский край")
        let summary = Rewind2026Summary.build(
            trips: [t1],
            vehicles: [],
            displayName: nil,
            homeZone: nil,
            now: makeDate(year: 2027, month: 1, day: 2),
            calendar: utcCalendar
        )
        XCTAssertEqual(summary.tier, .starter)
        XCTAssertTrue(summary.eligibleForVeteran2026)
        XCTAssertTrue(summary.isFinalized)
        XCTAssertEqual(summary.tripCount, 1)
        XCTAssertEqual(summary.bestMonthIndex, 5)  // June (0-indexed)
    }

    func testFullSummaryFiltersYearDraftsAndTransfersAndComputesStreakAndVehicle() {
        let carA = Vehicle(name: "VW Polo", type: .car)
        let carB = Vehicle(name: "Audi A4", type: .car)

        let trips: [Trip] = [
            // 2025 trip — must be ignored
            makeTrip(date: makeDate(year: 2025, month: 12, day: 31), metres: 900_000, vehicleId: carB.id),
            // 2026 unconfirmed draft — must be ignored
            makeTrip(
                date: makeDate(year: 2026, month: 5, day: 1), metres: 500_000, vehicleId: carB.id, confirmation: .draft),
            // 2026 passenger trip — counts in total distance, NOT in top vehicle
            makeTrip(
                date: makeDate(year: 2026, month: 7, day: 10), metres: 200_000, region: "Московская область",
                vehicleId: carB.id, isTransfer: true),
            // 3 consecutive days in August on carA
            makeTrip(
                date: makeDate(year: 2026, month: 8, day: 1, hour: 23), metres: 120_000, region: "Краснодарский край",
                vehicleId: carA.id, coord: (45.03, 38.97)),
            makeTrip(
                date: makeDate(year: 2026, month: 8, day: 2, hour: 14), metres: 350_000, region: "Республика Адыгея",
                vehicleId: carA.id, coord: (44.60, 40.10)),
            makeTrip(
                date: makeDate(year: 2026, month: 8, day: 3, hour: 10), metres: 80_000, region: "Краснодарский край",
                vehicleId: carA.id, coord: (52.52, 13.40)),
        ]

        let countryResolver: (CLLocationCoordinate2D) -> String? = { coord in
            coord.latitude > 50 ? "DE" : "RU"
        }

        let summary = Rewind2026Summary.build(
            trips: trips,
            vehicles: [carA, carB],
            displayName: "  Nikita  ",
            homeZone: nil,
            now: makeDate(year: 2026, month: 12, day: 24),
            calendar: utcCalendar,
            countryCode: countryResolver
        )

        XCTAssertEqual(summary.tier, .full)
        XCTAssertEqual(summary.tripCount, 4)
        XCTAssertEqual(summary.totalMetres, 750_000, accuracy: 0.1)
        XCTAssertEqual(summary.bestMonthIndex, 7)  // August (550,000 m)
        XCTAssertEqual(summary.longestStreakDays, 3)
        XCTAssertEqual(summary.uniqueRegions, 3)
        XCTAssertEqual(summary.topRegions.first, "Краснодарский край")
        XCTAssertEqual(summary.uniqueCountries, 2)
        XCTAssertEqual(summary.topVehicle?.id, carA.id)
        XCTAssertEqual(summary.topVehicle?.tripCount, 3)
        XCTAssertEqual(summary.longestTrip?.metres, 350_000)
        XCTAssertEqual(summary.displayName, "Nikita")
    }

    func testCommunityStatsEarthLapsArePositiveAndConsistent() {
        XCTAssertGreaterThan(Rewind2026CommunityStats.earthLaps, 2.5)
        XCTAssertLessThan(Rewind2026CommunityStats.earthLaps, 3.0)
    }

    func testHiddenPartsBreaksAndHomeAreGapsInBothAtlasAndVideo() throws {
        var trip = lineTrip()
        let points = trip.trackPoints
        trip.recordingBreaks = [points[4].timestamp]
        trip.hiddenParts = TripHiddenParts(sections: [
            HiddenSection(id: UUID(), from: points[7].timestamp, to: points[8].timestamp)
        ])
        let zone = Zone(centre: points[0].coordinate, radius: 50)
        let safe = Rewind2026Route(trip, zone: zone, edge: 0)
        XCTAssertEqual(safe.runs.count, 3)
        XCTAssertEqual(safe.timeline.runs.count, 3)
        XCTAssertEqual(safe.runs.first?.first?.longitude, points[1].longitude)
        XCTAssertEqual(safe.runs.last?.first?.longitude, points[9].longitude)
        let drawing = Rewind2026AtlasCanvas.Drawing(
            routes: [safe], size: CGSize(width: 360, height: 380), language: .ru)
        var starts = 0
        drawing.roads.forEach { if case .move = $0 { starts += 1 } }
        XCTAssertEqual(starts, 3, "Drawing must not join the edges of gaps")
    }

    func testSummaryOnlyPreviewRequiresDetailsToMaskAndRespectsBreaks() {
        var trip = lineTrip()
        trip.previewPolyline = Trip.encodePolyline(trip.trackPoints.map(\.coordinate))
        trip.previewBreaks = [4, 9]
        let zone = Zone(centre: trip.trackPoints[0].coordinate, radius: 100)
        trip.trackPoints = []
        XCTAssertEqual(Rewind2026Route(trip, zone: nil, edge: 0).runs.count, 3)
        XCTAssertTrue(Rewind2026Route(trip, zone: zone, edge: 0).runs.isEmpty)
        XCTAssertTrue(Rewind2026Route(trip, zone: nil, edge: 200).runs.isEmpty)
        trip.hiddenParts = TripHiddenParts(startMetres: 300, numbersVisibleOnly: true)
        let masked = Rewind2026Route(trip, zone: nil, edge: 0)
        XCTAssertTrue(masked.runs.isEmpty)
        XCTAssertEqual(masked.metres, 0)
        XCTAssertEqual(masked.seconds, 0)
    }

    func testPosterDefaultsToPublicLinesAndUsesVisibleNumbers() throws {
        var trip = lineTrip()
        trip.isPrivate = true
        trip.hiddenParts = TripHiddenParts(startMetres: 100, endMetres: 100, numbersVisibleOnly: true)
        let summary = Rewind2026Summary.build(
            trips: [trip], vehicles: [], displayName: nil,
            homeZone: nil, defaultEdgeMetres: 0, calendar: utcCalendar)
        XCTAssertTrue(summary.posterRoutes().isEmpty)
        let safe = try XCTUnwrap(summary.posterRoutes(includePrivate: true).first)
        XCTAssertNotEqual(safe.runs.first?.first?.longitude, trip.trackPoints.first?.longitude)
        XCTAssertNotEqual(safe.runs.last?.last?.longitude, trip.trackPoints.last?.longitude)
        XCTAssertGreaterThan(summary.posterMetres, 0)
        XCTAssertLessThan(summary.posterMetres, summary.totalMetres)
        XCTAssertEqual(summary.posterSeconds, 90)
        XCTAssertEqual(summary.totalDurationSeconds, 110)
    }

    func testDeckOnlyOffersAvailableStories() {
        let empty = Rewind2026Summary.build(trips: [], vehicles: [], displayName: nil)
        XCTAssertEqual(Rewind2026Stories.Slide.deck(for: empty), [.cover, .community, .plans, .thanks])
        var trip = lineTrip()
        let starter = Rewind2026Summary.build(
            trips: [trip], vehicles: [], displayName: nil, homeZone: nil, defaultEdgeMetres: 0)
        XCTAssertEqual(
            Rewind2026Stories.Slide.deck(for: starter), [.cover, .numbers, .atlas, .gift, .community, .plans, .thanks])
        trip.trackPoints = []
        let noGPS = Rewind2026Summary.build(trips: [trip], vehicles: [], displayName: nil)
        XCTAssertFalse(Rewind2026Stories.Slide.deck(for: noGPS).contains(.atlas))
    }

    @MainActor
    func testPosterCanvasRendersExpectedPixelDimensions() async throws {
        await RegionAtlas.shared.loadIfNeeded()
        let summary = demoYear()
        for edition in RewindPosterEdition.allCases {
            for format in RewindPosterFormat.allCases {
                let canvas = Rewind2026PosterCanvas(
                    summary: summary, format: format, unit: .km,
                    language: .ru, edition: edition)
                let renderer = ImageRenderer(content: canvas)
                renderer.scale = 3
                let image = try XCTUnwrap(renderer.uiImage)
                XCTAssertEqual(image.cgImage?.width, 1080)
                XCTAssertEqual(image.cgImage?.height, Int(format.renderSize.height * 3))
                try saveRewindImage(image, as: "poster_\(edition.rawValue)_\(format.rawValue)")
            }
        }
    }

    @MainActor
    func testStoriesRenderOnPhoneAndCompactScreens() async throws {
        await RegionAtlas.shared.loadIfNeeded()
        let summary = demoYear()
        let lang = LanguageManager()
        let previous = lang.language
        defer { lang.language = previous }
        for (language, width, height) in [(LanguageManager.Language.ru, 393.0, 754.0), (.de, 320.0, 540.0)] {
            lang.language = language
            let slides = Rewind2026Stories.Slide.deck(for: summary)
            XCTAssertEqual(slides.count, 9)
            for slide in slides {
                let content = Rewind2026Stories(summary: summary, start: slide)
                    .environmentObject(lang)
                    .environment(\.locale, language.locale)
                    .environment(\.distanceUnit, .km)
                    .environment(\.rewindStaticFrame, true)
                    .frame(width: width, height: height)
                let renderer = ImageRenderer(content: content)
                renderer.scale = 2
                let image = try XCTUnwrap(renderer.uiImage)
                XCTAssertEqual(image.size, CGSize(width: width, height: height))
                try assertHasContent(image, name: "\(language.rawValue)_\(slide.rawValue)")
                try saveRewindImage(image, as: "\(language.rawValue)_\(slide.rawValue)")
            }
        }
    }

    /// ImageRenderer can return a perfectly sized blank page for an unsupported view.
    /// Sample the middle, excluding the progress bar and the shared navigation.
    private func assertHasContent(_ image: UIImage, name: String) throws {
        let cg = try XCTUnwrap(image.cgImage)
        let rect = CGRect(x: 0, y: cg.height / 4, width: cg.width, height: cg.height / 2)
        let centre = try XCTUnwrap(cg.cropping(to: rect))
        let context = try XCTUnwrap(
            CGContext(
                data: nil, width: 64, height: 64, bitsPerComponent: 8,
                bytesPerRow: 64, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue))
        context.draw(centre, in: CGRect(x: 0, y: 0, width: 64, height: 64))
        let data = try XCTUnwrap(context.data?.assumingMemoryBound(to: UInt8.self))
        let pixels = UnsafeBufferPointer(start: data, count: 64 * 64)
        XCTAssertGreaterThan(Int(pixels.max() ?? 0) - Int(pixels.min() ?? 0), 30, name)
    }

    private func lineTrip() -> Trip {
        let date = makeDate(year: 2026, month: 3, day: 1)
        var trip = makeTrip(date: date, metres: 1800)
        trip.endDate = date.addingTimeInterval(110)
        trip.trackPoints = (0..<12).map { i in
            TrackPoint(
                latitude: 45, longitude: 39 + Double(i) * 0.002, speed: 16,
                timestamp: date.addingTimeInterval(Double(i * 10)))
        }
        return trip
    }

    /// Fictional journeys from public town centres. Never pull a device library into snapshots.
    private func demoYear() -> Rewind2026Summary {
        typealias Town = (Double, Double)
        let city = (45.035, 38.975)
        let coast: [Town] = [
            city, (45.01, 39.09), (44.96, 39.12), (44.89, 39.10), (44.83, 39.16),
            (44.70, 39.14), (44.63, 39.12), (44.60, 39.06), (44.54, 39.05), (44.52, 38.98),
            (44.48, 39.01), (44.45, 38.92), (44.37, 38.90), (44.32, 38.71),
        ]
        let gel = (44.56, 38.08)
        let roads: [[Town]] = [
            coast + [
                (44.36, 38.64), (44.35, 38.54), (44.39, 38.52), (44.41, 38.43), (44.46, 38.40),
                (44.48, 38.34), (44.52, 38.35), (44.54, 38.24), (44.51, 38.16), gel,
            ],
            [
                city, (45.04, 38.87), (44.99, 38.84), (44.95, 38.73), (44.92, 38.64), (44.88, 38.56),
                (44.87, 38.44), (44.88, 38.31), (44.90, 38.18), (44.93, 38.03), (44.88, 37.95),
                (44.88, 37.84), (44.80, 37.74), (44.72, 37.78), (44.69, 37.86), (44.64, 37.91), gel,
            ],
            [
                city, (45.01, 39.09), (44.96, 39.12), (44.98, 39.23), (44.94, 39.39), (44.90, 39.52),
                (44.88, 39.64), (44.85, 39.66), (44.83, 39.82), (44.75, 39.89), (44.71, 40.01),
                (44.60, 40.1), (44.48, 40.13), (44.40, 40.19), (44.29, 40.19), (44.22, 40.17),
            ],
            [
                city, (45.09, 38.94), (45.10, 38.86), (45.14, 38.82), (45.14, 38.68), (45.19, 38.58),
                (45.21, 38.47), (45.26, 38.37), (45.25, 38.21), (45.22, 38.10), (45.15, 38.07), (44.93, 38.03),
            ],
            coast + [
                (44.29, 38.82), (44.24, 38.89), (44.21, 38.92), (44.18, 39.01), (44.10, 39.06),
                (44.10, 39.11), (44.04, 39.15), (43.99, 39.24), (43.93, 39.31), (43.90, 39.35),
                (43.84, 39.40), (43.81, 39.47), (43.73, 39.53), (43.68, 39.65), (43.59, 39.72),
            ],
            [
                city, (45.07, 39.06), (45.15, 39.14), (45.27, 39.18), (45.30, 39.28), (45.39, 39.39),
                (45.46, 39.44), (45.46, 39.52), (45.50, 39.63), (45.49, 39.75),
            ],
        ]
        let car = Vehicle(name: "Volkswagen Polo", type: .car)
        var trips: [Trip] = []
        for (month, count) in [2, 4, 6, 3, 6, 7, 8, 14, 9, 6, 4, 2].enumerated() {
            for day in 0..<count {
                let index = (day + month) % roads.count
                let date = makeDate(year: 2026, month: month + 1, day: day + 3, hour: day == 2 ? 22 : 10)
                let metres = [187_000.0, 189_000, 158_000, 124_000, 291_000, 91_000][index]
                let region = index == 2 ? "Республика Адыгея" : "Краснодарский край"
                var trip = makeTrip(
                    date: date, metres: metres, region: region, vehicleId: car.id,
                    title: index == 4 ? "К морю в Сочи" : nil)
                let duration = metres / 16
                trip.endDate = date.addingTimeInterval(duration)
                let road = roads[index]
                trip.trackPoints = road.enumerated().map { i, point in
                    let time = date.addingTimeInterval(duration * Double(i) / Double(road.count - 1))
                    return TrackPoint(latitude: point.0, longitude: point.1, timestamp: time)
                }
                trips.append(trip)
            }
        }
        return Rewind2026Summary.build(
            trips: trips, vehicles: [car], displayName: "Саша",
            homeZone: nil, defaultEdgeMetres: 0, calendar: utcCalendar)
    }

    // MARK: - Helpers

    private func makeTrip(
        date: Date,
        metres: Double,
        region: String? = nil,
        vehicleId: UUID? = nil,
        isTransfer: Bool = false,
        confirmation: TripConfirmation = .confirmed,
        coord: (Double, Double)? = nil,
        title: String? = nil
    ) -> Trip {
        let points: [TrackPoint] =
            coord.map { c in
                [
                    TrackPoint(latitude: c.0, longitude: c.1, timestamp: date),
                    TrackPoint(latitude: c.0 + 0.02, longitude: c.1 + 0.02, timestamp: date.addingTimeInterval(3_600)),
                ]
            } ?? []

        return Trip(
            startDate: date,
            endDate: date.addingTimeInterval(3_600),
            distance: metres,
            maxSpeed: 25,
            averageSpeed: 15,
            trackPoints: points,
            title: title,
            titleIsCustom: title != nil,
            fuelUsed: 0,
            elevation: 0,
            region: region,
            isPrivate: false,
            isTransfer: isTransfer,
            vehicleId: vehicleId,
            earnedBadgeIds: [],
            xpEarned: 0,
            confirmation: confirmation
        )
    }
}

extension XCTestCase {
    /// A phone cannot write to the Mac’s preview directory. Keep its captures in the local test result.
    @MainActor
    func saveRewindImage(_ image: UIImage, as name: String) throws {
        let environment = ProcessInfo.processInfo.environment
        let attach = environment["REWIND_ATTACH_CAPTURES"] == "1"
        let dir = environment["REWIND_PREVIEW_DIR"]
        guard attach || dir != nil else { return }
        let data = try XCTUnwrap(image.pngData())
        if attach {
            let capture = XCTAttachment(data: data, uniformTypeIdentifier: "public.png")
            capture.name = name
            capture.lifetime = .keepAlways
            add(capture)
        }
        if let dir {
            let url = URL(fileURLWithPath: dir).appendingPathComponent(name + ".png")
            try data.write(to: url)
        }
    }
}
