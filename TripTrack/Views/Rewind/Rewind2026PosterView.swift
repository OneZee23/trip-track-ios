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

/// Pure, deterministic poster canvas used both for live preview and `ImageRenderer` export.
struct Rewind2026PosterCanvas: View {
    let summary: Rewind2026Summary
    let format: RewindPosterFormat
    let unit: DistanceUnit
    let language: LanguageManager.Language

    private var veteranBadge: Badge? {
        Badge.all.first { $0.id == "veteran_2026" }
    }

    var body: some View {
        let isCompact = format == .square1x1
        let distParts = Measure.distanceParts(metres: summary.totalMetres, unit: unit, lang: language)
        let maxMonth = max(summary.monthlyMetres.max() ?? 1, 1)

        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 11/255, green: 16/255, blue: 30/255),
                    Color(red: 22/255, green: 31/255, blue: 54/255),
                    Color(red: 44/255, green: 26/255, blue: 32/255),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Crisp decorative pixel snowflakes baked into the exported poster
            Canvas { context, size in
                let pts: [(Double, Double, CGFloat, Double)] = [
                    (0.10, 0.12, 3, 0.45), (0.26, 0.08, 2, 0.35), (0.48, 0.14, 2, 0.30),
                    (0.72, 0.10, 3, 0.50), (0.88, 0.18, 2, 0.40), (0.16, 0.34, 2, 0.25),
                    (0.84, 0.38, 3, 0.35), (0.91, 0.66, 2, 0.28), (0.12, 0.76, 2, 0.25),
                    (0.78, 0.84, 2, 0.30), (0.34, 0.88, 3, 0.25),
                ]
                for (rx, ry, s, a) in pts {
                    let rect = CGRect(x: floor(size.width * rx), y: floor(size.height * ry), width: s, height: s)
                    context.fill(Path(rect), with: .color(.white.opacity(a)))
                }
            }

            VStack(alignment: .leading, spacing: isCompact ? 12 : 18) {
                // Header
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TRIPTRACK")
                            .font(.custom(Rewind2026Theme.pixelFontName, size: 11))
                            .foregroundStyle(AppTheme.accent)
                        Text(AppStrings.rewind2026PosterTitle(language))
                            .font(.inter(15, weight: .bold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    Spacer()
                    if summary.eligibleForVeteran2026, let badge = veteranBadge {
                        BadgeArt(badge: badge, side: isCompact ? 34 : 42, state: .unlocked)
                    } else {
                        Text("2026")
                            .font(.custom(Rewind2026Theme.pixelFontName, size: 13))
                            .foregroundStyle(.white)
                    }
                }

                Spacer(minLength: 4)

                // Hero distance
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(distParts.value)
                            .font(.inter(isCompact ? 42 : 52, weight: .black).monospacedDigit())
                            .foregroundStyle(.white)
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        Text(distParts.unit)
                            .font(.inter(isCompact ? 18 : 22, weight: .bold))
                            .foregroundStyle(AppTheme.accent)
                    }

                    if let name = summary.displayName {
                        Text(name)
                            .font(.inter(13, weight: .semibold))
                            .foregroundStyle(Rewind2026Theme.iceBlue)
                    }
                }

                // 3 compact stat chips
                HStack(spacing: 8) {
                    posterPill(value: "\(summary.tripCount)", label: AppStrings.rewind2026StatTrips(language))
                    posterPill(value: "\(max(summary.totalHoursRounded, 1))", label: AppStrings.rewind2026StatHours(language))
                    if summary.uniqueRegions > 0 {
                        posterPill(value: "\(summary.uniqueRegions)", label: AppStrings.rewind2026RegionsCount(language))
                    }
                }

