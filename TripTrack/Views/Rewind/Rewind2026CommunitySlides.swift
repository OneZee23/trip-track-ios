import SwiftUI

struct Rewind2026CommunitySlide: View {
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var unit

    var body: some View {
        let l = lang.language
        let stats = Rewind2026CommunityStats.self
        let distance = Measure.distance(metres: stats.totalDistanceMetres, unit: unit, lang: l)
        let laps = stats.earthLaps.formatted(.number.precision(.fractionLength(1)).locale(l.locale))
        RewindPage(surface: .mint, heroHeight: 0.40) {
            RewindArtwork(asset: Rewind2026Theme.Art.globe, surface: .mint)
                .padding(.horizontal, 28)
        } copy: {
            Text(AppStrings.rewind2026CommunityHeading(l)).font(.inter(18, weight: .bold))
            Text(distance).rewindTitle(45).foregroundStyle(AppTheme.accent)
            Text(AppStrings.rewind2026CommunityEarth(l, laps: laps)).rewindBody()
            Text(
                AppStrings.rewindCommunitySnapshot(
                    l, people: stats.communityAccounts,
                    trips: stats.syncedTrips, regions: stats.distinctRegions)
            )
            .rewindBody()
        }
    }
}

struct Rewind2026Plans2027Slide: View {
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.openURL) private var openURL
    @ObservedObject private var plusAccess = PlusAccess.shared
    @State private var showPlans = false
    @State private var showEmail = false

    var body: some View {
        let l = lang.language
        RewindPage(surface: .winter, heroHeight: 0.38) {
            RewindArtwork(asset: Rewind2026Theme.Art.mountains, surface: .winter, snow: false)
                .padding(.horizontal, 24)
        } copy: {
            Text(AppStrings.rewind2026PlansTitle(l)).rewindTitle(36)
            Text(AppStrings.rewindPlansBody(l)).rewindBody()
            Button {
                showPlans = true
            } label: {
                Label(AppStrings.rewindMorePlans(l), systemImage: "list.bullet")
                    .font(.inter(16, weight: .bold)).frame(minHeight: 44)
                    .foregroundStyle(Rewind2026Theme.amber)
            }
            .buttonStyle(PressableCardStyle())
            .accessibilityIdentifier("rewind_plans")
        }
        .sheet(isPresented: $showPlans) { plans(l) }
    }

    private func plans(_ l: LanguageManager.Language) -> some View {
        let items = [
            ("v1", AppStrings.rewind2026PlanRelease100(l)),
            ("offline", AppStrings.rewind2026PlanOfflineMaps(l)),
            ("carplay", AppStrings.rewind2026PlanCarPlay(l)),
            ("clubs", AppStrings.rewind2026PlanClubs(l)),
            ("stats", AppStrings.rewind2026PlanAnalytics(l)),
            (
                "web",
                plusAccess.storefrontHidesPlus
                    ? AppStrings.rewind2026PlanWebOnly(l) : AppStrings.rewind2026PlanProWeb(l)
            ),
        ]
        return ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text(AppStrings.rewind2026PlansTitle(l)).rewindTitle(27)
                    Spacer()
                    Button {
                        showPlans = false
                    } label: {
                        Image(systemName: "xmark").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(AppStrings.close(l))
                    .accessibilityIdentifier("rewind_close_plans")
                }
                ForEach(items, id: \.0) { item in
                    HStack(spacing: 15) {
                        Image("Rewind2026/rewind_plan_\(item.0)")
                            .renderingMode(.template).resizable().scaledToFit()
                            .frame(width: 25, height: 25).foregroundStyle(AppTheme.accent)
                            .accessibilityHidden(true)
                        Text(item.1).rewindBody()
                    }
                }
                Divider()
                Text(AppStrings.rewind2026PlansMore(l)).rewindBody()
                Button {
                    guard let url = URL(string: "mailto:\(SettingsScreen.authorEmail)") else { return }
                    openURL(url) { accepted in showEmail = !accepted }
                } label: {
                    Label(AppStrings.writeAuthor(l), systemImage: "envelope")
                        .font(.inter(17, weight: .bold)).foregroundStyle(AppTheme.accent)
                        .frame(minHeight: 44)
                }
                if showEmail { Text(verbatim: SettingsScreen.authorEmail).textSelection(.enabled) }
            }
            .padding(24)
        }
        .foregroundStyle(Rewind2026Theme.Surface.warmPaper.ink)
        .background(Rewind2026Theme.Surface.warmPaper.background.ignoresSafeArea())
        .preferredColorScheme(.light)
        .presentationDragIndicator(.visible)
    }
}

struct Rewind2026ThanksSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager

    var body: some View {
        let l = lang.language
        RewindPage(surface: .ice, heroHeight: 0.33) {
            RewindArtwork(asset: Rewind2026Theme.Art.letter, surface: .ice)
                .frame(maxWidth: 285)
        } copy: {
            Text(
                summary.displayName.map { AppStrings.rewind2026ThanksTitlePersonal(l, name: $0) }
                    ?? AppStrings.rewind2026HappyNewYear(l)
            )
            .rewindTitle(35)
            .foregroundStyle(AppTheme.accent)
            Text(summary.tripCount > 0 ? AppStrings.rewindLetter(l) : AppStrings.rewind2026ThanksBodyGeneric(l))
                .rewindBody()
            Text(AppStrings.rewindWish(l)).rewindBody()
            HStack(spacing: 10) {
                Image(Rewind2026Theme.Art.author)
                    .resizable().scaledToFill().frame(width: 39, height: 39)
                    .clipShape(Circle()).accessibilityHidden(true)
                Text(AppStrings.rewind2026ThanksSignature(l)).font(.inter(14, weight: .semibold))
            }
            .padding(.top, 6)
        }
    }
}
