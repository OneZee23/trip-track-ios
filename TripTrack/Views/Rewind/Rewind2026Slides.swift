import SwiftUI

// MARK: - Slide 1: Winter Highway Cover (Night Navy)

struct Rewind2026CoverSlide: View {
    let summary: Rewind2026Summary
    var animateEntrance: Bool = true

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var isVisible: Bool { !animateEntrance || reduceMotion || appeared }

    var body: some View {
        let l = lang.language

        ZStack {
            RewindCoverSnow(flakeCount: 22)

            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 8)

                // Hero 16-bit pixel-art Winter Highway vignette (seamless on #0C1122)
                Image(Rewind2026Theme.Art.winterHighway)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(maxWidth: 300, maxHeight: 300)
                    .frame(maxWidth: .infinity)
                    .opacity(isVisible ? 1 : 0)
                    .scaleEffect(isVisible ? 1 : 0.96)

                Spacer(minLength: 16)

                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .center, spacing: 12) {
                        Text("2026")
                            .font(.custom(Rewind2026Theme.pixelFontName, size: 15))
                            .foregroundStyle(Rewind2026Theme.nightAccent)

                        if let vehicle = summary.topVehicle {
                            Image(vehicle.avatarImageName ?? "PixelCar")
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                                .frame(height: 22)
                        }
                    }

                    Text(
                        summary.displayName.map { AppStrings.rewind2026CoverHelloName(l, name: $0) }
                            ?? AppStrings.rewind2026CoverHelloAnon(l)
                    )
                    .font(.inter(34, weight: .black))
                    .tracking(-0.9)
                    .foregroundStyle(Rewind2026Theme.navyInk)
                    .fixedSize(horizontal: false, vertical: true)

                    Text(coverSubtitle(l))
                        .font(.inter(15.5, weight: .medium))
                        .foregroundStyle(Rewind2026Theme.navyMuted)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .opacity(isVisible ? 1 : 0)
                .offset(y: isVisible ? 0 : 10)

                Spacer(minLength: 28)

                RewindRule(surface: .nightNavy)
                    .padding(.bottom, 14)

                Text(AppStrings.rewind2026TapToContinue(l))
                    .font(.inter(13.5, weight: .medium))
                    .foregroundStyle(Rewind2026Theme.navyMuted)
                    .padding(.bottom, 20)
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            guard animateEntrance, !reduceMotion else { appeared = true; return }
            withAnimation(.spring(response: 0.48, dampingFraction: 0.88)) {
                appeared = true
            }
        }
    }

    private func coverSubtitle(_ l: LanguageManager.Language) -> String {
        if summary.tier == .zeroTrips {
            return AppStrings.rewind2026CoverSubZero(l)
        }
        return summary.isFinalized
            ? AppStrings.rewind2026CoverSubFinal(l)
            : AppStrings.rewind2026CoverSubLive(l)
    }
}

// MARK: - Slide 2: Editorial Odometer & 12-Month Rhythm (Warm Paper)

struct Rewind2026NumbersSlide: View {
    let summary: Rewind2026Summary
    var animateEntrance: Bool = true

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var isVisible: Bool { !animateEntrance || reduceMotion || appeared }

    private var monthSymbols: [String] {
        let df = DateFormatter()
        df.locale = lang.language.locale
        return df.veryShortStandaloneMonthSymbols ?? ["J", "F", "M", "A", "M", "J", "J", "A", "S", "O", "N", "D"]
    }

    private func fullMonthName(index: Int) -> String {
        let df = DateFormatter()
        df.locale = lang.language.locale
        let names = df.standaloneMonthSymbols ?? []
        guard index >= 0 && index < names.count else { return "" }
        return names[index].capitalized
    }

    var body: some View {
        let l = lang.language
        let distParts = Measure.distanceParts(metres: summary.totalMetres, unit: distanceUnit, lang: l)
        let maxMonth = max(summary.monthlyMetres.max() ?? 1, 1)

        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 16)

            Text(AppStrings.rewind2026NumbersEyebrow(l))
                .font(.inter(14, weight: .semibold))
                .foregroundStyle(Rewind2026Theme.paperMuted)
                .padding(.bottom, 10)

