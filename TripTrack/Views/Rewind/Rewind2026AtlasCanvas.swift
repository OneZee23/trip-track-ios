import MapKit
import SwiftUI

/// A printable Atlas. The route, land and city layers share one projection.
/// No map service is queried, including when the user exports an image.
struct Rewind2026AtlasCanvas: View {
    let routes: [Rewind2026Route]
    let surface: Rewind2026Theme.Surface
    let language: LanguageManager.Language
    var animate = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.rewindStaticFrame) private var staticFrame
    @State private var revealed = false

    var body: some View {
        GeometryReader { geo in
            let drawing = Drawing(routes: routes, size: geo.size, language: language)
            ZStack {
                Canvas { context, size in
                    drawBase(drawing, context: &context, size: size)
                }
                drawing.roads
                    .trim(from: 0, to: animate && !reduceMotion && !staticFrame && !revealed ? 0 : 1)
                    .stroke(surface.accent, style: stroke(drawing.width))
                    .shadow(color: surface.accent.opacity(0.42), radius: 3)
                Canvas { context, size in
                    drawCities(drawing, context: &context, size: size)
                }
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.11),
                        .init(color: .black, location: 0.89),
                        .init(color: .clear, location: 1),
                    ], startPoint: .top, endPoint: .bottom))
        }
        .clipped()
        .onAppear {
            guard animate, !reduceMotion, !staticFrame else { return }
            withAnimation(.easeInOut(duration: 1.6)) { revealed = true }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppStrings.rewind2026MapTitle(language))
    }

    private func stroke(_ width: CGFloat) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
    }

    private func drawBase(_ drawing: Drawing, context: inout GraphicsContext, size: CGSize) {
        let dark = surface.isDark
        let base = Path(CGRect(origin: .zero, size: size))
        let water = dark ? Color(red: 0.055, green: 0.14, blue: 0.26) : Color(red: 0.77, green: 0.87, blue: 0.93)
        let land = dark ? Color(red: 0.13, green: 0.23, blue: 0.32) : Color(red: 0.96, green: 0.91, blue: 0.81)
        context.fill(base, with: .color(drawing.land.isEmpty ? surface.background : water))
        context.fill(drawing.land, with: .color(land))
        context.stroke(drawing.land, with: .color(surface.ink.opacity(0.17)), lineWidth: 0.8)
        var dots = Path()
        for x in stride(from: 0, to: size.width, by: 12) {
            for y in stride(from: 0, to: size.height, by: 12) {
                dots.addEllipse(in: CGRect(x: x, y: y, width: 1, height: 1))
            }
        }
        context.fill(dots, with: .color(surface.ink.opacity(0.14)))
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 9))
            layer.stroke(drawing.roads, with: .color(surface.accent.opacity(dark ? 0.23 : 0.26)), style: stroke(22))
        }
        context.stroke(
            drawing.roads, with: .color(surface.background.opacity(0.75)), style: stroke(drawing.width + 2.4))
    }

    private func drawCities(_ drawing: Drawing, context: inout GraphicsContext, size: CGSize) {
        let small = size.height < 225
        var taken: [CGRect] = []
        let frame = CGRect(origin: .zero, size: size).insetBy(dx: 10, dy: size.height * 0.08)
        for (name, point) in drawing.cities {
            guard taken.count < (small ? 4 : 7) else { break }
            let label = context.resolve(
                Text(name).font(.inter(small ? 10 : 12, weight: .bold)).foregroundColor(surface.ink))
            let box = label.measure(in: CGSize(width: 1000, height: 60))
            let half = box.width / 2
            let offsets: [(CGFloat, CGFloat)] = [
                (0, -14), (0, 14), (half + 8, 0), (-half - 8, 0),
                (-half, 14), (half, -14), (-half, -14), (half, 14),
                (0, 25), (0, -25), (half + 20, -18), (-half - 20, 18),
                (-half - 20, -18), (half + 20, 18),
                (half + 25, -7), (-half - 25, -7), (half + 25, 7), (-half - 25, 7),
            ]
            let candidates = offsets.map { dx, dy in
                CGRect(
                    x: point.x + dx - half, y: point.y + dy - box.height / 2,
                    width: box.width, height: box.height)
            }.filter { candidate in
                frame.contains(candidate) && !taken.contains { $0.intersects(candidate) || $0.contains(point) }
            }
            let clear = candidates.first { !drawing.roadMask.intersects($0.insetBy(dx: -2, dy: -2)) }
            // The biggest city is often right inside a dense junction. Keep one
            // anchor label there even when every direction crosses a route.
            guard let rect = clear ?? (taken.isEmpty ? candidates.first : nil) else { continue }
            if clear == nil {
                let halo = Path(roundedRect: rect.insetBy(dx: -3, dy: -1), cornerRadius: 4)
                context.fill(halo, with: .color(surface.background.opacity(0.90)))
            }
            taken.append(rect.union(CGRect(origin: point, size: CGSize(width: 1, height: 1))).insetBy(dx: -5, dy: -4))
            let closest = CGPoint(
                x: min(rect.maxX, max(rect.minX, point.x)),
                y: min(rect.maxY, max(rect.minY, point.y)))
            if hypot(closest.x - point.x, closest.y - point.y) > 12 {
                var leader = Path()
                leader.move(to: point)
                leader.addLine(to: closest)
                context.stroke(leader, with: .color(surface.muted), lineWidth: 0.7)
            }
            let marker = Path(ellipseIn: CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6))
            context.stroke(marker, with: .color(surface.background), lineWidth: 2)
            context.fill(marker, with: .color(surface.ink))
            context.draw(label, in: rect)
        }
    }

    /// A three-point grid keeps label placement independent of the number of GPS fixes.
    /// Treat every move as a new track, including moves on either side of a hidden section.
    struct RoadMask {
        private var cells = Set<CGPointKey>()
        private let step: CGFloat = 3

        private struct CGPointKey: Hashable {
            let x: Int
            let y: Int
        }

        init(_ path: Path = Path()) {
            var previous = CGPoint.zero
            path.forEach { element in
                switch element {
                case .move(let p):
                    previous = p
                case .line(let p):
                    let dx = p.x - previous.x
                    let dy = p.y - previous.y
                    let steps = max(1, Int(ceil(max(abs(dx), abs(dy)) / step)))
                    for index in 0...steps {
                        let t = CGFloat(index) / CGFloat(steps)
                        cells.insert(
                            CGPointKey(
                                x: Int((previous.x + dx * t) / step),
                                y: Int((previous.y + dy * t) / step)))
                    }
                    previous = p
                default:
                    break
                }
            }
        }

        func intersects(_ rect: CGRect) -> Bool {
            for y in Int(rect.minY / step)...Int(rect.maxY / step) {
                for x in Int(rect.minX / step)...Int(rect.maxX / step) {
                    if cells.contains(CGPointKey(x: x, y: y)) { return true }
                }
            }
            return false
        }
    }

    /// Local journeys use the same Mercator coordinates as Atlas. For a long
    /// east-west band at high latitude, use a tangent Lambert conformal conic.
    /// The central parallel comes from the trips. Scaling is uniform in both axes.
    private struct Projection {
        let centre: MKMapPoint
        let curvature: Double
        private let world = MKMapRect.world.width

        init(_ points: [[MKMapPoint]], first: MKMapPoint) {
            var bounds = CGRect.null
            for run in points {
                for point in run {
                    let dx = point.x - first.x
                    let x = point.x - (dx / world).rounded() * world
                    bounds = bounds.union(CGRect(x: x, y: point.y, width: 0, height: 0))
                }
            }
            centre = MKMapPoint(x: bounds.midX, y: bounds.midY)
            let lat = centre.coordinate.latitude
            let wide = bounds.width > world / 9 && bounds.width < world / 2 && bounds.width > bounds.height * 1.7
            curvature = wide && abs(lat) > 30 ? sin(lat * .pi / 180) * 2 * .pi / world : 0
        }

        func project(_ point: MKMapPoint) -> CGPoint {
            let delta = point.x - centre.x
            let x = delta - (delta / world).rounded() * world
            let y = point.y - centre.y
            guard curvature != 0 else { return CGPoint(x: x, y: y) }
            let angle = x * curvature
            let radius = exp(y * curvature) / curvature
            return CGPoint(x: radius * sin(angle), y: radius * cos(angle) - 1 / curvature)
        }

        func intersects(_ region: RegionAtlas.Region, frame: CGRect, transform: CGAffineTransform) -> Bool {
            let b = region.bounds
            let nw = MKMapPoint(.init(latitude: b.maxLat, longitude: b.minLon))
            let se = MKMapPoint(.init(latitude: b.minLat, longitude: b.maxLon))
            let wraps = b.maxLon - b.minLon > 180
            let top = project(nw).applying(transform)
            let bottom = project(se).applying(transform)
            if curvature == 0 {
                guard top.y <= frame.maxY, bottom.y >= frame.minY else { return false }
                return wraps || (bottom.x >= top.x && top.x <= frame.maxX && bottom.x >= frame.minX)
            }
            if wraps {
                // A ring around the opposite pole can enclose the entire projected
                // map. Reject distant parallels before closing the ring on screen.
                let pole = CGPoint(x: 0, y: -1 / curvature).applying(transform)
                let dx = max(abs(pole.x - frame.minX), abs(pole.x - frame.maxX))
                let dy = max(abs(pole.y - frame.minY), abs(pole.y - frame.maxY))
                let nearest = curvature > 0 ? top : bottom
                return hypot(nearest.x - pole.x, nearest.y - pole.y) <= hypot(dx, dy)
            }
            // A curved parallel can have its extremum between the corners.
            let middle = min(se.x, max(nw.x, centre.x))
            var box = CGRect.null
            for x in [nw.x, middle, se.x] {
                for y in [nw.y, se.y] {
                    let corner = project(.init(x: x, y: y)).applying(transform)
                    box = box.union(CGRect(origin: corner, size: .zero))
                }
            }
            return box.intersects(frame)
        }
    }

    struct Drawing {
        var land = Path()
        var roads = Path()
        var roadMask = RoadMask()
        var cities: [(String, CGPoint)] = []
        let width: CGFloat

        init(routes: [Rewind2026Route], size: CGSize, language: LanguageManager.Language) {
            let runs = routes.flatMap(\.runs).map { $0.map { MKMapPoint($0.coordinate) } }
            width = size.height < 220 ? 2 : 2.8
            guard size.width > 0, size.height > 0, let first = runs.first?.first else { return }
            let projection = Projection(runs, first: first)
            var path = Path()
            for run in runs { path.addLines(run.map(projection.project)) }
            let bounds = path.boundingRect
            let minimum = MKMapPointsPerMeterAtLatitude(first.coordinate.latitude) * 100
            let wide = bounds.width > 2 * bounds.height
            let factor = min(
                size.width * (wide ? 0.87 : 0.80) / max(bounds.width, minimum),
                size.height * 0.71 / max(bounds.height, minimum))
            let transform = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
                .scaledBy(x: factor, y: factor)
                .translatedBy(x: -bounds.midX, y: -bounds.midY)
            func screen(_ point: MKMapPoint) -> CGPoint { projection.project(point).applying(transform) }

            // Keep every break and both ends, but do not stroke thousands of
            // vertices in the same fraction of a point on a country-size map.
            for run in runs {
                guard let start = run.first, let end = run.last else { continue }
                var last = screen(start)
                roads.move(to: last)
                for item in run.dropFirst().dropLast() {
                    let p = screen(item)
                    if max(abs(p.x - last.x), abs(p.y - last.y)) < 0.32 { continue }
                    roads.addLine(to: p)
                    last = p
                }
                roads.addLine(to: screen(end))
            }
            roadMask = RoadMask(roads)

            let frame = CGRect(origin: .zero, size: size)
            let atlas = RegionAtlas.shared
            var towns: [(RegionAtlas.City, CGPoint)] = []
            for region in atlas.regions where projection.intersects(region, frame: frame, transform: transform) {
                for ring in region.rings where ring.count >= 6 {
                    var points: [CGPoint] = []
                    for i in stride(from: 0, to: ring.count - 1, by: 2) {
                        let p = screen(MKMapPoint(.init(latitude: ring[i], longitude: ring[i + 1])))
                        if let last = points.last, abs(p.x - last.x) < 0.45 && abs(p.y - last.y) < 0.45 { continue }
                        points.append(p)
                    }
                    guard points.count >= 3 else { continue }
                    land.addLines(points)
                    land.closeSubpath()
                }
                for city in atlas.cities(in: region.id) {
                    let p = screen(MKMapPoint(city.coordinate))
                    if frame.contains(p) { towns.append((city, p)) }
                }
            }
            let bySize = towns.sorted { $0.0.population > $1.0.population }
            let tolerance: CGFloat = projection.curvature == 0 ? 7 : 3
            var near = bySize.filter { _, point in
                roadMask.intersects(CGRect(origin: point, size: .zero).insetBy(dx: -tolerance, dy: -tolerance))
            }
            if wide, near.count > 2 {
                let box = roads.boundingRect
                let ends = [runs.first?.first, runs.last?.last].compactMap { $0 }
                // A large neighbour can be just a few pixels away at country scale.
                // Prefer a city actually at the start or finish when it is on this edge.
                for (index, edge) in [box.minX, box.maxX].enumerated() {
                    let span = box.width * 0.08
                    let anchor = ends.first { abs(screen($0).x - edge) <= span }
                    let terminal = anchor.flatMap { end in
                        near.firstIndex { city, point in
                            abs(point.x - edge) <= span && MKMapPoint(city.coordinate).distance(to: end) <= 15_000
                        }
                    }
                    if let match = terminal ?? near.firstIndex(where: { abs($0.1.x - edge) <= span }) {
                        near.insert(near.remove(at: match), at: index)
                    }
                }
            }
            cities = (near.isEmpty ? bySize.prefix(3) : near.prefix(24)).map {
                ($0.0.localizedName(language), $0.1)
            }
        }
    }
}
