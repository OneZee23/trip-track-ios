import SwiftUI

struct Rewind2026BannerCard: View {
    struct Totals {
        var count = 0
        var metres = 0.0
    }

    let totals: Totals
    let onTap: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit

    var body: some View {
        let l = lang.language
        let surface = Rewind2026Theme.Surface.winter
        return Button {
            Haptics.tap()
            onTap()
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(
                        WinterSeason.isRewind2026Finalized()
                            ? AppStrings.rewind2026TitleFinal(l) : AppStrings.rewind2026TitleLive(l)
                    )
                    .font(.inter(20, weight: .black)).tracking(-0.5)
                    .lineLimit(2).minimumScaleFactor(0.8)
                    Text(subtitle)
                        .font(.inter(13, weight: .medium))
                        .foregroundStyle(surface.ink.opacity(0.84))
                        .lineLimit(2)
                    HStack(spacing: 5) {
                        Text(AppStrings.rewind2026BannerOpen(l))
                        Image(systemName: "arrow.right").font(.system(size: 12, weight: .bold))
                    }
                    .padding(.top, 3)
                    .font(.inter(14, weight: .bold))
                    .foregroundStyle(surface.accent)
                }
                .padding(.leading, 18)
                .padding(.vertical, 15)
                Spacer(minLength: 0)
                Image(Rewind2026Theme.Art.cover)
                    .resizable().scaledToFit().frame(width: 125)
                    .padding(.trailing, 9)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(surface.ink)
            .background(surface.background, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityIdentifier("rewind_2026_banner")
    }

    private var subtitle: String {
        let l = lang.language
        guard totals.count > 0 else { return AppStrings.rewind2026BannerSubZero(l) }
        let distance = Measure.distance(metres: totals.metres, unit: distanceUnit, lang: l)
        return "\(Rewind2026Theme.trips(totals.count, l)) · \(distance)"
    }
}

struct Rewind2026StatsRow: View {
    let isFinalized: Bool
    let onTap: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let l = lang.language
        return Button {
            Haptics.tap()
            onTap()
        } label: {
            HStack(spacing: 12) {
                Image(Rewind2026Theme.Art.cover)
                    .resizable().scaledToFit().frame(width: 61, height: 48)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(isFinalized ? AppStrings.rewind2026TitleFinal(l) : AppStrings.rewind2026TitleLive(l))
                        .font(.inter(16, weight: .bold)).foregroundStyle(c.text)
                    Text(AppStrings.rewind2026StatsRowSub(l))
                        .font(.inter(13, weight: .medium)).foregroundStyle(c.textSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityIdentifier("rewind_2026_stats_row")
    }
}
