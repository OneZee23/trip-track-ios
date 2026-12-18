import SwiftUI

/// Visual tokens and atmospheric backdrops for Rewind 2026.
///
/// Follows TripTrack's visual soul: deep midnight winter obsidian paired with
/// crisp pixel-grid snow, warm terracotta headlight accent (`AppTheme.accent`),
/// frost borders, and pure `Inter` typography (plus the brand's `PressStart2P`
/// stamp for the `2026` year mark).
enum Rewind2026Theme {
    static let midnightTop = Color(red: 11/255, green: 16/255, blue: 30/255)
    static let midnightBottom = Color(red: 20/255, green: 29/255, blue: 48/255)
    static let warmNightTop = Color(red: 23/255, green: 19/255, blue: 28/255)
    static let warmNightBottom = Color(red: 40/255, green: 25/255, blue: 30/255)
    static let frostSurface = Color.white.opacity(0.08)
    static let frostBorder = Color.white.opacity(0.14)
    static let iceBlue = Color(red: 168/255, green: 214/255, blue: 255/255)
    static let goldAccent = Color(red: 245/255, green: 194/255, blue: 86/255)

    static let pixelFontName = "PressStart2P-Regular"

    static func gradient(for slideIndex: Int) -> LinearGradient {
        let colors: [Color]
        switch slideIndex % 4 {
        case 0:
            colors = [midnightTop, Color(red: 19/255, green: 31/255, blue: 56/255), midnightBottom]
        case 1:
            colors = [Color(red: 15/255, green: 22/255, blue: 38/255), Color(red: 31/255, green: 28/255, blue: 46/255)]
        case 2:
            colors = [warmNightTop, warmNightBottom]
        default:
            colors = [Color(red: 12/255, green: 24/255, blue: 36/255), Color(red: 18/255, green: 37/255, blue: 52/255)]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// Crisp pixel-grid snowfall drifting across full-screen Rewind slides.
struct RewindSnowBackdrop: View {
    var flakeCount: Int = 34
    var warmGlow: Bool = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Flake {
        let x: Double
        let y: Double
        let speed: Double
        let sway: Double
        let freq: Double
        let size: CGFloat
        let alpha: Double
    }

    private let flakes: [Flake]

    init(flakeCount: Int = 34, warmGlow: Bool = true) {
        self.flakeCount = flakeCount
        self.warmGlow = warmGlow
        self.flakes = (0..<flakeCount).map { i in
            let fi = Double(i)
            let r1 = Self.hash(fi * 12.9898 + 1.23)
            let r2 = Self.hash(fi * 78.233 + 4.56)
            let r3 = Self.hash(fi * 37.719 + 7.89)
            return Flake(
                x: r1,
                y: r2,
                speed: 14 + r3 * 22,
                sway: 4 + r1 * 8,
                freq: 0.35 + r2 * 0.55,
                size: r3 > 0.72 ? 3 : 2,
                alpha: 0.20 + r3 * 0.42
            )
        }
    }

    private static func hash(_ value: Double) -> Double {
        let s = sin(value) * 43758.5453
        return s - floor(s)
    }

    var body: some View {
        ZStack {
            if warmGlow {
                RadialGradient(
                    colors: [AppTheme.accent.opacity(0.24), .clear],
                    center: UnitPoint(x: 0.85, y: 0.12),
                    startRadius: 10,
                    endRadius: 340
                )
                RadialGradient(
                    colors: [Rewind2026Theme.iceBlue.opacity(0.14), .clear],
                    center: UnitPoint(x: 0.15, y: 0.85),
                    startRadius: 10,
                    endRadius: 320
                )
            }

            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion)) { timeline in
                let elapsed = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, size in
                    guard size.width > 10, size.height > 10 else { return }
                    for flake in flakes {
                        let rawY = (flake.y * size.height + elapsed * flake.speed)
                            .truncatingRemainder(dividingBy: size.height)
                        let rawX = flake.x * size.width + sin(elapsed * flake.freq + flake.x * 6.28) * flake.sway
                        let px = floor(rawX / 2) * 2
                        let py = floor(rawY / 2) * 2
                        let rect = CGRect(x: px, y: py, width: flake.size, height: flake.size)
                        context.fill(Path(rect), with: .color(.white.opacity(flake.alpha)))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Top Instagram/Spotify-style segmented story progress bar.
struct RewindProgressBar: View {
    let count: Int
    let currentIndex: Int
    /// 0...1 progress of the active segment.
    let progress: Double

    var body: some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { idx in
                GeometryReader { geo in
                    let fillFraction: Double = {
                        if idx < currentIndex { return 1 }
                        if idx == currentIndex { return max(0, min(1, progress)) }
                        return 0
                    }()
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.24))
                        Capsule()
                            .fill(Color.white)
                            .frame(width: geo.size.width * fillFraction)
                    }
                }
                .frame(height: 3)
            }
        }
        .accessibilityElement(children: .ignore)
    }
}

/// Consistent uppercase eyebrow pill shared across Rewind slides.
struct RewindEyebrow: View {
    let text: String
    var tint: Color = Rewind2026Theme.iceBlue

    var body: some View {
        Text(text)
            .font(.inter(11, weight: .bold))
            .tracking(1.6)
            .foregroundStyle(tint)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(tint.opacity(0.14), in: Capsule())
            .overlay(Capsule().strokeBorder(tint.opacity(0.28), lineWidth: 1))
    }
}

/// Tactile frost card container for Rewind metrics and highlights.
struct RewindGlassCard<Content: View>: View {
    var cornerRadius: CGFloat = 20
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .background(Rewind2026Theme.frostSurface, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Rewind2026Theme.frostBorder, lineWidth: 1)
            )
    }
}