            // Oversized Swiss tabular distance — the loudest thing on the spread
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(distParts.value)
                    .font(.inter(64, weight: .black).monospacedDigit())
                    .tracking(-2.4)
                    .foregroundStyle(Rewind2026Theme.paperInk)
                    .minimumScaleFactor(0.55)
                    .lineLimit(1)
                Text(distParts.unit)
                    .font(.inter(24, weight: .bold))
                    .foregroundStyle(AppTheme.accent)
            }
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible ? 0 : 10)
            .padding(.bottom, 24)

            RewindRule(surface: .warmPaper)

            // 3 bare typographic columns — pure data-ink, zero cards
            HStack(alignment: .top, spacing: 0) {
                metricColumn(value: "\(summary.tripCount)", label: AppStrings.rewind2026StatTrips(l))
                verticalHairline
                metricColumn(value: "\(max(summary.totalHoursRounded, 1))", label: AppStrings.rewind2026StatHours(l))
                if summary.longestStreakDays >= 2 {
                    verticalHairline
                    metricColumn(value: "\(summary.longestStreakDays)", label: AppStrings.rewind2026StatStreak(l))
                }
            }
            .padding(.vertical, 20)

            RewindRule(surface: .warmPaper)

            Spacer(minLength: 24)

            // Bare 12-month architectural rhythm directly on archival paper
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .bottom, spacing: 7) {
                    ForEach(0..<12, id: \.self) { idx in
                        let value = summary.monthlyMetres[idx]
                        let isBest = summary.bestMonthIndex == idx && value > 0
                        let ratio = value > 0 ? max(0.08, value / maxMonth) : 0
                        let barHeight: CGFloat = value > 0 ? max(8, CGFloat(ratio) * 124) : 2

                        VStack(spacing: 8) {
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(
                                    isBest
                                        ? AppTheme.accent
                                        : (value > 0
                                           ? Rewind2026Theme.paperInk
                                           : Rewind2026Theme.paperInk.opacity(0.16))
                                )
                                .frame(height: isVisible ? barHeight : 2)
                                .animation(
                                    animateEntrance && !reduceMotion
                                        ? .spring(response: 0.45, dampingFraction: 0.88).delay(Double(idx) * 0.025)
                                        : nil,
                                    value: isVisible
                                )

                            Text(idx < monthSymbols.count ? monthSymbols[idx] : "")
                                .font(.inter(11, weight: isBest ? .bold : .medium))
                                .foregroundStyle(isBest ? AppTheme.accent : Rewind2026Theme.paperMuted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 148, alignment: .bottom)

                if let bestIdx = summary.bestMonthIndex, summary.monthlyMetres[bestIdx] > 0 {
                    let bestDist = Measure.distance(metres: summary.monthlyMetres[bestIdx], unit: distanceUnit, lang: l)
                    Text(AppStrings.rewind2026BestMonthLabel(l, month: fullMonthName(index: bestIdx), distance: bestDist))
                        .font(.inter(14.5, weight: .semibold))
                        .foregroundStyle(Rewind2026Theme.paperInk)
                }
            }

            Spacer(minLength: 32)
        }
        .padding(.horizontal, 24)
        .onAppear {
            appeared = true
        }
    }

    private func metricColumn(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.inter(30, weight: .black).monospacedDigit())
                .tracking(-0.8)
                .foregroundStyle(Rewind2026Theme.paperInk)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.inter(12.5, weight: .medium))
                .foregroundStyle(Rewind2026Theme.paperMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var verticalHairline: some View {
        Rectangle()
            .fill(Rewind2026Theme.paperRule)
            .frame(width: 1, height: 42)
            .padding(.horizontal, 12)
    }
}

// MARK: - Slide 3: Geography & 2026 Atlas Timelapse (Night Navy)

struct Rewind2026AtlasSlide: View {
    let summary: Rewind2026Summary
    let onOpenTimelapse: () -> Void
    var animateEntrance: Bool = true

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    private var isVisible: Bool { !animateEntrance || reduceMotion || appeared }

    var body: some View {
        let l = lang.language

        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 10)

