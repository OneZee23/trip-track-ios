import CoreLocation
import MapKit
import Metal
import XCTest
@testable import TripTrack

final class FogTimelapsePixelTests: XCTestCase {
    private let size = CGSize(width: 300, height: 200)
    private let scale: CGFloat = 2
    private let palette = FogVeilPainter.Palette.night
    private let centre = MKMapPoint(CLLocationCoordinate2D(latitude: 45.03, longitude: 38.97))

    func testFinishedTimedFrameMatchesOriginalEncoderByteForByte() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let coords = route(in: rect, count: 2)
        let trip = FogTimelineTrip(id: UUID(), startDate: Date(), runs: [coords])
        let timedMesh = FogTimedMesh.build(trips: [trip], device: try metalDevice())
        let oldLayer = layer(coords)

        let oldImage = try XCTUnwrap(FogOffscreen.render(
            layer: oldLayer, rect: rect, sizePoints: size, scale: scale, palette: palette))
        let timedImage = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: timedMesh, timeline: FogTimeline(cutoff: 1, glowWindow: 0.1, glowGain: 0),
            rect: rect, sizePoints: size, scale: scale, palette: palette))

        XCTAssertEqual(bytes(timedImage), bytes(oldImage))
    }

    func testHalfCutoffOpensOnlyTheEarlierHalfOfTheRoute() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let coords = route(in: rect, count: 2)
        let mesh = timedMesh(coords)
        let pixels = try render(mesh, cutoff: 0.5, glow: 0)

        XCTAssertLessThan(pixels.alpha(atX: 85, y: 100), 0.02)
        XCTAssertGreaterThan(pixels.alpha(atX: 220, y: 100), Double(palette.alpha) - 0.01)
    }

    func testGlowChangesOnlyPixelsNearTheCurrentHead() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let coords = route(in: rect, count: 21)
        let mesh = timedMesh(coords)
        let plain = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 0),
            rect: rect, sizePoints: size, scale: scale, palette: palette))
        let glowing = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 1),
            rect: rect, sizePoints: size, scale: scale, palette: palette))

        let changed = changedPixelColumns(plain, glowing)
        XCTAssertFalse(changed.isEmpty)
        XCTAssertGreaterThan(changed.min() ?? 0, Int(size.width * 0.30 * scale))
        XCTAssertLessThan(changed.max() ?? Int(size.width), Int(size.width * 0.62 * scale))
        let glowPixels = try XCTUnwrap(FogPixels(image: glowing, scale: scale))
        let head = glowPixels.pixel(atPoint: CGPoint(x: 147, y: 100))
        XCTAssertGreaterThan(head.red, head.blue)
    }

    func testReducedMotionTimelineHasNoGlow() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let mesh = timedMesh(route(in: rect, count: 21))
        let reducedMotion = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 1),
            rect: rect, sizePoints: size, scale: scale, palette: palette, reduceMotion: true))
        let explicitNoGlow = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 0),
            rect: rect, sizePoints: size, scale: scale, palette: palette))
        let glowing = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 1),
            rect: rect, sizePoints: size, scale: scale, palette: palette))

        XCTAssertEqual(bytes(reducedMotion), bytes(explicitNoGlow))
        XCTAssertNotEqual(bytes(reducedMotion), bytes(glowing))
    }

    /// Вспышка законченного рисунка светит у его начала так же, как у конца; без
    /// пола у окна начало к этому времени уже остыло бы.
    func testFlashLightsTheWholeDrawingEvenly() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let mesh = timedMesh(route(in: rect, count: 21))
        func frame(_ timeline: FogTimeline) throws -> FogPixels {
            let image = try XCTUnwrap(FogOffscreen.renderTimed(
                mesh: mesh, timeline: timeline, rect: rect, sizePoints: size, scale: scale,
                palette: palette))
            return try XCTUnwrap(FogPixels(image: image, scale: scale))
        }
        let tail = try frame(FogTimeline(cutoff: 1, glowWindow: 0.9999, glowGain: 0.5))
        let flash = try frame(FogTimeline(cutoff: 1, glowWindow: 0.9999, glowGain: 0.5,
                                          glowFloor: 1))
        let start = CGPoint(x: 30, y: 100)
        let end = CGPoint(x: 270, y: 100)

        XCTAssertGreaterThan(flash.alpha(atPoint: start), 0.3)
        XCTAssertEqual(flash.alpha(atPoint: start), flash.alpha(atPoint: end), accuracy: 0.02)
        XCTAssertGreaterThan(flash.pixel(atPoint: start).red, flash.pixel(atPoint: start).blue)
        XCTAssertLessThan(tail.alpha(atPoint: start), flash.alpha(atPoint: start) - 0.2)
    }

    private func timedMesh(_ coordinates: [CLLocationCoordinate2D]) -> FogTimedMesh {
        FogTimedMesh.build(
            trips: [FogTimelineTrip(id: UUID(), startDate: Date(), runs: [coordinates])],
            device: MTLCreateSystemDefaultDevice()!)
    }

    private func render(_ mesh: FogTimedMesh, cutoff: Float, glow: Float) throws -> FogPixels {
        let rect = mapRect(metresPerPoint: 10)
        let image = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh,
            timeline: FogTimeline(cutoff: cutoff, glowWindow: 0.05, glowGain: glow),
            rect: rect, sizePoints: size, scale: scale, palette: palette))
        return try XCTUnwrap(FogPixels(image: image, scale: scale))
    }

    private func layer(_ coordinates: [CLLocationCoordinate2D]) -> RevealedLayer {
        let points = coordinates.map { MKMapPoint($0) }
        let line = MKPolyline(points: points, count: points.count)
        let multi = MKMultiPolyline([line])
        return RevealedLayer(fine: multi, mid: multi, far: multi,
                             cellCount: 1, openedKm: 1, regionIds: [])
    }

    private func route(in rect: MKMapRect, count: Int) -> [CLLocationCoordinate2D] {
        (0..<count).map { index in
            let x = rect.minX + rect.width * Double(index) / Double(count - 1)
            return MKMapPoint(x: x, y: rect.midY).coordinate
        }
    }

    private func mapRect(metresPerPoint: Double) -> MKMapRect {
        let pointsPerMetre = MKMapPointsPerMeterAtLatitude(centre.coordinate.latitude)
        let width = Double(size.width) * metresPerPoint * pointsPerMetre
        let height = Double(size.height) * metresPerPoint * pointsPerMetre
        return MKMapRect(x: centre.x - width / 2, y: centre.y - height / 2,
                         width: width, height: height)
    }

    private func bytes(_ image: CGImage) -> [UInt8] {
        guard let data = image.dataProvider?.data else { return [] }
        let length = CFDataGetLength(data)
        var result = [UInt8](repeating: 0, count: length)
        CFDataGetBytes(data, CFRange(location: 0, length: length), &result)
        return result
    }

    private func changedPixelColumns(_ first: CGImage, _ second: CGImage) -> [Int] {
        guard let left = first.dataProvider?.data, let right = second.dataProvider?.data else { return [] }
        let width = first.width
        let height = first.height
        let stride = first.bytesPerRow
        var a = [UInt8](repeating: 0, count: CFDataGetLength(left))
        var b = [UInt8](repeating: 0, count: CFDataGetLength(right))
        CFDataGetBytes(left, CFRange(location: 0, length: a.count), &a)
        CFDataGetBytes(right, CFRange(location: 0, length: b.count), &b)
        return (0..<width).filter { x in
            (0..<height).contains { y in
                let index = y * stride + x * 4
                return a[index] != b[index] || a[index + 1] != b[index + 1]
                    || a[index + 2] != b[index + 2] || a[index + 3] != b[index + 3]
            }
        }
    }

    private func metalDevice() throws -> MTLDevice {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("Metal unavailable") }
        return device
    }

    private func requireMetal() throws {
        guard MTLCreateSystemDefaultDevice() != nil else { throw XCTSkip("Metal unavailable") }
    }
}
