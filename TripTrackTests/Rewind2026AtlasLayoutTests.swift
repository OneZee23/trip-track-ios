#if DEBUG
    import MapKit
    import SwiftUI
    import XCTest
    @testable import TripTrack

    @MainActor
    final class Rewind2026AtlasLayoutTests: XCTestCase {
        private typealias Coordinate = CLLocationCoordinate2D
        private let season = Date(timeIntervalSince1970: 1_790_000_000)

        private func journey(_ index: Int, _ points: [Coordinate], km: Double? = nil) -> Trip {
            let start = season.addingTimeInterval(-Double(index) * 86_400)
            let distance =
                km.map { $0 * 1000 }
                ?? zip(points, points.dropFirst()).reduce(0) {
                    $0 + MKMapPoint($1.0).distance(to: MKMapPoint($1.1))
                }
            let region = points.isEmpty ? nil : RegionAtlas.shared.region(containing: points[points.count / 2])
            return Trip(
                startDate: start, endDate: start.addingTimeInterval(max(300, distance / 20)),
                distance: distance, region: region?.nameRu, isPrivate: false,
                previewPolyline: points.isEmpty ? nil : Trip.encodePolyline(points))
        }

        /// The October load fixture keeps counts and distances only. Coordinates here are artificial.
        private func largeLibrary() -> [Trip] {
            DebugAtlasLoadProfile.realShape.enumerated().map { i, item in
                let a = Double(i)
                let lat = 50 + (a * 3.7).truncatingRemainder(dividingBy: 10)
                let lon = 48 + (a * 19).truncatingRemainder(dividingBy: 82)
                let path = (0..<item.points).map { j -> Coordinate in
                    let p = Double(j) / Double(item.points - 1)
                    return Coordinate(
                        latitude: lat + sin(a) * 2 * p + sin(p * 40 + a) * 0.04,
                        longitude: lon + item.km / 70 * p + cos(p * 33 + a) * 0.04)
                }
                return journey(i, path, km: item.km)
            }
        }

        /// A broad network and a continuous cross-country drive stress different failure modes.
        private func crossCountry() -> [Trip] {
            let towns: [(Double, Double)] = [
                (59.93, 30.31), (58.54, 31.27), (56.86, 35.92), (55.75, 37.62), (56.33, 44.01),
                (55.79, 49.12), (54.74, 55.96), (55.15, 61.40), (56.84, 60.61), (57.15, 65.53),
                (55.01, 73.37), (55.03, 82.92), (55.35, 86.08), (56.01, 92.87), (55.94, 98.00),
                (52.29, 104.30), (51.52, 104.14), (51.83, 107.60), (52.03, 113.50), (53.98, 123.94),
                (53.98, 127.65), (50.91, 128.47), (48.48, 135.08), (46.81, 134.98), (43.12, 131.89),
            ]
            return (1..<towns.count).map { i in
                let start = towns[i - 1]
                let end = towns[i]
                let points = (0...140).map { j -> Coordinate in
                    let p = Double(j) / 140
                    return Coordinate(
                        latitude: start.0 + p * (end.0 - start.0) + 0.09 * sin(6 * .pi * p),
                        longitude: start.1 + p * (end.1 - start.1) + 0.12 * sin(4 * .pi * p))
                }
                return journey(towns.count - i, points)
            }
        }

        private func downtown() -> [Trip] {
            (0..<80).map { i in
                let a = 45.020 + Double((i * 5) % 17) * 0.002
                let b = 38.945 + Double((i * 7) % 23) * 0.0025
                let c = 45.020 + Double((i * 11 + 3) % 17) * 0.002
                let d = 38.945 + Double((i * 3 + 9) % 23) * 0.0025
                return journey(
                    i,
                    [
                        .init(latitude: a, longitude: b), .init(latitude: a, longitude: d),
                        .init(latitude: c, longitude: d), .init(latitude: c, longitude: b),
                    ])
            }
        }

        private func build(_ trips: [Trip]) -> Rewind2026Summary {
            Rewind2026Summary.build(
                trips: trips, vehicles: [], displayName: "Саша",
                homeZone: nil, defaultEdgeMetres: 0)
        }

        /// Present the real SwiftUI layout, including the sheet's own safe area, at the
        /// device's native size. No user library or production session is needed.
        func testNationwideAtlasAndPosterInDeviceWindow() async throws {
            await RegionAtlas.shared.loadIfNeeded()
            let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first as? UIWindowScene)
            let original = scene.windows.first(where: \.isKeyWindow)
            let window = UIWindow(windowScene: scene)
            let lang = LanguageManager()
            let previous = lang.language
            lang.language = .ru
            let library = build(largeLibrary())
            let controller = UIHostingController(rootView: AnyView(EmptyView()))
            window.rootViewController = controller
            window.makeKeyAndVisible()
            defer {
                controller.dismiss(animated: false)
                window.isHidden = true
                window.rootViewController = nil
                original?.makeKey()
                lang.language = previous
            }

            func capture(_ label: String) async throws {
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(200))
                let size = window.bounds.size
                let format = UIGraphicsImageRendererFormat()
                format.scale = window.screen.scale
                let image = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                    XCTAssertTrue(window.drawHierarchy(in: window.bounds, afterScreenUpdates: true))
                }
                XCTAssertEqual(image.size, size)
                print("REWIND window \(label) \(size) insets \(window.safeAreaInsets)")
                try saveRewindImage(image, as: "native-\(Int(size.width))-\(label)")
            }

            for (label, summary, slide) in [
                ("country", library, Rewind2026Stories.Slide.atlas),
                ("west-east", build(crossCountry()), .atlas), ("city", build(downtown()), .atlas),
                ("cover", library, .cover), ("numbers", library, .numbers),
                ("plans", library, .plans), ("thanks", library, .thanks),
            ] {
                controller.rootView = AnyView(
                    Rewind2026Stories(summary: summary, start: slide).id(label)
                        .environmentObject(lang).environment(\.rewindStaticFrame, true)
                        .environment(\.distanceUnit, .km).environment(\.locale, LanguageManager.Language.ru.locale))
                try await capture(label)
            }
            controller.rootView = AnyView(
                Rewind2026Stories(summary: library, start: .atlas)
                    .environmentObject(lang).environment(\.rewindStaticFrame, true))
            for (label, format, edition) in [
                ("studio", RewindPosterFormat.story9x16, RewindPosterEdition.nightNavy),
                ("studio-portrait", .post4x5, .nightNavy), ("studio-square", .square1x1, .warmPaper),
            ] {
                let sheet = UIHostingController(
                    rootView: Rewind2026ShareSlide(summary: library, format: format, edition: edition)
                        .environmentObject(lang).environment(\.distanceUnit, .km)
                        .environment(\.locale, LanguageManager.Language.ru.locale))
                sheet.modalPresentationStyle = .pageSheet
                controller.present(sheet, animated: false)
                try await capture(label)
                XCTAssertNotNil(sheet.presentingViewController)
                await withCheckedContinuation { finished in
                    sheet.dismiss(animated: false) { finished.resume() }
                }
            }
        }

        func testWideCityShortAndNoTrackLayouts() async throws {
            await RegionAtlas.shared.loadIfNeeded()
            let lang = LanguageManager()
            let previous = lang.language
            lang.language = .ru
            defer { lang.language = previous }

            let large = largeLibrary()
            XCTAssertEqual(large.count, 43)
            XCTAssertEqual(large.reduce(0) { $0 + $1.previewCoordinates.count }, 103_797)
            let cases: [(String, [Trip])] = [
                ("country", large), ("west-east", crossCountry()), ("city", downtown()),
                (
                    "short",
                    [
                        journey(
                            1,
                            [
                                .init(latitude: 45.035, longitude: 38.975),
                                .init(latitude: 45.035, longitude: 38.976),
                                .init(latitude: 45.036, longitude: 38.976),
                            ])
                    ]
                ),
                (
                    "polar",
                    [journey(1, [.init(latitude: 66, longitude: 179.7), .init(latitude: 66.1, longitude: -179.8)])]
                ),
                ("no-track", [journey(1, [], km: 8)]), ("empty", []),
            ]
            for (name, trips) in cases {
                let start = Date()
                let summary = build(trips)
                let elapsed = Date().timeIntervalSince(start)
                let withMap = !["empty", "no-track"].contains(name)
                XCTAssertEqual(summary.hasTimelapseRoutes, withMap, name)
                let slide: Rewind2026Stories.Slide = withMap ? .atlas : (trips.isEmpty ? .cover : .numbers)
                for (device, w, h) in [("se", 375.0, 647.0), ("16", 393.0, 759.0), ("max", 440.0, 860.0)] {
                    let view = Rewind2026Stories(summary: summary, start: slide)
                        .environmentObject(lang).environment(\.locale, LanguageManager.Language.ru.locale)
                        .environment(\.distanceUnit, .km).environment(\.rewindStaticFrame, true)
                        .frame(width: w, height: h)
                    let renderer = ImageRenderer(content: view)
                    renderer.scale = 2
                    let frame = try XCTUnwrap(renderer.uiImage)
                    XCTAssertEqual(frame.size, CGSize(width: w, height: h))
                    try saveRewindImage(frame, as: "\(name)-\(device)")
                }
                if !trips.isEmpty {
                    for format in RewindPosterFormat.allCases {
                        let canvas = Rewind2026PosterCanvas(
                            summary: summary, format: format, unit: .km,
                            language: .ru, edition: .nightNavy)
                        let renderer = ImageRenderer(content: canvas)
                        renderer.scale = 3
                        let image = try XCTUnwrap(renderer.uiImage)
                        XCTAssertEqual(image.cgImage?.width, 1080)
                        XCTAssertEqual(image.cgImage?.height, Int(format.renderSize.height * 3))
                        try saveRewindImage(image, as: "\(name)-\(format.rawValue)")
                    }
                }
                print("REWIND sample \(name) build-ms \(Int(elapsed*1000)) runs \(summary.routes.count)")
                guard withMap else { continue }
                for size in [
                    CGSize(width: 320, height: 114), CGSize(width: 360, height: 380),
                    CGSize(width: 393, height: 320), CGSize(width: 440, height: 400),
                ] {
                    let drawing = Rewind2026AtlasCanvas.Drawing(routes: summary.routes, size: size, language: .ru)
                    let bounds = drawing.roads.boundingRect
                    let safe = CGRect(origin: .zero, size: size).insetBy(dx: 8, dy: size.height * 0.11)
                    XCTAssertTrue(
                        safe.contains(bounds.insetBy(dx: -drawing.width / 2, dy: -drawing.width / 2)),
                        "\(name) \(bounds)")
                    if name == "country" || name == "west-east" {
                        XCTAssertGreaterThan(bounds.width, size.width * 0.7)
                        XCTAssertFalse(drawing.cities.isEmpty)
                    }
                    if name == "west-east" {
                        let anchors = drawing.cities.prefix(2).map { $0.0 }
                        XCTAssertEqual(anchors, ["Санкт-Петербург", "Владивосток"])
                        let siberia = try XCTUnwrap(drawing.cities.first { $0.0 == "Новосибирск" })
                        XCTAssertTrue(drawing.land.contains(siberia.1), "A polar ring inverted the land and sea")
                    }
                }
            }
        }
    }
#endif
