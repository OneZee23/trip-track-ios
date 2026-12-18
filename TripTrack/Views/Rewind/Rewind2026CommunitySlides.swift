import SwiftUI

// MARK: - Slide 6: Printed Thank-You Postcard & Verified Community 2026 (Warm Paper)

struct Rewind2026ThanksSlide: View {
    let summary: Rewind2026Summary
    var animateEntrance: Bool = true

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var isVisible: Bool { !animateEntrance || reduceMotion || appeared }

    private var formattedFirstDate: String? {
        guard let date = summary.firstTripDate else { return nil }
        let df = DateFormatter()
        df.locale = lang.language.locale
        df.dateStyle = .medium
        df.timeStyle = .none
        // Russian medium dates end with "г." — trim trailing "." so the sentence template never produces "г.."
        return df.string(from: date).trimmingCharacters(in: CharacterSet(charactersIn: "."))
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

        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 24)

            // Postcard header: direct greeting on left + pixel-art postage stamp on right
            HStack(alignment: .top, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(AppStrings.rewind2026ThanksEyebrow(l))
                        .font(.inter(13.5, weight: .semibold))
                        .foregroundStyle(Rewind2026Theme.paperMuted)

                    Text(
                        summary.displayName.map { AppStrings.rewind2026ThanksTitlePersonal(l, name: $0) }
                            ?? AppStrings.rewind2026ThanksTitleGeneric(l)
                    )
                    .font(.inter(32, weight: .black))
                    .tracking(-0.9)
                    .foregroundStyle(Rewind2026Theme.paperInk)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                Color.clear
                    .frame(width: 82, height: 82)
                    .overlay {
                        Image(Rewind2026Theme.Art.campfireRoad)
                            .resizable()
                            .interpolation(.none)
                            .scaledToFill()
                    }
                    .background(Rewind2026Theme.navyBg)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Rewind2026Theme.paperRule, lineWidth: 1)
                    )
            }
            .padding(.bottom, 18)

            // Personal, direct thank-you letter
            Text(
                formattedFirstDate.map { AppStrings.rewind2026ThanksBodyWithDate(l, date: $0) }
                    ?? AppStrings.rewind2026ThanksBodyGeneric(l)
            )
            .font(.inter(16, weight: .regular))
            .foregroundStyle(Rewind2026Theme.paperInk.opacity(0.86))
            .lineSpacing(4.5)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 12)

            Text("— TripTrack")
                .font(.inter(14, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
                .padding(.bottom, 26)

            RewindRule(surface: .warmPaper)
                .padding(.bottom, 22)

            // Pure Swiss Community Odometer directly on paper (zero glass boxes)
            VStack(alignment: .leading, spacing: 14) {
                Text(AppStrings.rewind2026CommunityHeading(l))
                    .font(.inter(13.5, weight: .semibold))
                    .foregroundStyle(Rewind2026Theme.paperMuted)

                VStack(alignment: .leading, spacing: 4) {
                    Text("\(communityDist)+")
                        .font(.inter(38, weight: .black).monospacedDigit())
                        .tracking(-1.2)
                        .foregroundStyle(Rewind2026Theme.paperInk)
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)

                    Text(AppStrings.rewind2026CommunityEarth(l, laps: formattedEarthLaps))
                        .font(.inter(14.5, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                }

                HStack(alignment: .top, spacing: 0) {
                    communityColumn(
                        value: "\(Rewind2026CommunityStats.syncedTrips.formatted())+",
                        label: AppStrings.rewind2026StatTrips(l)
                    )
                    Rectangle()
                        .fill(Rewind2026Theme.paperRule)
                        .frame(width: 1, height: 38)
                        .padding(.horizontal, 16)
                    if let countries = Rewind2026CommunityStats.verifiedCountriesCount {
                        communityColumn(
                            value: "\(countries)",
                            label: AppStrings.rewind2026CountriesCount(l)
                        )
                    } else {
                        communityColumn(
                            value: "\(Rewind2026CommunityStats.distinctRegions)",
                            label: AppStrings.rewind2026RegionsCount(l)
                        )
                    }
                }
                .padding(.top, 4)

                Text(AppStrings.rewind2026CommunityFootnote(l))
                    .font(.inter(12.5, weight: .medium))
                    .foregroundStyle(Rewind2026Theme.paperMuted)
            }

            Spacer(minLength: 28)
        }
        .padding(.horizontal, 24)
        .opacity(isVisible ? 1 : 0)
        .offset(y: isVisible ? 0 : 8)
        .onAppear {
            guard animateEntrance, !reduceMotion else { appeared = true; return }
            withAnimation(.spring(response: 0.44, dampingFraction: 0.88)) { appeared = true }
        }
    }

    private func communityColumn(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.inter(24, weight: .black).monospacedDigit())
                .tracking(-0.5)
                .foregroundStyle(Rewind2026Theme.paperInk)
            Text(label)
                .font(.inter(12.5, weight: .medium))
                .foregroundStyle(Rewind2026Theme.paperMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Slide 7: 2027 Road Map with Custom Engraving Icons (Warm Paper)

struct Rewind2026Plans2027Slide: View {
    var animateEntrance: Bool = true

    @EnvironmentObject private var lang: LanguageManager
    @ObservedObject private var plusAccess = PlusAccess.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var isVisible: Bool { !animateEntrance || reduceMotion || appeared }

    private struct PlanItem: Identifiable {
        let id: String
        let iconAsset: String
        let isLead: Bool
        let title: String
    }

    private func items(_ l: LanguageManager.Language) -> [PlanItem] {
        let proOrWebTitle = plusAccess.storefrontHidesPlus
            ? AppStrings.rewind2026PlanWebOnly(l)
            : AppStrings.rewind2026PlanProWeb(l)
        return [
            PlanItem(id: "v1", iconAsset: Rewind2026Theme.Art.planV1, isLead: true, title: AppStrings.rewind2026PlanRelease100(l)),
            PlanItem(id: "offline", iconAsset: Rewind2026Theme.Art.planOffline, isLead: false, title: AppStrings.rewind2026PlanOfflineMaps(l)),
            PlanItem(id: "carplay", iconAsset: Rewind2026Theme.Art.planCarPlay, isLead: false, title: AppStrings.rewind2026PlanCarPlay(l)),
            PlanItem(id: "clubs", iconAsset: Rewind2026Theme.Art.planClubs, isLead: false, title: AppStrings.rewind2026PlanClubs(l)),
            PlanItem(id: "analytics", iconAsset: Rewind2026Theme.Art.planStats, isLead: false, title: AppStrings.rewind2026PlanAnalytics(l)),
            PlanItem(id: "web", iconAsset: Rewind2026Theme.Art.planWeb, isLead: false, title: proOrWebTitle),
        ]
    }

    var body: some View {
        let l = lang.language

        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 18)

            // Scenic pixel-art 2027 mountain-pass window — edge-to-edge full bleed
            ZStack(alignment: .bottomLeading) {
                Color.clear
                    .frame(height: 142)
                    .overlay {
                        Image(Rewind2026Theme.Art.horizon2027)
                            .resizable()
                            .interpolation(.none)
                            .scaledToFill()
                    }
                    .background(Rewind2026Theme.navyBg)
                    .clipped()

                LinearGradient(
                    colors: [.clear, Rewind2026Theme.navyBg.opacity(0.82)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                Text("2027")
                    .font(.custom(Rewind2026Theme.pixelFontName, size: 13))
                    .foregroundStyle(Rewind2026Theme.nightAccent)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
            }
            .frame(height: 142)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Rewind2026Theme.paperRule, lineWidth: 1)
            )
            .padding(.bottom, 18)

            Text(AppStrings.rewind2026PlansTitle(l))
                .font(.inter(28, weight: .black))
                .tracking(-0.7)
                .foregroundStyle(Rewind2026Theme.paperInk)
                .padding(.bottom, 14)

            // 6 ruled Swiss rows with bespoke 24×24 engraving SVG icons — zero colored squircles
            VStack(spacing: 0) {
                ForEach(Array(items(l).enumerated()), id: \.element.id) { idx, item in
                    RewindRule(surface: .warmPaper)

                    HStack(spacing: 14) {
                        Image(item.iconAsset)
                            .renderingMode(.template)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 22, height: 22)
                            .foregroundStyle(item.isLead ? AppTheme.accent : Rewind2026Theme.paperInk)

                        Text(item.title)
                            .font(.inter(15, weight: item.isLead ? .bold : .semibold))
                            .foregroundStyle(Rewind2026Theme.paperInk)
                            .fixedSize(horizontal: false, vertical: true)

                        Spacer(minLength: 0)
                    }
                    .padding(.vertical, 12)
                    .opacity(isVisible ? 1 : 0)
                    .offset(y: isVisible ? 0 : 6)
                    .animation(
                        animateEntrance && !reduceMotion
                            ? .spring(response: 0.40, dampingFraction: 0.88).delay(Double(idx) * 0.04)
                            : nil,
                        value: isVisible
                    )
                }
                RewindRule(surface: .warmPaper)
            }

            Text(AppStrings.rewind2026PlansMore(l))
                .font(.inter(13.5, weight: .medium))
                .foregroundStyle(Rewind2026Theme.paperMuted)
                .padding(.top, 14)

            Spacer(minLength: 20)
        }
        .padding(.horizontal, 24)
        .onAppear {
            appeared = true
        }
    }
}
