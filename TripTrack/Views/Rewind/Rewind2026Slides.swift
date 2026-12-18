import SwiftUI

struct Rewind2026CoverSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager

    var body: some View {
        let l = lang.language
        RewindPage(surface: .winter, heroHeight: 0.45) {
            RewindArtwork(asset: Rewind2026Theme.Art.cover, surface: .winter)
                .padding(.horizontal, 18)
        } copy: {
            Text(summary.tripCount == 0 ? AppStrings.rewind2026TitleFinal(l) : AppStrings.rewind2026CoverHelloAnon(l))
                .rewindTitle(50)
            if let first = summary.firstTripDate {
                let date = Rewind2026Theme.date[l]?.string(from: first) ?? ProfileDateFormat.dayMonth(first, lang: l)
                Text(AppStrings.rewindFirstDrive(l, date: date)).rewindBody()
            } else {
                Text(AppStrings.rewind2026CoverSubZero(l)).rewindBody()
            }
        }
    }
}

struct Rewind2026NumbersSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var unit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.rewindStaticFrame) private var staticFrame
    @State private var selected: Int?
    @State private var appeared = false

    private var current: Int { selected ?? summary.bestMonthIndex ?? 0 }

    var body: some View {
        let l = lang.language
        let distance = Measure.distance(metres: summary.totalMetres, unit: unit, lang: l)
        let duration = Trip.formattedTimeHuman(summary.totalDurationSeconds, lang: l)
        RewindPage(surface: .warmPaper, heroHeight: 0.40) {
            if summary.monthlyTripCounts.filter({ $0 > 0 }).count > 1 {
                chart(l)
            } else {
                RewindArtwork(asset: Rewind2026Theme.Art.mountains, surface: .warmPaper).padding(.horizontal, 36)
            }
        } copy: {
            Text(AppStrings.rewind2026NumbersEyebrow(l)).font(.inter(18, weight: .bold))
            Text(distance).rewindTitle(53).foregroundStyle(AppTheme.accent)
            Text("\(Rewind2026Theme.trips(summary.tripCount, l)) · \(duration)").rewindBody()
            if summary.longestStreakDays > 1 {
                Text(AppStrings.rewindStreak(l, days: AppStrings.streakDaysInARow(l, n: summary.longestStreakDays)))
                    .rewindBody()
            }
        }
    }

    private func chart(_ l: LanguageManager.Language) -> some View {
        let months = Rewind2026Theme.months[l]?.standaloneMonthSymbols ?? []
        let labels = Rewind2026Theme.months[l]?.veryShortStandaloneMonthSymbols ?? []
        let peak = max(summary.monthlyMetres.max() ?? 0, 1)
        let name = months.indices.contains(current) ? months[current].capitalized(with: l.locale) : ""
        let distance = Measure.distance(metres: summary.monthlyMetres[current], unit: unit, lang: l)
        return VStack(spacing: 6) {
            Text("\(name) · \(distance)")
                .font(.inter(16, weight: .bold)).foregroundStyle(AppTheme.accent)
                .contentTransition(.numericText())
            GeometryReader { geo in
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(0..<12, id: \.self) { idx in
                        let value = summary.monthlyMetres[idx]
                        let barHeight = (geo.size.height - 50) * CGFloat(value / peak)
                        let active = idx == current
                        VStack(spacing: 7) {
                            Spacer(minLength: 0)
                            if idx == summary.bestMonthIndex {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 17))
                                    .foregroundStyle(Rewind2026Theme.amber)
                                    .accessibilityHidden(true)
                            }
                            UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 8)
                                .fill(active ? AppTheme.accent : AppTheme.accent.opacity(0.29))
                                .frame(height: reduceMotion || staticFrame || appeared ? max(2, barHeight) : 2)
                                .padding(.horizontal, 3)
                            Text(labels.indices.contains(idx) ? labels[idx] : "")
                                .font(.inter(12, weight: .bold))
                                .foregroundStyle(active ? AppTheme.accent : Rewind2026Theme.Surface.warmPaper.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(months.indices.contains(idx) ? months[idx] : "")
                        .accessibilityValue(Measure.distance(metres: value, unit: unit, lang: l))
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { point in
                    let month = min(11, max(0, Int(point.x * 12 / max(1, geo.size.width))))
                    if month != current { Haptics.selection() }
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { selected = month }
                }
            }
        }
        .padding(.horizontal, 20)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(duration: 0.54, bounce: 0.13)) { appeared = true }
        }
    }
}

struct Rewind2026AtlasSlide: View {
    let summary: Rewind2026Summary
    @State private var showTimelapse = false
    @EnvironmentObject private var lang: LanguageManager

