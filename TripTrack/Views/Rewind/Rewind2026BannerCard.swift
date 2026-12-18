import SwiftUI

/// Seasonal Rewind 2026 entry card on the «Я» tab (Dec 15 – Jan 31).
///
/// Built in TripTrack's own Night Navy (`#0C1122`) material with the bespoke
/// Winter Highway pixel-art vignette so it reads as a true sibling to
/// `ProfileRoadScene` directly above it.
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
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("2026")
                        .font(.custom(Rewind2026Theme.pixelFontName, size: 10))
                        .foregroundStyle(Rewind2026Theme.nightAccent)

                    Text(titleText)
                        .font(.inter(18, weight: .bold))
                        .tracking(-0.3)
                        .foregroundStyle(Rewind2026Theme.navyInk)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Text(subtitleText)
                        .font(.inter(13.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(Rewind2026Theme.navyMuted)
                        .lineLimit(1)
                }
                .padding(.vertical, 16)
                .padding(.leading, 18)

                Spacer(minLength: 4)

                // Seamless pixel-art Winter Highway vignette on identical #0C1122 ground
                Image(Rewind2026Theme.Art.winterHighway)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFill()
                    .frame(width: 112, height: 102)
                    .clipped()
                    .padding(.trailing, 4)
            }
            .background(Rewind2026Theme.navyBg)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Rewind2026Theme.navyRule, lineWidth: 1)
            )
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityIdentifier("rewind_2026_banner")
    }
}

/// Permanent compact Rewind 2026 entry row inside «Статистика».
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
                Image(Rewind2026Theme.Art.winterHighway)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFill()
                    .frame(width: 46, height: 46)
                    .background(Rewind2026Theme.navyBg)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(isFinalized ? AppStrings.rewind2026TitleFinal(l) : AppStrings.rewind2026TitleLive(l))
                        .font(.inter(15.5, weight: .bold))
                        .foregroundStyle(c.text)
                    Text(AppStrings.rewind2026StatsRowSub(l))
                        .font(.inter(12.5, weight: .medium))
                        .foregroundStyle(c.textSecondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("rewind_2026_stats_row")
    }
}
