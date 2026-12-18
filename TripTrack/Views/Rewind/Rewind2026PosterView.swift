import StoreKit
import SwiftUI
import UIKit

/// Supported social poster aspect ratios for Rewind 2026.
enum RewindPosterFormat: String, CaseIterable, Identifiable {
    case story9x16
    case post4x5
    case square1x1

    var id: String { rawValue }

    var label: String {
        switch self {
        case .story9x16: return "9:16"
        case .post4x5: return "4:5"
        case .square1x1: return "1:1"
        }
    }

    /// Logical point dimensions rendered at 3× scale (1080px wide output).
    var renderSize: CGSize {
        switch self {
        case .story9x16: return CGSize(width: 360, height: 640)
        case .post4x5: return CGSize(width: 360, height: 450)
        case .square1x1: return CGSize(width: 360, height: 360)
        }
    }

    var aspectRatio: CGFloat {
        renderSize.width / renderSize.height
    }
}

/// Two authentic TripTrack print editions for the shareable poster.
enum RewindPosterEdition: String, CaseIterable, Identifiable {
    case nightNavy
    case warmPaper

    var id: String { rawValue }

    var surface: Rewind2026Theme.Surface {
        switch self {
        case .nightNavy: return .nightNavy
        case .warmPaper: return .warmPaper
        }
    }

    var swatchColor: Color {
        switch self {
        case .nightNavy: return Rewind2026Theme.navyBg
        case .warmPaper: return Rewind2026Theme.paperBg
        }
    }
}

/// Pure, deterministic collectible poster canvas used both for live preview and `ImageRenderer` export.
struct Rewind2026PosterCanvas: View {
    let summary: Rewind2026Summary
    let format: RewindPosterFormat
    let unit: DistanceUnit
    let language: LanguageManager.Language
    var edition: RewindPosterEdition = .nightNavy

    private var veteranBadge: Badge? {
        Badge.all.first { $0.id == "veteran_2026" }
    }

