import AVFoundation
import CoreLocation
import MapKit
import Metal
import XCTest
@testable import TripTrack

/// Ролик проверяется по кадрам самого файла: длина, размер, мгла в начале, открытый
/// коридор в конце, огненная голова посередине и карточка приложения последней.
final class AtlasTimelapseExporterTests: XCTestCase {
    private let centre = MKMapPoint(CLLocationCoordinate2D(latitude: 45.03, longitude: 38.97))
    /// Маршрут выше середины: перевёрнутый туман открыл бы его зеркально.
    private let routeY = 0.38

    func testVideoRectWidensToNineBySixteenAroundTheCentre() {
        let wide = MKMapRect(x: 1_000, y: 2_000, width: 900, height: 300)
        let tall = MKMapRect(x: 1_000, y: 2_000, width: 100, height: 900)
        for rect in [wide, tall] {
            let video = AtlasTimelapseExporter.videoRect(around: rect)
            XCTAssertEqual(video.width / video.height, 360.0 / 640.0, accuracy: 1e-9)
            XCTAssertEqual(video.midX, rect.midX, accuracy: 1e-6)
            XCTAssertEqual(video.midY, rect.midY, accuracy: 1e-6)
            XCTAssertGreaterThanOrEqual(video.width, rect.width - 1e-6)
            XCTAssertGreaterThanOrEqual(video.height, rect.height - 1e-6)
        }
    }

    func testExportWritesTheWholeRevealAtFullSize() async throws {
        let (job, background) = try makeJob(duration: 1)
        let url = try await AtlasTimelapseExporter.export(job, background: background,
                                                          endCardLine: "Туман",
                                                          foreground: alwaysActive()) { _ in }
        let asset = AVURLAsset(url: url)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        let track = try XCTUnwrap(tracks.first)
        let size = try await track.load(.naturalSize)
        XCTAssertEqual(size.width, 1080)
        XCTAssertEqual(size.height, 1920)
        let counts = AtlasTimelapseExporter.frameCount(for: job.clock)
        let expected = Double(counts.reveal + counts.hold + counts.card) / 30
        let duration = try await asset.load(.duration).seconds
        XCTAssertEqual(duration, expected, accuracy: 1.0 / 30 + 1e-3)

        let first = try await frame(of: asset, at: 0)
        XCTAssertLessThan(first.luminance(atX: 0.5, y: routeY), 130, "в начале всё под мглой")
        // Плашка подписи вверху слева: кадр не перевёрнут.
        XCTAssertGreaterThan(first.luminance(atX: 0.07, y: 0.11), 200, "подпись вверху")
        XCTAssertLessThan(first.luminance(atX: 0.07, y: 0.89), 130, "внизу мгла, а не подпись")
        let middle = try await frame(of: asset, at: 0.5)
        let head = middle.rgb(atX: 0.48, y: routeY)
        XCTAssertGreaterThan(head.r, head.b + 40, "голова линии горит терракотой")
        XCTAssertLessThan(middle.luminance(atX: 0.75, y: routeY), 130, "впереди головы ещё мгла")
        let finished = try await frame(of: asset, at: Double(counts.reveal + counts.hold / 2) / 30)
        // Чуть в стороне от линии: на ней самой лежит жилка, как на «Атласе».
        XCTAssertGreaterThan(finished.luminance(atX: 0.75, y: routeY + 0.008), 170, "коридор открыт до конца")
        let vein = finished.rgb(atX: 0.75, y: routeY)
        XCTAssertGreaterThan(vein.r, vein.b + 40, "по открытому идёт жилка")
        XCTAssertLessThan(finished.luminance(atX: 0.75, y: 1 - routeY), 130,
                          "зеркально маршруту мгла цела: туман не перевёрнут")
        let card = try await frame(of: asset, at: expected - 1.0 / 30)
        XCTAssertGreaterThan(card.luminance(atX: 0.1, y: 0.9), 220, "последней идёт карточка")
    }

