import CoreLocation
import MapKit
import Metal
import XCTest
@testable import TripTrack

@MainActor
final class AtlasTimelapseModelTests: XCTestCase {
    func testProgressUpdatesCurrentTripDateAndOpenedDistance() async throws {
        let device = try metalDevice()
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let first = trip(id: uuid(1), date: start, offset: 0, lengthMetres: 1_000)
        let second = trip(id: uuid(2), date: start.addingTimeInterval(3_600), offset: 1,
                          lengthMetres: 4_000)
        let model = AtlasTimelapseModel(timelineTrips: [second, first])

        await model.prepare(timelineTrips: [second, first], device: device)
        model.advance(by: 6)
        model.pause()

        XCTAssertEqual(model.cutoff, 0.5, accuracy: 0.0001)
        XCTAssertEqual(model.currentDate, second.startDate)
        let firstKm = GeometryUtils.haversineDistance(first.runs[0][0], first.runs[0][1]) / 1_000
        let secondKm = GeometryUtils.haversineDistance(second.runs[0][0], second.runs[0][1]) / 1_000
        let secondSpan = try XCTUnwrap(model.mesh?.spans.first { $0.id == second.id })
        let secondProgress = Double(0.5 - secondSpan.t0) / Double(secondSpan.t1 - secondSpan.t0)
        XCTAssertEqual(model.openedKm, firstKm + secondKm * secondProgress, accuracy: 0.05)
    }

    /// Поездка без публичного маршрута (скрыта целиком) не подменяется всем атласом:
    /// человек просил одну поездку, и в ролик уехал бы весь атлас (ревью 0.9.6).
    func testAFocusedTripWithoutAPublicRouteRevealsNothing() async throws {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let other = trip(id: uuid(1), date: start, offset: 0, lengthMetres: 1_000)
        let model = AtlasTimelapseModel(timelineTrips: [other], focusedTripID: uuid(9))

        await model.prepare(timelineTrips: [other], device: try metalDevice())
        model.pause()

        XCTAssertTrue(model.revealsNothing)
        XCTAssertEqual(model.mesh?.segmentCount ?? 0, 0)
    }

    func testReplayResetsCutoffDateAndDistance() async throws {
        let trips = [
            trip(id: uuid(1), date: Date(timeIntervalSince1970: 1_800_000_000),
                 offset: 0, lengthMetres: 5_000)
        ]
        let model = AtlasTimelapseModel(timelineTrips: trips)
        await model.prepare(timelineTrips: trips, device: try metalDevice())
        model.advance(by: 9)
        model.pause()
        XCTAssertGreaterThan(model.openedKm, 2)

        model.replay()

        XCTAssertEqual(model.cutoff, 0)
        XCTAssertEqual(model.openedKm, 0)
        XCTAssertEqual(model.currentDate, model.mesh?.spans.first?.date)
        XCTAssertFalse(model.isPlaying)
    }

    func testPlayAndPauseUpdatePlaybackState() async throws {
        let timelineTrips = [trip(id: uuid(1), date: Date(), offset: 0, lengthMetres: 1_000)]
        let model = AtlasTimelapseModel(timelineTrips: timelineTrips)
        await model.prepare(timelineTrips: timelineTrips, device: try metalDevice())
        XCTAssertTrue(model.isPlaying)

        model.pause()
        XCTAssertFalse(model.isPlaying)
        model.play()
        XCTAssertTrue(model.isPlaying)
        model.pause()
    }

    /// Линия дошла до конца — рисунок один раз вспыхивает целиком и гаснет, потом всё стоит.
    func testFinishedDrawingFlashesOnceThenStops() async throws {
        let trips = [trip(id: uuid(1), date: Date(timeIntervalSince1970: 1_800_000_000),
                          offset: 0, lengthMetres: 2_000)]
        let model = AtlasTimelapseModel(timelineTrips: trips)
        await model.prepare(timelineTrips: trips, device: try metalDevice())

        model.advance(by: 12)
        XCTAssertEqual(model.cutoff, 1, accuracy: 1e-6)
        XCTAssertTrue(model.isPlaying, "вспышка ещё впереди")
        XCTAssertEqual(model.glowGain, 0, accuracy: 1e-6)

        model.advance(by: TimelapseClock.flashDuration * 0.25)
        XCTAssertEqual(model.glowGain, TimelapseClock.flashPeak, accuracy: 1e-3)
        XCTAssertEqual(model.glowFloor, 1)
        XCTAssertGreaterThan(model.glowWindow, 0.99)

        model.advance(by: TimelapseClock.flashDuration)
        XCTAssertEqual(model.flash, 0)
        XCTAssertEqual(model.glowGain, 0, accuracy: 1e-6)
        XCTAssertEqual(model.glowFloor, 0)
        XCTAssertFalse(model.isPlaying)
    }