    var body: some View {
        let surface = edition.surface
        let isSquare = format == .square1x1
        let isStory = format == .story9x16
        let distParts = Measure.distanceParts(metres: summary.totalMetres, unit: unit, lang: language)
        let maxMonth = max(summary.monthlyMetres.max() ?? 1, 1)

        ZStack(alignment: .top) {
            surface.background

            VStack(alignment: .leading, spacing: 0) {
                // Editorial masthead
                HStack(alignment: .center, spacing: 8) {
                    Image("poster_car")
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .frame(height: 18)

                    HStack(spacing: 4) {
                        Text("TRIP")
                        Text("TRACK")
                    }
                    .font(.custom(Rewind2026Theme.pixelFontName, size: 8.5))
                    .foregroundStyle(surface.ink)

                    Spacer()

                    if summary.eligibleForVeteran2026, let badge = veteranBadge {
                        BadgeArt(badge: badge, side: isSquare ? 30 : 36, state: .unlocked)
                    } else {
                        Text("2026")
                            .font(.custom(Rewind2026Theme.pixelFontName, size: 11))
                            .foregroundStyle(surface.accent)
                    }
                }
                .padding(.bottom, isStory ? 18 : 12)

                // Hero Winter Highway artwork on Story (seamless on Night Navy, cleanly matted on Warm Paper)
                if isStory {
                    Group {
                        if edition == .nightNavy {
                            Image(Rewind2026Theme.Art.winterHighway)
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                                .frame(height: 176)
                                .frame(maxWidth: .infinity)
                        } else {
                            Image(Rewind2026Theme.Art.winterHighway)
                                .resizable()
                                .interpolation(.none)
                                .scaledToFit()
                                .padding(.vertical, 10)
                                .frame(height: 162)
                                .frame(maxWidth: .infinity)
                                .background(Rewind2026Theme.navyBg)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .padding(.bottom, 6)
                        }
                    }
                    .padding(.bottom, 12)
                }

                // Title & optional driver name
                HStack(alignment: .firstTextBaseline) {
                    Text(AppStrings.rewind2026PosterTitle(language))
                        .font(.inter(13, weight: .semibold))
                        .foregroundStyle(surface.muted)
                    if let name = summary.displayName {
                        Text("· \(name)")
                            .font(.inter(13, weight: .semibold))
                            .foregroundStyle(surface.ink.opacity(0.75))
                            .lineLimit(1)
                    }
                }
                .padding(.bottom, 6)

                // Oversized tabular hero distance
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(distParts.value)
                        .font(.inter(isSquare ? 48 : 56, weight: .black).monospacedDigit())
                        .tracking(-2.0)
                        .foregroundStyle(surface.ink)
                        .minimumScaleFactor(0.55)
                        .lineLimit(1)
                    Text(distParts.unit)
                        .font(.inter(isSquare ? 20 : 22, weight: .bold))
                        .foregroundStyle(surface.accent)
                }
                .padding(.bottom, isSquare ? 14 : 18)

                RewindRule(surface: surface)

                // Bare 3-column Swiss odometer strip (zero card boxes)
                HStack(alignment: .top, spacing: 0) {
                    posterStat(value: "\(summary.tripCount)", label: AppStrings.rewind2026StatTrips(language), surface: surface)
                    verticalRule(surface)
                    posterStat(value: "\(max(summary.totalHoursRounded, 1))", label: AppStrings.rewind2026StatHours(language), surface: surface)
                    if summary.uniqueRegions > 0 {
                        verticalRule(surface)
                        posterStat(value: "\(summary.uniqueRegions)", label: AppStrings.rewind2026RegionsCount(language), surface: surface)
                    }
                }
                .padding(.vertical, isSquare ? 12 : 15)

                RewindRule(surface: surface)

                // Bare 12-month architectural rhythm (on 9:16 & 4:5)
                if !isSquare {
                    HStack(alignment: .bottom, spacing: 5) {
                        ForEach(0..<12, id: \.self) { idx in
                            let val = summary.monthlyMetres[idx]
                            let isBest = summary.bestMonthIndex == idx && val > 0
                            let maxH: CGFloat = isStory ? 66 : 52
                            let h: CGFloat = val > 0 ? max(7, CGFloat(val / maxMonth) * maxH) : 2
                            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                                .fill(
                                    isBest
                                        ? surface.accent
                                        : (val > 0 ? surface.ink.opacity(0.85) : surface.ink.opacity(0.16))
                                )
                                .frame(maxWidth: .infinity)
                                .frame(height: h)
                        }
                    }
                    .frame(height: isStory ? 70 : 56, alignment: .bottom)
                    .padding(.top, 16)
                    .padding(.bottom, 14)

                    RewindRule(surface: surface)
                }

                // Vehicle of the year — bare typographic strip with crisp pixel sprite directly on canvas
                if let vehicle = summary.topVehicle {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(AppStrings.rewind2026VehicleOfYear(language))
                                .font(.inter(10.5, weight: .medium))
                                .foregroundStyle(surface.muted)
                            Text(vehicle.name)
                                .font(.inter(14.5, weight: .bold))
                                .foregroundStyle(surface.ink)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(vehicle.avatarImageName ?? "PixelCar")
                            .resizable()
                            .interpolation(.none)
                            .scaledToFit()
                            .frame(width: 56, height: 32)
                    }
                    .padding(.vertical, isSquare ? 10 : 13)
                }

                Spacer(minLength: 8)

                // Archival colophon footer
                HStack(alignment: .center) {
                    Text("2026 → 2027")
                        .font(.custom(Rewind2026Theme.pixelFontName, size: 8.5))
                        .foregroundStyle(surface.muted)
                    Spacer()
                    Text("trip-track.app")
                        .font(.inter(11.5, weight: .semibold))
                        .foregroundStyle(surface.muted)
                }
            }
            .padding(isSquare ? 22 : 26)
        }
    }

    private func posterStat(value: String, label: String, surface: Rewind2026Theme.Surface) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.inter(21, weight: .black).monospacedDigit())
                .tracking(-0.5)
                .foregroundStyle(surface.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.inter(10.5, weight: .medium))
                .foregroundStyle(surface.muted)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func verticalRule(_ surface: Rewind2026Theme.Surface) -> some View {
        Rectangle()
            .fill(surface.rule)
            .frame(width: 1, height: 32)
            .padding(.horizontal, 10)
    }
}

