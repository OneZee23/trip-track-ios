import SwiftUI

/// Prominent New Year / Rewind 2026 entry card on the «Я» tab (Dec 15 – Jan 31).
///
/// Standalone nominal `View` (never a helper method on `ProfileView`) to keep
/// SwiftUI type-checking fast and isolated.
struct Rewind2026BannerCard: View {
    let summary: Rewind2026Summary
    let onTap: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit

    private var titleText: String {
        summary.isFinalized
            ? AppStrings.rewind2026TitleFinal(lang.language)
            : AppStrings.rewind2026TitleLive(lang.language)
    }

    private var subtitleText: String {
        let l = lang.language
        guard summary.tripCount > 0 else {
            return AppStrings.rewind2026BannerSubZero(l)
        }
        let dist = Measure.distance(metres: summary.totalMetres, unit: distanceUnit, lang: l)
        let tripsLabel = "\(summary.tripCount) \(AppStrings.tripsGenitive(l, count: summary.tripCount))"
        return "\(dist) · \(tripsLabel)"
    }

    var body: some View {
        Button {
            Haptics.tap()
            onTap()
        } label: {
            ZStack(alignment: .trailing) {
                // Midnight snowy gradient backdrop
                LinearGradient(
                    colors: [
                        Color(red: 14/255, green: 21/255, blue: 39/255),
                        Color(red: 28/255, green: 34/255, blue: 58/255),
                        Color(red: 46/255, green: 28/255, blue: 34/255),
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                // Subtle pixel snowflakes painted directly on the card
                Canvas { context, size in
                    let points: [(Double, Double, CGFloat, Double)] = [
                        (0.14, 0.22, 2, 0.35), (0.32, 0.16, 3, 0.45),
                        (0.56, 0.26, 2, 0.30), (0.72, 0.18, 2, 0.50),
                        (0.84, 0.30, 3, 0.40), (0.91, 0.68, 2, 0.32),
                        (0.65, 0.78, 2, 0.28), (0.24, 0.80, 2, 0.22),
                    ]
                    for (rx, ry, s, a) in points {
                        let rect = CGRect(x: floor(size.width * rx), y: floor(size.height * ry), width: s, height: s)
                        context.fill(Path(rect), with: .color(.white.opacity(a)))
                    }
                }
                .allowsHitTesting(false)

                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text("2026")
                                .font(.custom(Rewind2026Theme.pixelFontName, size: 10))
                                .foregroundStyle(AppTheme.accent)
                            Text("·")
                                .font(.inter(11, weight: .bold))
                                .foregroundStyle(.white.opacity(0.4))
                            Text(AppStrings.rewind2026BannerEyebrow(lang.language))
                                .font(.inter(10.5, weight: .bold))
                                .tracking(1.1)
                                .foregroundStyle(Rewind2026Theme.iceBlue)
                        }

                        Text(titleText)
                            .font(.inter(18, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text(subtitleText)
                            .font(.inter(13, weight: .medium).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.76))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    HStack(spacing: 4) {
                        Text(AppStrings.rewind2026BannerOpen(lang.language))
                            .font(.inter(12.5, weight: .bold))
                        Image(systemName: "play.fill")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(AppTheme.accent, in: Capsule())
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.16), radius: 12, y: 4)
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityIdentifier("rewind_2026_banner")
    }
}

/// Compact permanent Rewind 2026 entry row inside «Статистика».
struct Rewind2026StatsRow: View {
    let isFinalized: Bool
    let onTap: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let l = lang.language

        Button {
            Haptics.tap()
            onTap()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Rewind2026Theme.midnightTop, Color(red: 44/255, green: 30/255, blue: 42/255)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 42, height: 42)
                    Text("26")
                        .font(.custom(Rewind2026Theme.pixelFontName, size: 12))
                        .foregroundStyle(AppTheme.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(isFinalized ? AppStrings.rewind2026TitleFinal(l) : AppStrings.rewind2026TitleLive(l))
                        .font(.inter(15, weight: .semibold))
                        .foregroundStyle(c.text)
                    Text(AppStrings.rewind2026StatsRowSub(l))
                        .font(.inter(12.5))
                        .foregroundStyle(c.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
            }
            .padding(12)
            .surfaceCard(cornerRadius: 16)
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityIdentifier("stats_rewind_2026_row")
    }
}
