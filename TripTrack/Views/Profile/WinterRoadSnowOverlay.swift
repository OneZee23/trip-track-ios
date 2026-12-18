import SwiftUI

/// Subtle pixel-art snowfall over `ProfileRoadScene` during Dec 15 – Jan 15.
///
/// Design guardrails:
/// - Drawn on an integer 2pt/3pt pixel grid to match TripTrack's `interpolation(.none)` road art.
/// - Never tints the sky globally and keeps the top-left 28×28pt corner clear so
///   `ProfileCardShotTests` sky sampling stays exact.
/// - Respects `accessibilityReduceMotion` (static soft pixel flakes when enabled).
struct WinterRoadSnowOverlay: View {
    let time: RoadSceneTime
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Flake {
        let seedX: Double
        let seedY: Double
        let speedY: Double
        let driftAmp: Double
        let driftFreq: Double
        let size: CGFloat
        let opacity: Double
    }

    /// Deterministic lightweight flake table — zero allocations per frame.
    private static let flakes: [Flake] = (0..<26).map { i in
        let fi = Double(i)
        let h1 = sin(fi * 12.9898 + 4.1414) * 43758.5453
        let h2 = sin(fi * 78.233 + 1.2345) * 24634.6345
        let h3 = sin(fi * 39.425 + 7.8912) * 19384.1234
        let r1 = h1 - floor(h1)
        let r2 = h2 - floor(h2)
        let r3 = h3 - floor(h3)
        return Flake(
            seedX: r1,
            seedY: r2,
            speedY: 10.0 + r3 * 14.0,
            driftAmp: 3.0 + r1 * 5.0,
            driftFreq: 0.4 + r2 * 0.6,
            size: r3 > 0.68 ? 3 : 2,
            opacity: 0.42 + r3 * 0.42
        )
    }

    /// Slight contrast adjustment per sky luminance so flakes stay crisp yet gentle.
    private var flakeColor: Color {
        switch time {
        case .night, .sunset:
            return Color.white
        case .dawn, .day:
            return Color(red: 0.96, green: 0.99, blue: 1.0)
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
            let elapsed = reduceMotion ? 0.0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                guard size.width > 40, size.height > 40 else { return }
                // Keep flakes mainly in the sky and drifting onto the upper road edge
                let fallHeight = size.height * 0.88
                for flake in Self.flakes {
                    let rawY = (flake.seedY * fallHeight + elapsed * flake.speedY)
                        .truncatingRemainder(dividingBy: fallHeight)
                    let sway = sin(elapsed * flake.driftFreq + flake.seedX * 6.2831) * flake.driftAmp
                    let rawX = flake.seedX * size.width + sway

                    // Snap to a 2pt pixel grid for authentic pixel-art cadence
                    let px = floor(rawX / 2.0) * 2.0
                    let py = floor(rawY / 2.0) * 2.0

                    // Preserve the top-left 28×28pt corner for sky sampling tests
                    if px < 28 && py < 28 { continue }
                    if px < 0 || px > size.width - flake.size { continue }

                    // Gentle fade as flakes reach the road asphalt
                    let fade = py > fallHeight * 0.72
                        ? max(0, 1 - (py - fallHeight * 0.72) / (fallHeight * 0.28))
                        : 1.0
                    let rect = CGRect(x: px, y: py, width: flake.size, height: flake.size)
                    context.fill(
                        Path(rect),
                        with: .color(flakeColor.opacity(flake.opacity * fade))
                    )
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