    /// Без анимаций вспышки нет вовсе: проигрывание кончается вместе с линией.
    func testReducedMotionSkipsTheFlash() async throws {
        let trips = [trip(id: uuid(1), date: Date(), offset: 0, lengthMetres: 2_000)]
        let model = AtlasTimelapseModel(timelineTrips: trips)
        model.setReduceMotion(true)
        await model.prepare(timelineTrips: trips, device: try metalDevice())

        model.advance(by: 12)
        XCTAssertFalse(model.isPlaying)
        XCTAssertEqual(model.flash, 0)
    }

    /// Пауза посреди вспышки не оставляет рисунок гореть.
    func testPauseDuringTheFlashPutsItOut() async throws {
        let trips = [trip(id: uuid(1), date: Date(), offset: 0, lengthMetres: 2_000)]
        let model = AtlasTimelapseModel(timelineTrips: trips)
        await model.prepare(timelineTrips: trips, device: try metalDevice())
        model.advance(by: 12.3)
        XCTAssertGreaterThan(model.flash, 0)

        model.pause()
        XCTAssertEqual(model.flash, 0)
        XCTAssertEqual(model.glowGain, 0, accuracy: 1e-6)
    }

    /// Палец на полосе ставит линию ровно туда, куда показал, а «Играть» идёт дальше
    /// с того же места, а не с начала.
    func testScrubStopsPlaybackAndResumesFromTheSameSpot() async throws {
        let trips = [trip(id: uuid(1), date: Date(), offset: 0, lengthMetres: 4_000)]
        let model = AtlasTimelapseModel(timelineTrips: trips)
        await model.prepare(timelineTrips: trips, device: try metalDevice())

        model.scrub(to: 0.4)
        XCTAssertFalse(model.isPlaying)
        XCTAssertEqual(model.drawnFraction, 0.4, accuracy: 1e-5)
        XCTAssertEqual(model.cutoff, 0.4, accuracy: 1e-5)

        model.play()
        model.advance(by: 0.05)
        XCTAssertGreaterThan(model.drawnFraction, 0.4)
        XCTAssertLessThan(model.drawnFraction, 0.42)
        model.pause()

        model.scrub(to: 7)
        XCTAssertEqual(model.drawnFraction, 1, accuracy: 1e-6)
        model.scrub(to: -3)
        XCTAssertEqual(model.drawnFraction, 0, accuracy: 1e-6)
    }

    func testInverseSmoothstepUndoesTheEasing() {
        for y in stride(from: 0.0, through: 1.0, by: 0.05) {
            let x = TimelapseClock.inverseSmoothstep(y)
            XCTAssertEqual(x * x * (3 - 2 * x), y, accuracy: 1e-9)
        }
    }

    /// Кадр атласа, в котором есть маршрут, побеждает: проигрывается то, что человек видит.
    func testCameraKeepsTheViewportThatShowsRoutes() {
        let routes = MKMapRect(x: 1_000, y: 1_000, width: 400, height: 300)
        let city = MKMapRect(x: 1_100, y: 1_050, width: 100, height: 80)
        XCTAssertTrue(same(FogTimelineFactory.camera(viewport: city, routes: routes), city))
    }

    /// Кадр мимо маршрутов — тот самый кадр континента, снятый до того, как «Атлас»
    /// доехал до поездок (13 ноября 2026): проиграл бы пустую мглу.
    func testCameraFramesRoutesWhenTheViewportMissesThem() {
        let routes = MKMapRect(x: 1_000, y: 1_000, width: 400, height: 300)
        let elsewhere = MKMapRect(x: 50_000, y: 50_000, width: 900, height: 900)
        XCTAssertTrue(same(FogTimelineFactory.camera(viewport: elsewhere, routes: routes), routes))
        XCTAssertTrue(same(FogTimelineFactory.camera(viewport: nil, routes: routes), routes))
    }

    /// Пока меш строится, рамки маршрутов нет, и камеру ставить рано: её ставят один раз.
    func testCameraWaitsForRoutes() {
        let viewport = MKMapRect(x: 1_100, y: 1_050, width: 100, height: 80)
        XCTAssertNil(FogTimelineFactory.camera(viewport: viewport, routes: nil))
    }

    private func same(_ a: MKMapRect?, _ b: MKMapRect) -> Bool {
        guard let a else { return false }
        return MKMapRectEqualToRect(a, b)
    }

    private func trip(id: UUID, date: Date, offset: Double,
                      lengthMetres: Double) -> FogTimelineTrip {
        FogTimelineTrip(
            id: id, startDate: date,
            runs: [[coordinate(offset: offset), coordinate(offset: offset + lengthMetres / 111_000)]])
    }

    private func coordinate(offset: Double) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: 45, longitude: 38 + offset)
    }

    private func uuid(_ suffix: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", suffix))!
    }

    private func metalDevice() throws -> MTLDevice {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("Metal unavailable") }
        return device
    }
}