            // Bespoke 16-bit pixel-art Folded Fog Atlas seamlessly on #0C1122
            Image(Rewind2026Theme.Art.atlas2026)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(maxWidth: 244, maxHeight: 244)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 8)

            Text(AppStrings.rewind2026MapTitle(l))
                .font(.inter(30, weight: .black))
                .tracking(-0.8)
                .foregroundStyle(Rewind2026Theme.navyInk)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.bottom, 16)

            // Bare oversized counts separated by hairline
            if summary.uniqueRegions > 0 || summary.uniqueCountries > 0 {
                HStack(alignment: .firstTextBaseline, spacing: 28) {
                    if summary.uniqueRegions > 0 {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(summary.uniqueRegions)")
                                .font(.inter(40, weight: .black).monospacedDigit())
                                .tracking(-1.0)
                                .foregroundStyle(Rewind2026Theme.nightAccent)
                            Text(AppStrings.rewind2026RegionsCount(l))
                                .font(.inter(14.5, weight: .medium))
                                .foregroundStyle(Rewind2026Theme.navyMuted)
                        }
                    }
                    if summary.uniqueCountries > 0 {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(summary.uniqueCountries)")
                                .font(.inter(40, weight: .black).monospacedDigit())
                                .tracking(-1.0)
                                .foregroundStyle(Rewind2026Theme.navyInk)
                            Text(AppStrings.rewind2026CountriesCount(l))
                                .font(.inter(14.5, weight: .medium))
                                .foregroundStyle(Rewind2026Theme.navyMuted)
                        }
                    }
                }
                .padding(.bottom, 16)
            }

            // Clean ruled list of top 3 regions — zero pill boxes or 01/02/03 clichés
            if !summary.topRegions.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(summary.topRegions.enumerated()), id: \.offset) { idx, region in
                        RewindRule(surface: .nightNavy)
                        HStack(spacing: 10) {
                            Text(region)
                                .font(.inter(16, weight: idx == 0 ? .bold : .medium))
                                .foregroundStyle(idx == 0 ? Rewind2026Theme.navyInk : Rewind2026Theme.navyInk.opacity(0.82))
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.vertical, 11)
                    }
                    RewindRule(surface: .nightNavy)
                }
                .padding(.bottom, 20)
            }

            if summary.hasTimelapseRoutes {
                VStack(alignment: .leading, spacing: 10) {
                    Button {
                        Haptics.tap()
                        onOpenTimelapse()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 13, weight: .bold))
                            Text(AppStrings.rewind2026TimelapseCTA(l))
                                .font(.inter(15.5, weight: .bold))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 15)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(PressableCardStyle())
                    .accessibilityIdentifier("rewind_2026_timelapse_button")

                    Text(AppStrings.rewind2026TimelapseNote(l))
                        .font(.inter(12.5, weight: .medium))
                        .foregroundStyle(Rewind2026Theme.navyMuted)
                }
            }

            Spacer(minLength: 20)
        }
        .padding(.horizontal, 24)
        .opacity(isVisible ? 1 : 0)
        .offset(y: isVisible ? 0 : 8)
        .onAppear {
            guard animateEntrance, !reduceMotion else { appeared = true; return }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) { appeared = true }
        }
    }
}

// MARK: - Slide 4: Highlight Trip, Vehicle & Persona (Night Navy)

struct Rewind2026HighlightSlide: View {
    let summary: Rewind2026Summary
    var animateEntrance: Bool = true

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var photoImage: UIImage?
    @State private var appeared = false

    private var isVisible: Bool { !animateEntrance || reduceMotion || appeared }

    private func personaTitle(_ l: LanguageManager.Language) -> String {
        switch summary.persona {
        case .nightOwl: return AppStrings.rewind2026PersonaNight(l)
        case .earlyBird: return AppStrings.rewind2026PersonaDawn(l)
        case .explorer: return AppStrings.rewind2026PersonaExplorer(l)
        case .steadyDriver: return AppStrings.rewind2026PersonaSteady(l)
        case .firstSteps: return AppStrings.rewind2026PersonaFirst(l)
        }
    }

    var body: some View {
        let l = lang.language

        VStack(alignment: .leading, spacing: 0) {
            Spacer().frame(height: 12)

            // Photo (privacy-filtered) OR cozy pixel-art roadside overlook vignette
            if let photoImage {
                Image(uiImage: photoImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 184)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                    )
                    .padding(.bottom, 20)
            } else {
                Image(Rewind2026Theme.Art.campfireRoad)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(maxWidth: 244, maxHeight: 244)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 10)
            }

            // Longest trip — bare editorial typography
            if let longest = summary.longestTrip {
                VStack(alignment: .leading, spacing: 6) {
                    Text(AppStrings.rewind2026LongestTripLabel(l))
                        .font(.inter(13.5, weight: .medium))
                        .foregroundStyle(Rewind2026Theme.navyMuted)

                    if let title = longest.title {
                        Text(title)
                            .font(.inter(24, weight: .black))
                            .tracking(-0.5)
                            .foregroundStyle(Rewind2026Theme.navyInk)
                            .lineLimit(2)
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(Measure.distance(metres: longest.metres, unit: distanceUnit, lang: l))
                            .font(.inter(26, weight: .black).monospacedDigit())
                            .foregroundStyle(Rewind2026Theme.nightAccent)

                        if let region = longest.region, !region.isEmpty {
                            Text("· \(region)")
                                .font(.inter(14.5, weight: .medium))
                                .foregroundStyle(Rewind2026Theme.navyMuted)
                                .lineLimit(1)
                        }
                    }
                }
                .padding(.bottom, 20)
            }

