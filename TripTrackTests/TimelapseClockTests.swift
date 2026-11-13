import CoreLocation
import Metal
import XCTest
@testable import TripTrack

/// Часы — один счёт на экран и на ролик. Экран обязан показывать ровно их кадры, иначе
/// видео разошлось бы с тем, что человек видел.
@MainActor
final class TimelapseClockTests: XCTestCase {
    func testModelShowsTheClockFrameByFrame() async throws {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("Metal unavailable") }
        let trips = [FogTimelineTrip(
            id: UUID(), startDate: Date(timeIntervalSince1970: 1_800_000_000),
            runs: [[CLLocationCoordinate2D(latitude: 45, longitude: 38),
                    CLLocationCoordinate2D(latitude: 45, longitude: 38.03)]])]
        for reduceMotion in [false, true] {
            let model = AtlasTimelapseModel(timelineTrips: trips)
            model.setReduceMotion(reduceMotion)
            await model.prepare(timelineTrips: trips, device: device)
            let clock = model.clock
            var elapsed = 0.0
            for step in [0.5, 1.7, 3.0, 2.5, 4.1, 0.3, 0.2, 0.6] {
                model.advance(by: step)
                elapsed = min(clock.totalDuration, elapsed + step)
                let frame = clock.frame(at: elapsed)
                XCTAssertEqual(model.cutoff, frame.cutoff, accuracy: 1e-6, "t=\(elapsed)")
                XCTAssertEqual(model.glowGain, frame.glowGain, accuracy: 1e-6, "t=\(elapsed)")
                XCTAssertEqual(model.glowWindow, frame.glowWindow, accuracy: 1e-6, "t=\(elapsed)")
                XCTAssertEqual(model.glowFloor, frame.glowFloor, "t=\(elapsed)")
            }
            XCTAssertFalse(model.isPlaying)
        }
    }

    func testFlashPeaksAQuarterInAndIsGoneAtTheEnd() {
        let clock = TimelapseClock(playbackStart: 0, playbackEnd: 1, duration: 8, reduceMotion: false)
        XCTAssertEqual(clock.flash(at: 8), 0)
        XCTAssertEqual(clock.flash(at: 8 + TimelapseClock.flashDuration / 4), TimelapseClock.flashPeak,
                       accuracy: 1e-4)
        XCTAssertEqual(clock.flash(at: clock.totalDuration), 0, accuracy: 1e-6)
        XCTAssertEqual(clock.frame(at: 8.2).glowFloor, 1)
        let calm = TimelapseClock(playbackStart: 0, playbackEnd: 1, duration: 8, reduceMotion: true)
        XCTAssertEqual(calm.totalDuration, 8)
        XCTAssertEqual(calm.flash(at: 8.2), 0)
    }
}
