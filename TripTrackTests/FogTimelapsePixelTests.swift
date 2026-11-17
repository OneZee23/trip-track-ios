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

    /// Туман законченного проявления — байт в байт туман «Атласа». Жилку здесь снимают:
    /// на «Атласе» она живёт отдельным слоем (`FogVeilVein`), а не в этом кадре.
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
            rect: rect, sizePoints: size, scale: scale, palette: palette, vein: false))

        XCTAssertEqual(bytes(timedImage), bytes(oldImage))
    }

    func testHalfCutoffOpensOnlyTheEarlierHalfOfTheRoute() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let coords = route(in: rect, count: 2)
        let mesh = timedMesh(coords)
        let pixels = try render(mesh, cutoff: 0.5, glow: 0)

        // В шести точках от линии: на самой линии лежит жилка.
        XCTAssertLessThan(pixels.alpha(atX: 85, y: 106), 0.02)
        XCTAssertGreaterThan(pixels.alpha(atX: 220, y: 100), Double(palette.alpha) - 0.01)
    }

    /// Жилка набирается вместе с порогом: на открытой половине она есть, на закрытой
    /// кадр тот же, что без неё. Светлый «Туман» — там без жилки конец проявления был
    /// бледной полосой на бледной карте (находка 16 QA 16 ноября).
    func testVeinFollowsTheCutoff() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let mesh = timedMesh(route(in: rect, count: 21))
        let timeline = FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 0)
        func frame(vein: Bool) throws -> FogPixels {
            let image = try XCTUnwrap(FogOffscreen.renderTimed(
                mesh: mesh, timeline: timeline, rect: rect, sizePoints: size, scale: scale,
                palette: .mist, vein: vein))
            return try XCTUnwrap(FogPixels(image: image, scale: scale))
        }
        let withVein = try frame(vein: true)
        let without = try frame(vein: false)
        let opened = CGPoint(x: 85, y: 100)
        let closed = CGPoint(x: 220, y: 100)

        XCTAssertLessThan(without.alpha(atPoint: opened), 0.02)
        XCTAssertGreaterThan(withVein.alpha(atPoint: opened), 0.85)
        XCTAssertTrue(withVein.pixel(atPoint: closed) == without.pixel(atPoint: closed),
                      "впереди порога жилки нет")
    }

    /// Цвета и порядок проходов — у `FogVeilVein`: сердцевина на 0.9 поверх светлой
    /// обводки. Иначе «Атлас» после проявления показал бы другую линию.
    func testVeinUsesTheAtlasColours() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 10)
        let mesh = timedMesh(route(in: rect, count: 21))
        let image = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 1, glowWindow: 0.05, glowGain: 0),
            rect: rect, sizePoints: size, scale: scale, palette: .mist))
        let pixel = try XCTUnwrap(FogPixels(image: image, scale: scale)).pixel(atPoint: CGPoint(x: 85, y: 100))

        let colours = RouteVeinRenderer.resolvedColors(palette: .mist)
        var core: (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) = (0, 0, 0, 0)
        var casing: (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) = (0, 0, 0, 0)
        _ = colours.network.getRed(&core.r, green: &core.g, blue: &core.b, alpha: &core.a)
        _ = try XCTUnwrap(colours.networkCasing).getRed(&casing.r, green: &casing.g,
                                                        blue: &casing.b, alpha: &casing.a)
        let coreAlpha: CGFloat = 0.9
        let under = casing.a * (1 - coreAlpha)
        func byte(_ value: CGFloat) -> Double { Double(value * 255) }
        XCTAssertEqual(Double(pixel.red), byte(core.r * coreAlpha + casing.r * under), accuracy: 3)
        XCTAssertEqual(Double(pixel.green), byte(core.g * coreAlpha + casing.g * under), accuracy: 3)
        XCTAssertEqual(Double(pixel.blue), byte(core.b * coreAlpha + casing.b * under), accuracy: 3)
        XCTAssertEqual(Double(pixel.alpha), byte(coreAlpha + under), accuracy: 3)
    }

    /// Свечение головы не шире коридора на его экранном полу: на улице коридор держит
    /// пятьдесят метров, и голова шириной с него читалась пятном (находка 16).
    func testGlowStaysNarrowAtStreetZoom() throws {
        try requireMetal()
        let rect = mapRect(metresPerPoint: 0.5)
        let mesh = timedMesh(route(in: rect, count: 21))
        let image = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 1),
            rect: rect, sizePoints: size, scale: scale, palette: palette, vein: false))
        let plain = try XCTUnwrap(FogOffscreen.renderTimed(
            mesh: mesh, timeline: FogTimeline(cutoff: 0.5, glowWindow: 0.05, glowGain: 0),
            rect: rect, sizePoints: size, scale: scale, palette: palette, vein: false))
        let glow = try XCTUnwrap(FogPixels(image: image, scale: scale))
        let none = try XCTUnwrap(FogPixels(image: plain, scale: scale))
        let ceiling = FogVeilRenderer.haloHalfWidthPoints * 1.3
        let outside = CGPoint(x: 140, y: 100 + ceiling + 2)

        XCTAssertFalse(glow.pixel(atPoint: CGPoint(x: 140, y: 100)) == none.pixel(atPoint: CGPoint(x: 140, y: 100)))
        XCTAssertTrue(glow.pixel(atPoint: outside) == none.pixel(atPoint: outside),
                      "за полом коридора свечения нет")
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
        // В восьми точках от линии: на самой линии лежит жилка, а здесь светит только вспышка.
        let start = CGPoint(x: 30, y: 108)
        let end = CGPoint(x: 270, y: 108)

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