/// Slide 8: Shareable Poster Studio + quiet Rating & RU-storefront-safe Tip Jar (Warm Paper).
struct Rewind2026ShareSlide: View {
    let summary: Rewind2026Summary
    let onOpenTipJar: () -> Void
    let onDone: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @ObservedObject private var plusAccess = PlusAccess.shared

    @State private var format: RewindPosterFormat = .story9x16
    @State private var edition: RewindPosterEdition = .nightNavy
    @State private var shareImage: UIImage?
    @State private var showShareSheet = false
    @State private var savedFeedback = false

    var body: some View {
        let l = lang.language

        VStack(spacing: 14) {
            if summary.tier == .zeroTrips {
                zeroTripsOutro(l)
            } else {
                posterStudio(l)
            }

            Spacer(minLength: 4)

            // Quiet single-line footer actions — zero wrapping, generous tap targets
            HStack(spacing: 16) {
                Button {
                    Haptics.tap()
                    requestManualRating()
                } label: {
                    Text(AppStrings.rewind2026RateButton(l))
                        .font(.inter(14, weight: .semibold))
                        .foregroundStyle(Rewind2026Theme.paperMuted)
                        .lineLimit(1)
                        .frame(minHeight: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if !plusAccess.storefrontHidesPlus {
                    Text("·")
                        .font(.inter(14, weight: .bold))
                        .foregroundStyle(Rewind2026Theme.paperRule)

                    Button {
                        Haptics.tap()
                        onOpenTipJar()
                    } label: {
                        Text(AppStrings.rewind2026SupportButton(l))
                            .font(.inter(14, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                            .lineLimit(1)
                            .frame(minHeight: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("rewind_2026_support_button")
                }

                Spacer(minLength: 8)

                Button {
                    Haptics.tap()
                    onDone()
                } label: {
                    Text(AppStrings.rewind2026Close(l))
                        .font(.inter(14, weight: .bold))
                        .foregroundStyle(Rewind2026Theme.paperInk)
                        .lineLimit(1)
                        .frame(minHeight: 36)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rewind_2026_done_button")
            }
            .padding(.bottom, 14)
        }
        .padding(.top, 14)
        .padding(.horizontal, 24)
        .sheet(isPresented: $showShareSheet) {
            if let shareImage {
                RewindActivityView(items: [shareImage])
            }
        }
    }

    @ViewBuilder
    private func posterStudio(_ l: LanguageManager.Language) -> some View {
        VStack(spacing: 14) {
            // Single compact toolbar: format chips on left + edition swatches on right
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(RewindPosterFormat.allCases) { option in
                        let selected = option == format
                        Button {
                            Haptics.selection()
                            withAnimation(.easeOut(duration: 0.2)) { format = option }
                        } label: {
                            Text(option.label)
                                .font(.inter(12.5, weight: .bold).monospacedDigit())
                                .foregroundStyle(selected ? Rewind2026Theme.paperBg : Rewind2026Theme.paperMuted)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    selected ? Rewind2026Theme.paperInk : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(Rewind2026Theme.paperInk.opacity(0.06), in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                Spacer()

                // Two tactile edition swatches (Night Navy vs Archival Paper)
                HStack(spacing: 8) {
                    ForEach(RewindPosterEdition.allCases) { ed in
                        let selected = ed == edition
                        Button {
                            Haptics.selection()
                            withAnimation(.easeOut(duration: 0.2)) { edition = ed }
                        } label: {
                            Circle()
                                .fill(ed.swatchColor)
                                .frame(width: 24, height: 24)
                                .overlay(
                                    Circle()
                                        .strokeBorder(
                                            selected ? AppTheme.accent : Rewind2026Theme.paperInk.opacity(0.24),
                                            lineWidth: selected ? 2.5 : 1
                                        )
                                )
                                .frame(width: 34, height: 34)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(ed == .nightNavy ? "Night edition" : "Paper edition")
                    }
                }
            }

            // Live poster preview framed like a physical print
            Rewind2026PosterCanvas(
                summary: summary,
                format: format,
                unit: distanceUnit,
                language: l,
                edition: edition
            )
            .frame(width: format.renderSize.width, height: format.renderSize.height)
            .scaleEffect(previewScale(for: format))
            .frame(
                width: format.renderSize.width * previewScale(for: format),
                height: format.renderSize.height * previewScale(for: format)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Rewind2026Theme.paperInk.opacity(0.14), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.14), radius: 18, y: 8)
            .frame(maxWidth: .infinity)

            // Primary Share + Secondary Save
            HStack(spacing: 10) {
                Button {
                    Haptics.tap()
                    if let img = renderPoster() {
                        shareImage = img
                        showShareSheet = true
                    }
                } label: {
                    Text(AppStrings.rewind2026ShareButton(l))
                        .font(.inter(15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(PressableCardStyle())
                .accessibilityIdentifier("rewind_2026_share_button")

                Button {
                    Haptics.tap()
                    if let img = renderPoster() {
                        UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                        withAnimation(.easeOut(duration: 0.2)) { savedFeedback = true }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                            withAnimation(.easeOut(duration: 0.2)) { savedFeedback = false }
                        }
                    }
                } label: {
                    Text(savedFeedback ? "✓" : AppStrings.rewind2026SaveButton(l))
                        .font(.inter(15, weight: .bold))
                        .foregroundStyle(Rewind2026Theme.paperInk)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(Rewind2026Theme.paperElevated, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Rewind2026Theme.paperInk.opacity(0.16), lineWidth: 1)
                        )
                }
                .buttonStyle(PressableCardStyle())
            }

            if savedFeedback {
                Text(AppStrings.rewind2026SavedToast(l))
                    .font(.inter(12.5, weight: .semibold))
                    .foregroundStyle(AppTheme.green)
                    .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private func zeroTripsOutro(_ l: LanguageManager.Language) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()

            Image(Rewind2026Theme.Art.winterHighway)
                .resizable()
                .interpolation(.none)
                .scaledToFill()
                .frame(height: 180)
                .frame(maxWidth: .infinity)
                .background(Rewind2026Theme.navyBg)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            Text("2027")
                .font(.custom(Rewind2026Theme.pixelFontName, size: 16))
                .foregroundStyle(AppTheme.accent)

            Text(AppStrings.rewind2026HappyNewYear(l))
                .font(.inter(32, weight: .black))
                .tracking(-0.8)
                .foregroundStyle(Rewind2026Theme.paperInk)
                .fixedSize(horizontal: false, vertical: true)

            Text(AppStrings.rewind2026CoverSubZero(l))
                .font(.inter(15.5, weight: .medium))
                .foregroundStyle(Rewind2026Theme.paperMuted)
                .lineSpacing(3.5)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
        }
    }

    private func previewScale(for format: RewindPosterFormat) -> CGFloat {
        switch format {
        case .story9x16: return 0.70
        case .post4x5: return 0.74
        case .square1x1: return 0.78
        }
    }

    @MainActor
    private func renderPoster() -> UIImage? {
        let canvas = Rewind2026PosterCanvas(
            summary: summary,
            format: format,
            unit: distanceUnit,
            language: lang.language,
            edition: edition
        )
        .frame(width: format.renderSize.width, height: format.renderSize.height)

        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 3.0
        return renderer.uiImage
    }

    private func requestManualRating() {
        if let scene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene {
            SKStoreReviewController.requestReview(in: scene)
        }
    }
}

private struct RewindActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
