import SwiftUI

// MARK: - Slide 6: Heartfelt Personal Thank-You & Verified Community 2026 Totals

struct Rewind2026ThanksSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @State private var appeared = false

    private var formattedFirstDate: String? {
        guard let date = summary.firstTripDate else { return nil }
        let df = DateFormatter()
        df.locale = lang.language.locale
        df.dateStyle = .medium
        df.timeStyle = .none
        return df.string(from: date)
    }

    private var formattedEarthLaps: String {
        let nf = NumberFormatter()
        nf.locale = lang.language.locale
        nf.minimumFractionDigits = 1
        nf.maximumFractionDigits = 1
        return nf.string(from: NSNumber(value: Rewind2026CommunityStats.earthLaps)) ?? "2.6"
    }

    var body: some View {
        let l = lang.language
        let communityDist = Measure.distance(
            metres: Rewind2026CommunityStats.totalDistanceMetres,
            unit: distanceUnit,
            lang: l
        )

        VStack(alignment: .leading, spacing: 18) {
            Spacer(minLength: 10)

            RewindEyebrow(text: AppStrings.rewind2026ThanksEyebrow(l), tint: AppTheme.accent)

            Text(
                summary.displayName.map { AppStrings.rewind2026ThanksTitlePersonal(l, name: $0) }
                    ?? AppStrings.rewind2026ThanksTitleGeneric(l)
            )
            .font(.inter(30, weight: .black))
            .foregroundStyle(.white)
            .fixedSize(horizontal: false, vertical: true)

            Text(
                formattedFirstDate.map { AppStrings.rewind2026ThanksBodyWithDate(l, date: $0) }
                    ?? AppStrings.rewind2026ThanksBodyGeneric(l)
            )
            .font(.inter(15, weight: .medium))
            .foregroundStyle(.white.opacity(0.84))
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)

            // Verified community snapshot card
            RewindGlassCard(cornerRadius: 20, padding: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(AppStrings.rewind2026CommunityHeading(l))
                        .font(.inter(12, weight: .bold))
                        .foregroundStyle(Rewind2026Theme.iceBlue)

                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(communityDist)+")
                            .font(.inter(28, weight: .black).monospacedDigit())
                            .foregroundStyle(.white)
                        Text(AppStrings.rewind2026CommunityEarth(l, laps: formattedEarthLaps))
                            .font(.inter(13, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                    }

                    HStack(spacing: 12) {
                        communityMetric(
                            value: "\(Rewind2026CommunityStats.syncedTrips.formatted())+",
                            label: AppStrings.rewind2026StatTrips(l)
                        )
                        if let countries = Rewind2026CommunityStats.verifiedCountriesCount {
                            communityMetric(
                                value: "\(countries)",
                                label: AppStrings.rewind2026CountriesCount(l)
                            )
                        } else {
                            communityMetric(
                                value: "\(Rewind2026CommunityStats.distinctRegions)",
                                label: AppStrings.rewind2026RegionsCount(l)
                            )
                        }
                    }

                    Text(AppStrings.rewind2026CommunityFootnote(l))
                        .font(.inter(11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }

            Spacer(minLength: 20)
        }
        .padding(.horizontal, 24)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.85)) { appeared = true }
        }
    }

    private func communityMetric(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.inter(20, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
            Text(label)
                .font(.inter(12, weight: .medium))
                .foregroundStyle(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Slide 7: 2027 Roadmap

struct Rewind2026Plans2027Slide: View {
    @EnvironmentObject private var lang: LanguageManager
    @ObservedObject private var plusAccess = PlusAccess.shared
    @State private var appeared = false

    private struct PlanItem: Identifiable {
        let id: String
        let icon: String
        let tint: Color
        let title: String
    }

    private func items(_ l: LanguageManager.Language) -> [PlanItem] {
        let proOrWebTitle = plusAccess.storefrontHidesPlus
            ? AppStrings.rewind2026PlanWebOnly(l)
            : AppStrings.rewind2026PlanProWeb(l)
        return [
            PlanItem(id: "v1", icon: "flag.checkered", tint: AppTheme.accent, title: AppStrings.rewind2026PlanRelease100(l)),
            PlanItem(id: "offline", icon: "map.fill", tint: Rewind2026Theme.iceBlue, title: AppStrings.rewind2026PlanOfflineMaps(l)),
            PlanItem(id: "carplay", icon: "car.fill", tint: AppTheme.green, title: AppStrings.rewind2026PlanCarPlay(l)),
            PlanItem(id: "clubs", icon: "person.3.fill", tint: Rewind2026Theme.goldAccent, title: AppStrings.rewind2026PlanClubs(l)),
            PlanItem(id: "analytics", icon: "chart.bar.xaxis", tint: Color(red: 192/255, green: 148/255, blue: 255/255), title: AppStrings.rewind2026PlanAnalytics(l)),
            PlanItem(id: "web", icon: "globe", tint: Rewind2026Theme.iceBlue, title: proOrWebTitle),
        ]
    }

    var body: some View {
        let l = lang.language

        VStack(alignment: .leading, spacing: 14) {
            Spacer(minLength: 8)

            RewindEyebrow(text: AppStrings.rewind2026PlansEyebrow(l), tint: Rewind2026Theme.iceBlue)

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(AppStrings.rewind2026PlansTitle(l))
                    .font(.inter(28, weight: .black))
                    .foregroundStyle(.white)
            }

            VStack(spacing: 8) {
                ForEach(Array(items(l).enumerated()), id: \.element.id) { idx, item in
                    HStack(spacing: 12) {
                        Image(systemName: item.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(item.tint)
                            .frame(width: 32, height: 32)
                            .background(item.tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Text(item.title)
                            .font(.inter(14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.94))
                            .fixedSize(horizontal: false, vertical: true)

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Rewind2026Theme.frostSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Rewind2026Theme.frostBorder, lineWidth: 1)
                    )
                    .opacity(appeared ? 1 : 0)
                    .offset(x: appeared ? 0 : 12)
                    .animation(.spring(response: 0.45, dampingFraction: 0.85).delay(Double(idx) * 0.05), value: appeared)
                }
            }

            Text(AppStrings.rewind2026PlansMore(l))
                .font(.inter(13.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.68))
                .padding(.top, 2)

            Spacer(minLength: 20)
        }
        .padding(.horizontal, 24)
        .onAppear { appeared = true }
    }
}