    var body: some View {
        let l = lang.language
        RewindPage(surface: .nightNavy, heroHeight: 0.58) {
            Rewind2026AtlasCanvas(routes: summary.routes, surface: .nightNavy, language: l, animate: true)
        } copy: {
            Text(AppStrings.rewind2026MapTitle(l)).rewindTitle(36)
            if !geography.isEmpty { Text(geography).rewindBody() }
            Button {
                showTimelapse = true
            } label: {
                Label(AppStrings.rewind2026TimelapseCTA(l), systemImage: "play.fill")
                    .font(.inter(16, weight: .bold))
                    .frame(minHeight: 44)
                    .padding(.horizontal, 20)
                    .background(Color.white.opacity(0.12), in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableCardStyle())
            .accessibilityIdentifier("rewind_2026_timelapse_button")
            Text(AppStrings.rewind2026TimelapseNote(l))
                .font(.inter(13, weight: .medium))
                .foregroundStyle(Rewind2026Theme.Surface.nightNavy.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fullScreenCover(isPresented: $showTimelapse) {
            AtlasTimelapseView(
                timelineTrips: summary.routes.map(\.timeline), appearance: AtlasMapAppearance.saved,
                captionTag: "2026", endCardLine: AppStrings.rewind2026PosterTitle(lang.language)
            )
            .environmentObject(lang)
        }
    }

    private var geography: String {
        let l = lang.language
        var facts: [String] = []
        if summary.uniqueRegions > 0 {
            facts.append("\(summary.uniqueRegions) \(AppStrings.nounRegions(l, summary.uniqueRegions))")
        }
        if summary.uniqueCountries > 0 {
            facts.append("\(summary.uniqueCountries) \(AppStrings.rewindCountryNoun(l, summary.uniqueCountries))")
        }
        return facts.joined(separator: " · ")
    }
}

struct Rewind2026HighlightSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var unit
    @State private var photo: UIImage?

    var body: some View {
        if let longest = summary.longestTrip {
            let l = lang.language
            let date = Rewind2026Theme.date[l]?.string(from: longest.startDate) ?? ""
            let roads = summary.routes.filter { $0.id == longest.id }
            RewindPage(surface: .peach, heroHeight: 0.46) {
                if let photo {
                    Color.clear.overlay {
                        Image(uiImage: photo).resizable().scaledToFill()
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal, 25)
                } else if !roads.isEmpty {
                    Rewind2026AtlasCanvas(routes: roads, surface: .peach, language: l, animate: true)
                } else {
                    RewindArtwork(asset: Rewind2026Theme.Art.mountains, surface: .peach).padding(.horizontal, 25)
                }
            } copy: {
                Text(AppStrings.rewind2026LongestTripLabel(l)).font(.inter(17, weight: .bold))
                Text(longest.title ?? RegionDisplay.localized(longest.region, language: l) ?? date)
                    .rewindTitle(35)
                let distance = Measure.distance(metres: longest.metres, unit: unit, lang: l)
                let time = Trip.formattedTimeHuman(longest.durationSeconds, lang: l)
                Text("\(distance) · \(time)").font(.inter(22, weight: .bold)).foregroundStyle(AppTheme.accent)
                if longest.title != nil || longest.region != nil {
                    Text(AppStrings.rewindRemember(l, date: date)).rewindBody()
                }
            }
            .task(id: longest.safePhotoFilename) {
                guard let filename = longest.safePhotoFilename else { return }
                photo = await PhotoStorageService.loadDownsampled(filename: filename, maxPixelSize: 1100)
            }
        }
    }
}

struct Rewind2026VehicleSlide: View {
    let vehicle: Rewind2026Summary.TopVehicle
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var unit

    private var time: RoadSceneTime {
        switch summary.persona {
        case .earlyBird: return .dawn
        case .nightOwl: return .night
        default: return .sunset
        }
    }

    var body: some View {
        let l = lang.language
        let distance = Measure.distance(metres: vehicle.totalMetres, unit: unit, lang: l)
        RewindPage(surface: .ice, heroHeight: 0.37) {
            GeometryReader { geo in
                ZStack {
                    ProfileRoadScene(time: time)
                    VehicleStage(
                        assetName: vehicle.avatarImageName, fallbackEmoji: vehicle.avatarEmoji,
                        width: min(geo.size.width * 0.77, geo.size.height * 1.45)
                    )
                    .offset(y: geo.size.height * 0.09)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal, 20)
        } copy: {
            Text(AppStrings.rewind2026VehicleOfYear(l)).font(.inter(17, weight: .bold))
            Text(vehicle.name).rewindTitle().foregroundStyle(AppTheme.accent)
            Text("\(Rewind2026Theme.trips(vehicle.tripCount, l)) · \(distance)").rewindBody()
            if summary.persona == .nightOwl {
                Text(AppStrings.rewind2026NightTripsFact(l, count: summary.nightTripsCount))
                    .rewindBody()
            }
        }
    }
}

struct Rewind2026GiftSlide: View {
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.rewindStaticFrame) private var staticFrame
    @State private var appeared = false

    var body: some View {
        let l = lang.language
        RewindPage(surface: .nightNavy, heroHeight: 0.35) {
            if let badge = Badge.all.first(where: { $0.id == "veteran_2026" }) {
                GeometryReader { geo in
                    ZStack {
                        ForEach(0..<12, id: \.self) { i in
                            Image(systemName: "sparkle")
                                .font(.system(size: i.isMultiple(of: 3) ? 19 : 10))
                                .foregroundStyle(Rewind2026Theme.amber.opacity(i.isMultiple(of: 3) ? 1 : 0.62))
                                .offset(y: -geo.size.height * 0.46)
                                .rotationEffect(.degrees(Double(i) * 30 + 15))
                        }
                        BadgeArt(badge: badge, side: geo.size.height * 0.76)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .scaleEffect(reduceMotion || staticFrame || appeared ? 1 : 0.8)
                }
            }
        } copy: {
            Text(AppStrings.rewind2026GiftEyebrow(l)).font(.inter(17, weight: .bold))
            Text(AppStrings.rewind2026GiftTitle(l)).rewindTitle().foregroundStyle(Rewind2026Theme.amber)
            Text(AppStrings.rewind2026GiftSubtitle(l)).rewindBody()
            Label(AppStrings.rewind2026GiftUnlockedPill(l), systemImage: "checkmark.circle.fill")
                .font(.inter(15, weight: .semibold))
                .foregroundStyle(Rewind2026Theme.amber)
                .padding(.top, 8)
        }
        .onAppear { withAnimation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.3)) { appeared = true } }
    }
}