                // Mini 12-month sparkline (full height on 9:16 & 4:5)
                if !isCompact {
                    HStack(alignment: .bottom, spacing: 5) {
                        ForEach(0..<12, id: \.self) { idx in
                            let val = summary.monthlyMetres[idx]
                            let isBest = summary.bestMonthIndex == idx && val > 0
                            let h = val > 0 ? max(8, CGFloat(val / maxMonth) * 64) : 4
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(isBest ? AppTheme.accent : Color.white.opacity(val > 0 ? 0.55 : 0.16))
                                .frame(maxWidth: .infinity)
                                .frame(height: h)
                        }
                    }
                    .frame(height: 68, alignment: .bottom)
                    .padding(12)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                if let vehicle = summary.topVehicle {
                    HStack(spacing: 10) {
                        Image(vehicle.avatarImageName ?? "PixelCar")
                            .resizable()
                            .interpolation(.none)
                            .scaledToFit()
                            .frame(width: 40, height: 26)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(AppStrings.rewind2026VehicleOfYear(language))
                                .font(.inter(10, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.58))
                            Text(vehicle.name)
                                .font(.inter(13.5, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }

                Spacer(minLength: 4)

                // Footer watermark
                HStack {
                    Text("2026 → 2027")
                        .font(.custom(Rewind2026Theme.pixelFontName, size: 9))
                        .foregroundStyle(.white.opacity(0.55))
                    Spacer()
                    Text("trip-track.app")
                        .font(.inter(11.5, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .padding(isCompact ? 20 : 24)
        }
    }

    private func posterPill(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.inter(18, weight: .bold).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.inter(10.5, weight: .medium))
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Slide 8: Shareable Poster Studio + gentle Rating & RU-storefront-safe Tip Jar.
struct Rewind2026ShareSlide: View {
    let summary: Rewind2026Summary
    let onOpenTipJar: () -> Void
    let onDone: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @ObservedObject private var plusAccess = PlusAccess.shared

    @State private var format: RewindPosterFormat = .story9x16
    @State private var shareImage: UIImage?
    @State private var showShareSheet = false
    @State private var savedFeedback = false

    var body: some View {
        let l = lang.language

        VStack(spacing: 14) {
            Spacer(minLength: 4)

            if summary.tier == .zeroTrips {
                zeroTripsOutro(l)
            } else {
                posterStudio(l)
            }

            // Gentle optional rating + storefront-gated Tip Jar row
            HStack(spacing: 10) {
                Button {
                    Haptics.tap()
                    requestManualRating()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Rewind2026Theme.goldAccent)
                        Text(AppStrings.rewind2026RateButton(l))
                            .font(.inter(12.5, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.88))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Rewind2026Theme.frostSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(PressableCardStyle())

                if !plusAccess.storefrontHidesPlus {
                    Button {
                        Haptics.tap()
                        onOpenTipJar()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(AppTheme.accent)
                            Text(AppStrings.rewind2026SupportButton(l))
                                .font(.inter(12.5, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.88))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Rewind2026Theme.frostSurface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(PressableCardStyle())
                }
            }

            Button {
                Haptics.tap()
                onDone()
            } label: {
                Text(AppStrings.rewind2026Close(l))
                    .font(.inter(14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.72))
                    .padding(.vertical, 6)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 10)
        }
        .padding(.horizontal, 22)
        .sheet(isPresented: $showShareSheet) {
            if let shareImage {
                RewindActivityView(items: [shareImage])
            }
        }
    }

    @ViewBuilder
    private func posterStudio(_ l: LanguageManager.Language) -> some View {
        RewindEyebrow(text: AppStrings.rewind2026ShareEyebrow(l), tint: AppTheme.accent)

        // Format picker pills (9:16 / 4:5 / 1:1)
        HStack(spacing: 6) {
            ForEach(RewindPosterFormat.allCases) { item in
                Button {
                    Haptics.selection()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                        format = item
                    }
                } label: {
                    Text(item.label)
                        .font(.inter(12, weight: .bold).monospacedDigit())
                        .foregroundStyle(format == item ? .white : .white.opacity(0.62))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(
                            Capsule().fill(format == item ? AppTheme.accent : Color.white.opacity(0.10))
                        )
                }
                .buttonStyle(.plain)
            }
        }

        // Live scaled poster preview
        Rewind2026PosterCanvas(
            summary: summary,
            format: format,
            unit: distanceUnit,
            language: l
        )
        .aspectRatio(format.aspectRatio, contentMode: .fit)
        .frame(maxHeight: 350)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.45), radius: 22, y: 10)

        // Share & Save row
        HStack(spacing: 10) {
            Button {
                Haptics.tap()
                if let img = renderPosterImage(l) {
                    shareImage = img
                    showShareSheet = true
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 14, weight: .bold))
                    Text(AppStrings.rewind2026ShareButton(l))
                        .font(.inter(14.5, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(PressableCardStyle())
            .accessibilityIdentifier("rewind_2026_share_button")

            Button {
                Haptics.tap()
                if let img = renderPosterImage(l) {
                    UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                    Haptics.success()
                    withAnimation { savedFeedback = true }
                    Task {
                        try? await Task.sleep(for: .seconds(2.2))
                        await MainActor.run { withAnimation { savedFeedback = false } }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: savedFeedback ? "checkmark" : "arrow.down.to.line")
                        .font(.system(size: 14, weight: .bold))
                    Text(AppStrings.rewind2026SaveButton(l))
                        .font(.inter(14, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(PressableCardStyle())
        }

        if savedFeedback {
            Text(AppStrings.rewind2026SavedToast(l))
                .font(.inter(12, weight: .semibold))
                .foregroundStyle(AppTheme.green)
                .transition(.opacity)
        }
    }

    @ViewBuilder
    private func zeroTripsOutro(_ l: LanguageManager.Language) -> some View {
        Spacer()
        Image("PixelCar")
            .resizable()
            .interpolation(.none)
            .scaledToFit()
            .frame(width: 112, height: 68)
            .shadow(color: AppTheme.accent.opacity(0.4), radius: 16, y: 6)

        Text("2027")
            .font(.custom(Rewind2026Theme.pixelFontName, size: 40))
            .foregroundStyle(.white)

        Text(AppStrings.rewind2026HappyNewYear(l))
            .font(.inter(24, weight: .black))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
        Spacer()
    }

    @MainActor
    private func renderPosterImage(_ l: LanguageManager.Language) -> UIImage? {
        let size = format.renderSize
        let canvas = Rewind2026PosterCanvas(
            summary: summary,
            format: format,
            unit: distanceUnit,
            language: l
        )
        .frame(width: size.width, height: size.height)

        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 3.0
        renderer.proposedSize = ProposedViewSize(size)
        return renderer.uiImage
    }

    private func requestManualRating() {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })
        guard let scene else { return }
        SKStoreReviewController.requestReview(in: scene)
    }
}

private struct RewindActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