    func testCancellingStopsEarlyAndRemovesTheFile() async throws {
        let (job, background) = try makeJob(duration: 6)
        var lastProgress = 0.0
        let task = Task {
            try await AtlasTimelapseExporter.export(job, background: background,
                                                    endCardLine: "Туман",
                                                    foreground: alwaysActive()) { lastProgress = $0 }
        }
        try await Task.sleep(nanoseconds: 400_000_000)
        task.cancel()
        do {
            _ = try await task.value
            XCTFail("ролик дописался, хотя его отменили")
        } catch is CancellationError {
        }
        XCTAssertLessThan(lastProgress, 1)
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("reveal-export/TripTrack.mp4")
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    /// Ушёл из приложения во время сборки — ни кадра, пока не вернулся: GPU из фона —
    /// это убитое приложение. Вернулся — ролик дописывается целиком.
    func testExportWaitsWhileTheAppIsNotActive() async throws {
        let (job, background) = try makeJob(duration: 1)
        let center = NotificationCenter()
        let foreground = AtlasTimelapseExporter.ForegroundGate(center: center)
        center.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertFalse(foreground.isActive)
        var lastProgress = 0.0
        let task = Task {
            try await AtlasTimelapseExporter.export(job, background: background,
                                                    endCardLine: "Туман",
                                                    foreground: foreground) { lastProgress = $0 }
        }
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertEqual(lastProgress, 0, "в неактивном приложении не собрано ни кадра")
        center.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        let url = try await task.value
        XCTAssertEqual(lastProgress, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))
    }

    // MARK: - Помощники

    /// Свой центр уведомлений: настоящий слышит приложение-хозяин тестов.
    private func alwaysActive() -> AtlasTimelapseExporter.ForegroundGate {
        AtlasTimelapseExporter.ForegroundGate(center: NotificationCenter())
    }

    /// Маршрут поперёк середины кадра, от 20 % до 80 % ширины; мгла ночная, подложка
    /// ровная серая вместо снимка карты (снапшоттер в тестах не работает).
    private func makeJob(duration: TimeInterval) throws -> (AtlasTimelapseExporter.Job, UIImage) {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("Metal unavailable") }
        let side = 2_000 * MKMapPointsPerMeterAtLatitude(centre.coordinate.latitude)
        let camera = AtlasTimelapseExporter.videoRect(
            around: MKMapRect(x: centre.x - side / 2, y: centre.y - side / 2, width: side, height: side))
        let coordinates = (0...20).map { index in
            MKMapPoint(x: camera.minX + camera.width * (0.2 + 0.6 * Double(index) / 20),
                       y: camera.minY + camera.height * routeY).coordinate
        }
        let mesh = FogTimedMesh.build(
            trips: [FogTimelineTrip(id: UUID(), startDate: Date(timeIntervalSince1970: 1_800_000_000),
                                    runs: [coordinates])],
            device: device)
        let job = AtlasTimelapseExporter.Job(
            mesh: mesh, camera: camera, palette: .night, cells: false,
            clock: TimelapseClock(playbackStart: 0, playbackEnd: 1, duration: duration, reduceMotion: false),
            language: .ru, unit: .km)
        let format = UIGraphicsImageRendererFormat()
        format.scale = AtlasTimelapseExporter.scale
        let background = UIGraphicsImageRenderer(size: AtlasTimelapseExporter.pointSize, format: format)
            .image { context in
                UIColor(white: 200 / 255, alpha: 1).setFill()
                context.fill(CGRect(origin: .zero, size: AtlasTimelapseExporter.pointSize))
            }
        return (job, background)
    }

    private func frame(of asset: AVAsset, at seconds: Double) async throws -> Pixels {
        let generator = AVAssetImageGenerator(asset: asset)
        generator.requestedTimeToleranceBefore = .zero
        generator.requestedTimeToleranceAfter = .zero
        let image = try await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)).image
        return try XCTUnwrap(Pixels(image))
    }

    private struct Pixels {
        let width: Int
        let height: Int
        let bytes: [UInt8]

        init?(_ image: CGImage) {
            width = image.width
            height = image.height
            var data = [UInt8](repeating: 0, count: width * height * 4)
            let drawn = data.withUnsafeMutableBytes { raw -> Bool in
                guard let context = CGContext(
                    data: raw.baseAddress, width: image.width, height: image.height,
                    bitsPerComponent: 8, bytesPerRow: image.width * 4,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                return true
            }
            guard drawn else { return nil }
            bytes = data
        }

        /// Доли ширины и высоты, отсчёт сверху слева, как в кадре.
        func rgb(atX x: Double, y: Double) -> (r: Double, g: Double, b: Double) {
            let column = min(width - 1, max(0, Int(x * Double(width))))
            let row = min(height - 1, max(0, Int(y * Double(height))))
            let i = (row * width + column) * 4
            return (Double(bytes[i]), Double(bytes[i + 1]), Double(bytes[i + 2]))
        }

        func luminance(atX x: Double, y: Double) -> Double {
            let p = rgb(atX: x, y: y)
            return 0.299 * p.r + 0.587 * p.g + 0.114 * p.b
        }
    }
}