            // Vehicle of the Year — sprite directly on brand navy ground (AppTheme canon)
            if let vehicle = summary.topVehicle {
                RewindRule(surface: .nightNavy)

                HStack(alignment: .center, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(AppStrings.rewind2026VehicleOfYear(l))
                            .font(.inter(13, weight: .medium))
                            .foregroundStyle(Rewind2026Theme.navyMuted)
                        Text(vehicle.name)
                            .font(.inter(20, weight: .bold))
                            .foregroundStyle(Rewind2026Theme.navyInk)
                            .lineLimit(1)
                        Text(Measure.distance(metres: vehicle.totalMetres, unit: distanceUnit, lang: l))
                            .font(.inter(14, weight: .semibold).monospacedDigit())
                            .foregroundStyle(Rewind2026Theme.nightAccent)
                    }

                    Spacer(minLength: 8)

                    Image(vehicle.avatarImageName ?? "PixelCar")
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(width: 84, height: 50)
                }
                .padding(.vertical, 18)
            }

            RewindRule(surface: .nightNavy)

            // Driver persona + night trips fact — quiet single editorial footer
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(personaTitle(l))
                    .font(.inter(16, weight: .bold))
                    .foregroundStyle(Rewind2026Theme.navyInk)

                if summary.nightTripsCount > 0 {
                    Text("·")
                        .font(.inter(16, weight: .bold))
                        .foregroundStyle(Rewind2026Theme.navyMuted)
                    Text(AppStrings.rewind2026NightTripsFact(l, count: summary.nightTripsCount))
                        .font(.inter(14, weight: .medium).monospacedDigit())
                        .foregroundStyle(Rewind2026Theme.navyMuted)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 16)

            Spacer(minLength: 24)
        }
        .padding(.horizontal, 24)
        .opacity(isVisible ? 1 : 0)
        .task(id: summary.longestTrip?.safePhotoFilename) {
            guard let filename = summary.longestTrip?.safePhotoFilename else { return }
            photoImage = await PhotoStorageService.loadDownsampled(filename: filename, maxPixelSize: 900)
        }
        .onAppear {
            guard animateEntrance, !reduceMotion else { appeared = true; return }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.88)) { appeared = true }
        }
    }
}

// MARK: - Slide 5: Exclusive New Year Gift Badge — Veteran 2026 (Night Navy)

struct Rewind2026GiftSlide: View {
    var animateEntrance: Bool = true

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    private var isVisible: Bool { !animateEntrance || reduceMotion || revealed }

    private var veteranBadge: Badge? {
        Badge.all.first { $0.id == "veteran_2026" }
    }

    var body: some View {
        let l = lang.language

        VStack(spacing: 0) {
            Spacer()

            Text(AppStrings.rewind2026GiftEyebrow(l))
                .font(.inter(14, weight: .semibold))
                .foregroundStyle(Rewind2026Theme.navyMuted)
                .padding(.bottom, 28)

            // Uncluttered collector's showcase for the real veteran_2026 vector artwork
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [AppTheme.gold.opacity(0.24), AppTheme.gold.opacity(0.04), .clear],
                            center: .center,
                            startRadius: 10,
                            endRadius: 112
                        )
                    )
                    .frame(width: 224, height: 224)
                    .opacity(isVisible ? 1 : 0)

                if let badge = veteranBadge {
                    BadgeArt(badge: badge, side: 148, state: .unlocked)
                        .scaleEffect(isVisible ? 1 : 0.72)
                        .opacity(isVisible ? 1 : 0)
                }
            }
            .padding(.bottom, 24)

            Text(AppStrings.rewind2026GiftTitle(l))
                .font(.inter(32, weight: .black))
                .tracking(-0.8)
                .foregroundStyle(Rewind2026Theme.navyInk)
                .multilineTextAlignment(.center)
                .padding(.bottom, 10)

            Text(AppStrings.rewind2026GiftSubtitle(l))
                .font(.inter(15.5, weight: .medium))
                .foregroundStyle(Rewind2026Theme.navyMuted)
                .multilineTextAlignment(.center)
                .lineSpacing(3.5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.bottom, 28)

            RewindRule(surface: .nightNavy)
                .frame(maxWidth: 180)
                .padding(.bottom, 14)

            Text(AppStrings.rewind2026GiftUnlockedPill(l))
                .font(.inter(13.5, weight: .semibold))
                .foregroundStyle(Rewind2026Theme.nightAccent)
                .opacity(isVisible ? 1 : 0)

            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear {
            guard animateEntrance, !reduceMotion else { revealed = true; return }
            withAnimation(.spring(response: 0.52, dampingFraction: 0.84)) {
                revealed = true
            }
        }
    }
}
