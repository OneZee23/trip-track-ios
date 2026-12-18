import CoreLocation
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
        XCTAssertFalse(WinterSeason.isActive(date: makeDate(year: 2026, month: 12, day: 14), calendar: cal, arguments: []))
        XCTAssertTrue(WinterSeason.isActive(date: makeDate(year: 2026, month: 12, day: 15), calendar: cal, arguments: []))
        XCTAssertTrue(WinterSeason.isActive(date: makeDate(year: 2026, month: 12, day: 31), calendar: cal, arguments: []))
        XCTAssertTrue(WinterSeason.isActive(date: makeDate(year: 2027, month: 1, day: 1), calendar: cal, arguments: []))
        XCTAssertTrue(WinterSeason.isActive(date: makeDate(year: 2027, month: 1, day: 15), calendar: cal, arguments: []))
        XCTAssertFalse(WinterSeason.isActive(date: makeDate(year: 2027, month: 1, day: 16), calendar: cal, arguments: []))

        // UI test launches disable snow unless explicitly requested so pixel baselines never drift.
        XCTAssertFalse(WinterSeason.isActive(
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
        XCTAssertEqual(summary.bestMonthIndex, 5) // June (0-indexed)
    }

    func testFullSummaryFiltersYearDraftsAndTransfersAndComputesStreakAndVehicle() {
        let carA = Vehicle(name: "VW Polo", type: .car)
        let carB = Vehicle(name: "Audi A4", type: .car)

        let trips: [Trip] = [
            // 2025 trip — must be ignored
            makeTrip(date: makeDate(year: 2025, month: 12, day: 31), metres: 900_000, vehicleId: carB.id),
            // 2026 unconfirmed draft — must be ignored
            makeTrip(date: makeDate(year: 2026, month: 5, day: 1), metres: 500_000, vehicleId: carB.id, confirmation: .draft),
            // 2026 passenger trip — counts in total distance, NOT in top vehicle
            makeTrip(date: makeDate(year: 2026, month: 7, day: 10), metres: 200_000, region: "Московская область", vehicleId: carB.id, isTransfer: true),
            // 3 consecutive days in August on carA
            makeTrip(date: makeDate(year: 2026, month: 8, day: 1, hour: 23), metres: 120_000, region: "Краснодарский край", vehicleId: carA.id, coord: (45.03, 38.97)),
            makeTrip(date: makeDate(year: 2026, month: 8, day: 2, hour: 14), metres: 350_000, region: "Республика Адыгея", vehicleId: carA.id, coord: (44.60, 40.10)),
            makeTrip(date: makeDate(year: 2026, month: 8, day: 3, hour: 10), metres: 80_000, region: "Краснодарский край", vehicleId: carA.id, coord: (52.52, 13.40)),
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
        XCTAssertEqual(summary.bestMonthIndex, 7) // August (550,000 m)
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

    // MARK: - Helpers

    private func makeTrip(
        date: Date,
        metres: Double,
        region: String? = nil,
        vehicleId: UUID? = nil,
        isTransfer: Bool = false,
        confirmation: TripConfirmation = .confirmed,
        coord: (Double, Double)? = nil
    ) -> Trip {
        let points: [TrackPoint] = coord.map { c in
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
