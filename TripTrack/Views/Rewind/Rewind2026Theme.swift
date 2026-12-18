import SwiftUI

/// Visual tokens for TripTrack Rewind 2026 — built strictly from TripTrack's own
/// materials: Brand Night Navy (`#0C1122`, matching `empty_trips` & `empty_map`),
/// Archival Warm Paper (`#F4EFE6`), deep ink (`#1C1C21`), and ONE accent
/// (`AppTheme.accent` terracotta `#C2452B` / warm amber on night navy).
enum Rewind2026Theme {
    enum Surface {
        case nightNavy
        case warmPaper

        var background: Color {
            switch self {
            case .nightNavy: return Rewind2026Theme.navyBg
            case .warmPaper: return Rewind2026Theme.paperBg
            }
        }

        var ink: Color {
            switch self {
            case .nightNavy: return Rewind2026Theme.navyInk
            case .warmPaper: return Rewind2026Theme.paperInk
            }
        }

        var muted: Color {
            switch self {
            case .nightNavy: return Rewind2026Theme.navyMuted
            case .warmPaper: return Rewind2026Theme.paperMuted
            }
        }

        var rule: Color {
            switch self {
            case .nightNavy: return Rewind2026Theme.navyRule
            case .warmPaper: return Rewind2026Theme.paperRule
            }
        }

        var accent: Color {
            switch self {
            case .nightNavy: return Rewind2026Theme.nightAccent
            case .warmPaper: return AppTheme.accent
            }
        }

        var preferredScheme: ColorScheme {
            switch self {
            case .nightNavy: return .dark
            case .warmPaper: return .light
            }
        }
    }

    // MARK: - Night Navy (exact pixel match to TripTrack's 16-bit road illustrations)
    static let navyBg = Color(red: 12 / 255, green: 17 / 255, blue: 34 / 255)      // #0C1122
    static let navyElevated = Color(red: 21 / 255, green: 29 / 255, blue: 52 / 255) // #151D34
    static let navyInk = Color(red: 244 / 255, green: 239 / 255, blue: 230 / 255)  // #F4EFE6 warm white
    static let navyMuted = Color(red: 146 / 255, green: 158 / 255, blue: 180 / 255) // #929EB4 (≥ 5.8:1)
    static let navyRule = Color(red: 244 / 255, green: 239 / 255, blue: 230 / 255).opacity(0.12)
    static let nightAccent = Color(red: 240 / 255, green: 138 / 255, blue: 36 / 255) // #F08A24 warm amber

    // MARK: - Archival Warm Paper (TripTrack road journal)
    static let paperBg = Color(red: 244 / 255, green: 239 / 255, blue: 230 / 255)  // #F4EFE6
    static let paperElevated = Color(red: 251 / 255, green: 248 / 255, blue: 243 / 255) // #FBF8F3
    static let paperInk = Color(red: 28 / 255, green: 28 / 255, blue: 33 / 255)    // #1C1C21
    static let paperMuted = Color(red: 109 / 255, green: 105 / 255, blue: 97 / 255) // #6D6961 (≥ 5.1:1)
    static let paperRule = Color(red: 28 / 255, green: 28 / 255, blue: 33 / 255).opacity(0.12)

    static let pixelFontName = "PressStart2P-Regular"

    // MARK: - Asset Names
    enum Art {
        static let winterHighway = "Rewind2026/rewind_winter_highway"
        static let atlas2026 = "Rewind2026/rewind_2026_atlas"
        static let horizon2027 = "Rewind2026/rewind_2027_horizon"
        static let campfireRoad = "Rewind2026/rewind_campfire_road"

        static let planV1 = "Rewind2026/rewind_plan_v1"
        static let planOffline = "Rewind2026/rewind_plan_offline"
        static let planCarPlay = "Rewind2026/rewind_plan_carplay"
        static let planClubs = "Rewind2026/rewind_plan_clubs"
        static let planStats = "Rewind2026/rewind_plan_stats"
        static let planWeb = "Rewind2026/rewind_plan_web"
    }
}

/// Subtle single-pixel snow reserved ONLY for the Night Navy cover sky.
/// Crisp 2pt pixels on an integer grid; freezes cleanly under Reduce Motion.
struct RewindCoverSnow: View {
    var flakeCount: Int = 22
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

    init(flakeCount: Int = 22) {
        self.flakeCount = flakeCount
        self.flakes = (0..<flakeCount).map { i in
            let fi = Double(i)
            let r1 = Self.hash(fi * 12.9898 + 1.23)
            let r2 = Self.hash(fi * 78.233 + 4.56)
            let r3 = Self.hash(fi * 37.719 + 7.89)
            return Flake(
                x: r1,
                y: r2,
                speed: 10 + r3 * 16,
                sway: 3 + r1 * 5,
                freq: 0.30 + r2 * 0.45,
                size: r3 > 0.78 ? 3 : 2,
                alpha: 0.16 + r3 * 0.30
            )
        }
    }

    private static func hash(_ value: Double) -> Double {
        let s = sin(value) * 43758.5453
        return s - floor(s)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: reduceMotion)) { timeline in
            let elapsed = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                guard size.width > 10, size.height > 10 else { return }
                let skyHeight = size.height * 0.62
                for flake in flakes {
                    let rawY = (flake.y * skyHeight + elapsed * flake.speed)
                        .truncatingRemainder(dividingBy: skyHeight)
                    let rawX = flake.x * size.width + sin(elapsed * flake.freq + flake.x * 6.28) * flake.sway
                    let px = floor(rawX / 2) * 2
                    let py = floor(rawY / 2) * 2
                    let fade = max(0, 1 - (py / skyHeight) * 0.75)
                    let rect = CGRect(x: px, y: py, width: flake.size, height: flake.size)
                    context.fill(Path(rect), with: .color(Rewind2026Theme.navyInk.opacity(flake.alpha * fade)))
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Top segmented progress bar that adapts cleanly to both Night Navy and Warm Paper spreads.
struct RewindProgressBar: View {
    let count: Int
    let currentIndex: Int
    let progress: Double
    let surface: Rewind2026Theme.Surface

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<count, id: \.self) { idx in
                GeometryReader { geo in
                    let fillFraction: Double = {
                        if idx < currentIndex { return 1 }
                        if idx == currentIndex { return max(0, min(1, progress)) }
                        return 0
                    }()
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(surface.ink.opacity(0.16))
                        Capsule()
                            .fill(surface.ink.opacity(idx == currentIndex ? 0.92 : 0.70))
                            .frame(width: geo.size.width * fillFraction)
                    }
                }
                .frame(height: 2.5)
            }
        }
        .accessibilityElement(children: .ignore)
    }
}

/// Crisp 1pt editorial divider matching the active surface.
struct RewindRule: View {
    let surface: Rewind2026Theme.Surface

    var body: some View {
        Rectangle()
            .fill(surface.rule)
            .frame(height: 1)
    }
}
