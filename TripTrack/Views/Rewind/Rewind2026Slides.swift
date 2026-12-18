import SwiftUI

// MARK: - Slide 1: Snowy Personal Cover

struct Rewind2026CoverSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager
    @State private var appeared = false

    var body: some View {
        let l = lang.language
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 22) {
                RewindEyebrow(text: AppStrings.rewind2026BannerEyebrow(l))

                // Pixel-art car on a subtle snowy night horizon
                ZStack {
                    Circle()
                        .fill(AppTheme.accent.opacity(0.18))
                        .frame(width: 132, height: 132)
                        .blur(radius: 18)

                    Image(summary.topVehicle?.avatarImageName ?? "PixelCar")
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(width: 112, height: 68)
                        .shadow(color: AppTheme.accent.opacity(0.45), radius: 16, y: 6)
                }
                .scaleEffect(appeared ? 1 : 0.85)
                .opacity(appeared ? 1 : 0)

                Text("2026")
                    .font(.custom(Rewind2026Theme.pixelFontName, size: 44))
                    .foregroundStyle(.white)
                    .shadow(color: AppTheme.accent.opacity(0.4), radius: 14, y: 4)
                    .scaleEffect(appeared ? 1 : 0.92)
                    .opacity(appeared ? 1 : 0)

                VStack(spacing: 10) {
                    Text(
                        summary.displayName.map { AppStrings.rewind2026CoverHelloName(l, name: $0) }
                            ?? AppStrings.rewind2026CoverHelloAnon(l)
                    )
                    .font(.inter(28, weight: .bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                    Text(coverSubtitle(l))
                        .font(.inter(15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.76))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 12)
                }
                .offset(y: appeared ? 0 : 14)
                .opacity(appeared ? 1 : 0)
            }

            Spacer()

            HStack(spacing: 6) {
                Text(AppStrings.rewind2026TapToContinue(l))
                    .font(.inter(13, weight: .semibold))
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
            }
            .foregroundStyle(.white.opacity(0.55))
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.82)) {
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

// MARK: - Slide 2: Big Numbers & 12-Month Rhythm

struct Rewind2026NumbersSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @State private var appeared = false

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

        VStack(alignment: .leading, spacing: 20) {
            Spacer(minLength: 12)

            RewindEyebrow(text: AppStrings.rewind2026NumbersEyebrow(l), tint: AppTheme.accent)

            // Hero total distance
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(distParts.value)
                        .font(.inter(54, weight: .black).monospacedDigit())
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text(distParts.unit)
                        .font(.inter(22, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                }
            }
            .offset(y: appeared ? 0 : 12)
            .opacity(appeared ? 1 : 0)

            // 3 compact stat tiles
            HStack(spacing: 10) {
                statTile(value: "\(summary.tripCount)", label: AppStrings.rewind2026StatTrips(l))
                statTile(value: "\(max(summary.totalHoursRounded, 1))", label: AppStrings.rewind2026StatHours(l))
                if summary.longestStreakDays >= 2 {
                    statTile(value: "\(summary.longestStreakDays)", label: AppStrings.rewind2026StatStreak(l))
                }
            }

            // 12-month bar chart
            RewindGlassCard(cornerRadius: 20, padding: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(0..<12, id: \.self) { idx in
                            let value = summary.monthlyMetres[idx]
                            let isBest = summary.bestMonthIndex == idx && value > 0
                            let ratio = value > 0 ? max(0.10, value / maxMonth) : 0.04
                            VStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(isBest ? AppTheme.accent : Color.white.opacity(value > 0 ? 0.55 : 0.14))
                                    .frame(height: appeared ? CGFloat(ratio) * 92 : 4)
                                    .animation(.spring(response: 0.55, dampingFraction: 0.8).delay(Double(idx) * 0.03), value: appeared)
                                Text(idx < monthSymbols.count ? monthSymbols[idx] : "")
                                    .font(.inter(10, weight: isBest ? .bold : .medium))
                                    .foregroundStyle(isBest ? AppTheme.accent : .white.opacity(0.55))
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(height: 112, alignment: .bottom)

                    if let bestIdx = summary.bestMonthIndex, summary.monthlyMetres[bestIdx] > 0 {
                        let bestDist = Measure.distance(metres: summary.monthlyMetres[bestIdx], unit: distanceUnit, lang: l)
                        Text(AppStrings.rewind2026BestMonthLabel(l, month: fullMonthName(index: bestIdx), distance: bestDist))
                            .font(.inter(13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.88))
                    }
                }
            }

            Spacer(minLength: 24)
        }
        .padding(.horizontal, 24)
        .onAppear { appeared = true }
    }

    private func statTile(value: String, label: String) -> some View {
        RewindGlassCard(cornerRadius: 16, padding: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.inter(24, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(label)
                    .font(.inter(11.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.68))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Slide 3: Geography & 2026 Atlas Fog Timelapse

struct Rewind2026AtlasSlide: View {
    let summary: Rewind2026Summary
    let onOpenTimelapse: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @State private var appeared = false

    var body: some View {
        let l = lang.language

        VStack(alignment: .leading, spacing: 20) {
            Spacer(minLength: 12)

            RewindEyebrow(text: AppStrings.rewind2026MapEyebrow(l), tint: Rewind2026Theme.iceBlue)

            Text(AppStrings.rewind2026MapTitle(l))
                .font(.inter(30, weight: .bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 12) {
                if summary.uniqueRegions > 0 {
                    RewindGlassCard(cornerRadius: 18, padding: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(summary.uniqueRegions)")
                                .font(.inter(36, weight: .black).monospacedDigit())
                                .foregroundStyle(.white)
                            Text(AppStrings.rewind2026RegionsCount(l))
                                .font(.inter(13, weight: .medium))
                                .foregroundStyle(.white.opacity(0.72))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                if summary.uniqueCountries > 0 {
                    RewindGlassCard(cornerRadius: 18, padding: 16) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(summary.uniqueCountries)")
                                .font(.inter(36, weight: .black).monospacedDigit())
                                .foregroundStyle(Rewind2026Theme.iceBlue)
                            Text(AppStrings.rewind2026CountriesCount(l))
                                .font(.inter(13, weight: .medium))
                                .foregroundStyle(.white.opacity(0.72))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            if !summary.topRegions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(summary.topRegions.enumerated()), id: \.offset) { idx, region in
                        HStack(spacing: 10) {
                            Text("\(idx + 1)")
                                .font(.inter(12, weight: .bold).monospacedDigit())
                                .foregroundStyle(idx == 0 ? AppTheme.accent : .white.opacity(0.6))
                                .frame(width: 24, height: 24)
                                .background(Color.white.opacity(0.08), in: Circle())
                            Text(region)
                                .font(.inter(15, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Rewind2026Theme.frostSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
            }

            if summary.hasTimelapseRoutes {
                VStack(spacing: 10) {
                    Button {
                        Haptics.tap()
                        onOpenTimelapse()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 20, weight: .semibold))
                            Text(AppStrings.rewind2026TimelapseCTA(l))
                                .font(.inter(15.5, weight: .bold))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 15)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: AppTheme.accent.opacity(0.35), radius: 14, y: 6)
                    }
                    .buttonStyle(PressableCardStyle())
                    .accessibilityIdentifier("rewind_2026_timelapse_button")

                    HStack(spacing: 6) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 11))
                        Text(AppStrings.rewind2026TimelapseNote(l))
                            .font(.inter(12, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.6))
                }
                .padding(.top, 4)
            }

            Spacer(minLength: 24)
        }
        .padding(.horizontal, 24)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { appeared = true }
        }
    }
}

// MARK: - Slide 4: Highlight Trip, Vehicle of the Year & Driver Persona

struct Rewind2026HighlightSlide: View {
    let summary: Rewind2026Summary
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @State private var photoImage: UIImage?
    @State private var appeared = false

    private func personaTitle(_ l: LanguageManager.Language) -> String {
        switch summary.persona {
        case .nightOwl: return AppStrings.rewind2026PersonaNight(l)
        case .earlyBird: return AppStrings.rewind2026PersonaDawn(l)
        case .explorer: return AppStrings.rewind2026PersonaExplorer(l)
        case .steadyDriver: return AppStrings.rewind2026PersonaSteady(l)
        case .firstSteps: return AppStrings.rewind2026PersonaFirst(l)
        }
    }

    private var personaSymbol: String {
        switch summary.persona {
        case .nightOwl: return "moon.stars.fill"
        case .earlyBird: return "sunrise.fill"
        case .explorer: return "safari.fill"
        case .steadyDriver: return "steeringwheel"
        case .firstSteps: return "sparkles"
        }
    }

    var body: some View {
        let l = lang.language

        VStack(alignment: .leading, spacing: 16) {
            Spacer(minLength: 10)

            RewindEyebrow(text: AppStrings.rewind2026HighlightEyebrow(l), tint: Rewind2026Theme.goldAccent)

            // Longest trip highlight card (with safe non-hidden photo if available)
            if let longest = summary.longestTrip {
                RewindGlassCard(cornerRadius: 20, padding: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let photoImage {
                            Image(uiImage: photoImage)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 148)
                                .frame(maxWidth: .infinity)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }

                        Text(AppStrings.rewind2026LongestTripLabel(l))
                            .font(.inter(12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.65))

                        if let title = longest.title {
                            Text(title)
                                .font(.inter(18, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                        }

                        HStack(spacing: 12) {
                            Text(Measure.distance(metres: longest.metres, unit: distanceUnit, lang: l))
                                .font(.inter(20, weight: .black).monospacedDigit())
                                .foregroundStyle(AppTheme.accent)
                            if let region = longest.region, !region.isEmpty {
                                Text("· \(region)")
                                    .font(.inter(13.5, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.74))
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }

            // Vehicle of the year
            if let vehicle = summary.topVehicle {
                RewindGlassCard(cornerRadius: 18, padding: 14) {
                    HStack(spacing: 14) {
                        if let asset = vehicle.avatarImageName {
                            Image(asset)
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                                .frame(width: 56, height: 38)
                        } else {
                            Image("PixelCar")
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                                .frame(width: 56, height: 38)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(AppStrings.rewind2026VehicleOfYear(l))
                                .font(.inter(11.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.6))
                            Text(vehicle.name)
                                .font(.inter(17, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(Measure.distance(metres: vehicle.totalMetres, unit: distanceUnit, lang: l))
                                .font(.inter(13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(Rewind2026Theme.iceBlue)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }

            // Driver persona + night drives fact
            RewindGlassCard(cornerRadius: 18, padding: 14) {
                HStack(spacing: 12) {
                    Image(systemName: personaSymbol)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Rewind2026Theme.goldAccent)
                        .frame(width: 40, height: 40)
                        .background(Rewind2026Theme.goldAccent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(personaTitle(l))
                            .font(.inter(16, weight: .bold))
                            .foregroundStyle(.white)
                        if summary.nightTripsCount > 0 {
                            Text(AppStrings.rewind2026NightTripsFact(l, count: summary.nightTripsCount))
                                .font(.inter(12.5, weight: .medium).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.68))
                        }
                    }
                    Spacer()
                }
            }

            Spacer(minLength: 20)
        }
        .padding(.horizontal, 24)
        .opacity(appeared ? 1 : 0)
        .task(id: summary.longestTrip?.safePhotoFilename) {
            guard let filename = summary.longestTrip?.safePhotoFilename else { return }
            photoImage = await PhotoStorageService.loadDownsampled(filename: filename, maxPixelSize: 900)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { appeared = true }
        }
    }
}

// MARK: - Slide 5: Exclusive New Year Gift Badge — Veteran 2026

struct Rewind2026GiftSlide: View {
    @EnvironmentObject private var lang: LanguageManager
    @State private var revealed = false

    private var veteranBadge: Badge? {
        Badge.all.first { $0.id == "veteran_2026" }
    }

    var body: some View {
        let l = lang.language

        VStack(spacing: 24) {
            Spacer()

            RewindEyebrow(text: AppStrings.rewind2026GiftEyebrow(l), tint: Rewind2026Theme.goldAccent)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Rewind2026Theme.goldAccent.opacity(0.45), AppTheme.accent.opacity(0.16), .clear],
                            center: .center,
                            startRadius: 12,
                            endRadius: 118
                        )
                    )
                    .frame(width: 220, height: 220)
                    .scaleEffect(revealed ? 1.05 : 0.6)
                    .opacity(revealed ? 1 : 0)

                if let badge = veteranBadge {
                    BadgeArt(badge: badge, side: 124, state: .unlocked)
                        .shadow(color: Rewind2026Theme.goldAccent.opacity(0.4), radius: 18, y: 6)
                        .scaleEffect(revealed ? 1 : 0.55)
                        .rotationEffect(.degrees(revealed ? 0 : -12))
                } else {
                    Image(systemName: "rosette")
                        .font(.system(size: 84, weight: .bold))
                        .foregroundStyle(Rewind2026Theme.goldAccent)
                }
            }

            VStack(spacing: 10) {
                Text(AppStrings.rewind2026GiftTitle(l))
                    .font(.inter(30, weight: .black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                Text(AppStrings.rewind2026GiftSubtitle(l))
                    .font(.inter(15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.78))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 12)
            }
            .opacity(revealed ? 1 : 0)
            .offset(y: revealed ? 0 : 12)

            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 13, weight: .bold))
                Text(AppStrings.rewind2026GiftUnlockedPill(l))
                    .font(.inter(13, weight: .bold))
            }
            .foregroundStyle(AppTheme.green)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(AppTheme.green.opacity(0.16), in: Capsule())
            .overlay(Capsule().strokeBorder(AppTheme.green.opacity(0.32), lineWidth: 1))
            .opacity(revealed ? 1 : 0)

            Spacer()
        }
        .padding(.horizontal, 24)
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.72)) {
                revealed = true
            }
        }
    }
}
