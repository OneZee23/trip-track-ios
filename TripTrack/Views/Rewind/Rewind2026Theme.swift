import SwiftUI

extension EnvironmentValues {
    /// Still renders use the final frame of each animation, including the Atlas.
    @Entry var rewindStaticFrame: Bool = false
}

enum Rewind2026Theme {
    enum Surface {
        case nightNavy, winter, warmPaper, ice, peach, mint

        var isDark: Bool { self == .nightNavy || self == .winter }

        var background: Color {
            switch self {
            case .nightNavy: return Color(red: 0.05, green: 0.09, blue: 0.17)
            case .winter: return Color(red: 0.09, green: 0.19, blue: 0.35)
            case .warmPaper: return Color(red: 1, green: 0.982, blue: 0.95)
            case .ice: return Color(red: 0.91, green: 0.95, blue: 1)
            case .peach: return Color(red: 1, green: 0.925, blue: 0.83)
            case .mint: return Color(red: 0.89, green: 0.956, blue: 0.92)
            }
        }

        var ink: Color { isDark ? .white : Color(red: 0.08, green: 0.14, blue: 0.25) }
        var muted: Color { ink.opacity(0.74) }
        var rule: Color { ink.opacity(0.18) }
        var accent: Color { isDark ? Rewind2026Theme.amber : AppTheme.accent }
        var preferredScheme: ColorScheme { isDark ? .dark : .light }
    }

    static let amber = Color(red: 1, green: 0.69, blue: 0.25)
    static let pixelFontName = "PressStart2P-Regular"

    enum Art {
        static let cover = "Rewind2026/winter_drive"
        static let mountains = "Rewind2026/mountain_drive"
        static let letter = "Rewind2026/winter_letter"
        static let globe = "Rewind2026/world_drive"
        static let author = "Rewind2026/author"
    }

    static let date = LocalizedDateFormatter.templates("dMMMM")
    static let months = LocalizedDateFormatter.patterns("LLLL")

    static func trips(_ count: Int, _ language: LanguageManager.Language) -> String {
        "\(count.formatted(.number.locale(language.locale))) \(AppStrings.nounTrips(language, count))"
    }
}

struct RewindArtwork: View {
    let asset: String
    let surface: Rewind2026Theme.Surface
    var snow = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.rewindStaticFrame) private var staticFrame

    var body: some View {
        ZStack {
            if snow {
                TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion || staticFrame)) { timeline in
                    let time = reduceMotion || staticFrame ? 0 : timeline.date.timeIntervalSinceReferenceDate
                    Canvas { context, size in
                        guard size.height > 1 else { return }
                        for index in 1...34 {
                            let t = Double(index)
                            let x = size.width * (0.5 + 0.47 * sin(t * 1.7)) + 4 * sin(time * 0.6 + t)
                            let y = (t * 91 + time * (7 + Double(index % 8))).truncatingRemainder(
                                dividingBy: size.height)
                            let radius = CGFloat(1 + index % 3) * 0.82
                            let rect = CGRect(x: x, y: y, width: radius * 2, height: radius * 2)
                            let alpha = sin(.pi * y / size.height) * (surface.isDark ? 0.72 : 0.3)
                            context.fill(Path(ellipseIn: rect), with: .color(surface.ink.opacity(alpha)))
                        }
                    }
                }
                ForEach(0..<4, id: \.self) { index in
                    GeometryReader { geo in
                        let x = [0.10, 0.84, 0.24, 0.94][index]
                        let y = [0.30, 0.11, 0.06, 0.42][index]
                        Image(systemName: index.isMultiple(of: 2) ? "snowflake" : "sparkle")
                            .font(.system(size: index < 2 ? 21 : 13, weight: .bold))
                            .foregroundStyle(
                                index.isMultiple(of: 2)
                                    ? Color(red: 0.50, green: 0.71, blue: 0.96) : Rewind2026Theme.amber
                            )
                            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -16 : 9))
                            .position(x: geo.size.width * x, y: geo.size.height * y)
                    }
                }
            }
            Image(asset)
                .resizable()
                .scaledToFit()
                .padding(.top, snow ? 10 : 0)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// The illustration shrinks first. Long translations can still scroll on a small phone.
struct RewindPage<Hero: View, Copy: View>: View {
    let surface: Rewind2026Theme.Surface
    var heroHeight: CGFloat = 0.43
    @ViewBuilder let hero: () -> Hero
    @ViewBuilder let copy: () -> Copy

    var body: some View {
        GeometryReader { geo in
            let height = min(geo.size.height * heroHeight, geo.size.width * 0.88)
            ViewThatFits(in: .vertical) {
                layout(height: height)
                layout(height: height * 0.64)
                layout(height: height * 0.52, compact: true)
                ScrollView { layout(height: height * 0.64, compact: true) }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(surface.ink)
        .multilineTextAlignment(.center)
    }

    private func layout(height: CGFloat, compact: Bool = false) -> some View {
        VStack(spacing: compact ? 10 : (height > 150 ? 26 : 16)) {
            hero().frame(height: height)
            VStack(spacing: compact ? 7 : 13, content: copy)
                .padding(.horizontal, compact ? 16 : 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 3 : 8)
        .fixedSize(horizontal: false, vertical: true)
    }
}

extension Text {
    func rewindTitle(_ size: CGFloat = 40) -> some View {
        font(.inter(size, weight: .black))
            .tracking(-size * 0.038)
            .lineLimit(2)
            .minimumScaleFactor(0.66)
    }

    func rewindBody() -> some View {
        font(.interScaled(17, weight: .medium))
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
    }
}
