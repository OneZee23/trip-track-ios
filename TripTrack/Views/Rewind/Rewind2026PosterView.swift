import Photos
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
}

/// One fixed-size composition for the preview, Photos and system sharing.
struct Rewind2026PosterCanvas: View {
    let summary: Rewind2026Summary
    let format: RewindPosterFormat
    let unit: DistanceUnit
    let language: LanguageManager.Language
    var edition: RewindPosterEdition = .nightNavy
    var includePrivateRoutes = false

    private var surface: Rewind2026Theme.Surface { edition.surface }
    private var story: Bool { format == .story9x16 }
    private var square: Bool { format == .square1x1 }

    var body: some View {
        let routes = summary.posterRoutes(includePrivate: includePrivateRoutes)
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Image("poster_car").resizable().interpolation(.none).scaledToFit().frame(width: 27)
                Text(verbatim: "TripTrack").font(.inter(16, weight: .black)).tracking(-0.7)
                Spacer()
                Text(verbatim: "2026")
                    .font(.custom(Rewind2026Theme.pixelFontName, size: 13)).foregroundStyle(surface.accent)
            }
            .padding(.horizontal, 23)
            .padding(.top, story ? 42 : 20)

            if routes.isEmpty {
                Image(Rewind2026Theme.Art.cover).resizable().scaledToFit()
                    .padding(.horizontal, 36).padding(.vertical, 12)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Rewind2026AtlasCanvas(routes: routes, surface: surface, language: language)
                    .padding(.vertical, story ? 10 : 3)
            }

            VStack(spacing: story ? 9 : 5) {
                Text(AppStrings.rewind2026PosterTitle(language))
                    .font(.inter(story ? 18 : 15, weight: .bold))
                    .foregroundStyle(surface.muted)
                Text(Measure.distance(metres: summary.posterMetres, unit: unit, lang: language))
                    .font(.inter(square ? 41 : 52, weight: .black))
                    .tracking(-2).lineLimit(1).minimumScaleFactor(0.6)
                let trips = Rewind2026Theme.trips(summary.tripCount, language)
                let time = Trip.formattedTimeHuman(summary.posterSeconds, lang: language)
                Text("\(trips) · \(time)")
                    .font(.inter(story ? 18 : 16, weight: .semibold))
                    .minimumScaleFactor(0.7).lineLimit(1)
                    .foregroundStyle(surface.accent)
                Text(verbatim: "trip-track.app")
                    .font(.inter(12, weight: .medium)).foregroundStyle(surface.muted)
                    .padding(.top, story ? 23 : 8)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, story ? 43 : 18)
        }
        .frame(width: format.renderSize.width, height: format.renderSize.height)
        .foregroundStyle(surface.ink)
        .background(surface.background)
        .environment(\.locale, language.locale)
        .environment(\.colorScheme, surface.preferredScheme)
    }
}

struct Rewind2026ShareSlide: View {
    let summary: Rewind2026Summary

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var plusAccess = PlusAccess.shared
    @State private var format: RewindPosterFormat
    @State private var edition: RewindPosterEdition
    @State private var privateChoice: Bool?
    @State private var shared: ShareItem?
    @State private var showTipJar = false
    @State private var saving = false
    @State private var toast: ToastItem?

    init(
        summary: Rewind2026Summary, format: RewindPosterFormat = .story9x16,
        edition: RewindPosterEdition = .nightNavy
    ) {
        self.summary = summary
        _format = State(initialValue: format)
        _edition = State(initialValue: edition)
    }

    private struct ShareItem: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    private var needsChoice: Bool {
        privateChoice == nil && summary.routes.contains(where: \.isPrivate)
    }

    private func canvas(includePrivateRoutes: Bool) -> Rewind2026PosterCanvas {
        Rewind2026PosterCanvas(
            summary: summary, format: format, unit: distanceUnit, language: lang.language,
            edition: edition, includePrivateRoutes: includePrivateRoutes)
    }

    var body: some View {
        let l = lang.language
        VStack(spacing: 10) {
            HStack {
                Text(AppStrings.rewind2026ShareEyebrow(l)).rewindTitle(23)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark").frame(width: 44, height: 44)
                }
                .accessibilityLabel(AppStrings.close(l))
                .accessibilityIdentifier("rewind_close_poster")
            }
            preview
            if needsChoice {
                privacyChoice(l)
            } else {
                options(l)
                actions(l)
                footer(l)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 6)
        .foregroundStyle(Rewind2026Theme.Surface.warmPaper.ink)
        .background(Rewind2026Theme.Surface.warmPaper.background.ignoresSafeArea())
        .preferredColorScheme(.light)
        .presentationDragIndicator(.visible)
        .toast(item: $toast)
        .sheet(item: $shared) { item in RewindActivityView(image: item.image) }
        .sheet(isPresented: $showTipJar) {
            TipJarSheet().environmentObject(lang).presentationDetents([.medium])
        }
    }

    private var preview: some View {
        GeometryReader { geo in
            let size = format.renderSize
            let scale = min(geo.size.width / size.width, geo.size.height / size.height)
            // While choosing, this is a local preview of the same Atlas as the story.
            canvas(includePrivateRoutes: privateChoice ?? true)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.black.opacity(0.1)))
                .shadow(color: Color.black.opacity(0.11), radius: 12, y: 4)
                .scaleEffect(scale)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
    }

    private func privacyChoice(_ l: LanguageManager.Language) -> some View {
        VStack(spacing: 10) {
            Text(AppStrings.rewindPrivateQuestion(l))
                .font(.inter(18, weight: .bold))
            Text(AppStrings.rewind2026TimelapseNote(l))
                .font(.inter(14, weight: .medium))
                .foregroundStyle(Rewind2026Theme.Surface.warmPaper.muted)
            HStack(spacing: 10) {
                ForEach([false, true], id: \.self) { include in
                    Button {
                        privateChoice = include
                    } label: {
                        Text(include ? AppStrings.optYes(l) : AppStrings.optNo(l))
                            .font(.inter(17, weight: .bold))
                            .frame(maxWidth: .infinity, minHeight: 49)
                            .overlay(Capsule().strokeBorder(AppTheme.accent))
                            .foregroundStyle(AppTheme.accent)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(PressableCardStyle())
                    .accessibilityIdentifier(include ? "rewind_include_private" : "rewind_exclude_private")
                }
            }
            .padding(.top, 6)
        }
        .multilineTextAlignment(.center)
        .padding(.bottom, 14)
    }

    private func options(_ l: LanguageManager.Language) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 12) {
                // The studio is always light, even when presented from a dark Atlas.
                // Keep both label colours explicit across the sheet's appearance change.
                HStack(spacing: 0) {
                    ForEach(RewindPosterFormat.allCases) { option in
                        let selected = option == format
                        Button {
                            guard !selected else { return }
                            Haptics.selection()
                            format = option
                        } label: {
                            Text(verbatim: option.label)
                                .font(.inter(15, weight: .bold).monospacedDigit())
                                .foregroundStyle(selected ? Color.white : Rewind2026Theme.Surface.warmPaper.ink)
                                .frame(maxWidth: .infinity, minHeight: 38)
                                .background(
                                    selected ? Rewind2026Theme.Surface.warmPaper.ink : Color.clear, in: Capsule()
                                )
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier("rewind_format_\(option.rawValue)")
                    }
                }
                .padding(.horizontal, 3)
                .background(Rewind2026Theme.Surface.warmPaper.ink.opacity(0.08), in: Capsule())
                .accessibilityElement(children: .contain)
                .accessibilityLabel(AppStrings.sharePosterPoster(l))
                ForEach(RewindPosterEdition.allCases) { choice in
                    Button {
                        Haptics.selection()
                        edition = choice
                    } label: {
                        Circle().fill(choice.surface.background)
                            .overlay(Circle().strokeBorder(Color.black.opacity(0.2)))
                            .frame(width: 27, height: 27)
                            .padding(3)
                            .overlay(Circle().strokeBorder(choice == edition ? AppTheme.accent : .clear, lineWidth: 2))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(choice == .nightNavy ? AppStrings.dark(l) : AppStrings.light(l))
                    .accessibilityAddTraits(choice == edition ? .isSelected : [])
                    .accessibilityIdentifier("rewind_\(choice.rawValue)")
                }
            }
            if summary.routes.contains(where: \.isPrivate) {
                Toggle(
                    AppStrings.rewindPrivateRoutes(l),
                    isOn: Binding(
                        get: { privateChoice == true }, set: { privateChoice = $0 }
                    )
                )
                .font(.inter(15, weight: .medium)).tint(AppTheme.accent)
                .accessibilityIdentifier("rewind_private_routes")
                .padding(.bottom, 6)
            }
        }
    }

    private func actions(_ l: LanguageManager.Language) -> some View {
        HStack(spacing: 10) {
            Button {
                if let image = render() { shared = ShareItem(image: image) }
            } label: {
                Label(AppStrings.share(l), systemImage: "square.and.arrow.up")
                    .frame(maxWidth: .infinity, minHeight: 49)
                    .foregroundStyle(.white).background(AppTheme.accent, in: Capsule())
            }
            .accessibilityIdentifier("rewind_2026_share_button")
            Button {
                guard !saving, let image = render() else { return }
                saving = true
                Task { await save(image, language: l) }
            } label: {
                Label(AppStrings.rewind2026SaveButton(l), systemImage: "arrow.down.to.line")
                    .padding(.horizontal, 14)
                    .frame(minHeight: 49)
                    .overlay(Capsule().strokeBorder(Color.black.opacity(0.18)))
            }
            .disabled(saving)
            .accessibilityIdentifier("rewind_save")
        }
        .font(.inter(15, weight: .bold))
        .lineLimit(1).minimumScaleFactor(0.75)
        .buttonStyle(PressableCardStyle())
    }

    private func footer(_ l: LanguageManager.Language) -> some View {
        HStack(spacing: 26) {
            Button {
                if let scene = UIApplication.shared.connectedScenes
                    .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene
                {
                    SKStoreReviewController.requestReview(in: scene)
                }
            } label: {
                Text(AppStrings.rewind2026RateButton(l)).frame(minHeight: 44)
            }
            if !plusAccess.storefrontHidesPlus {
                Button {
                    showTipJar = true
                } label: {
                    Text(AppStrings.rewind2026SupportButton(l)).frame(minHeight: 44)
                }
                .accessibilityIdentifier("rewind_2026_support_button")
            }
        }
        .font(.inter(14, weight: .semibold))
        .foregroundStyle(Rewind2026Theme.Surface.warmPaper.muted)
        .buttonStyle(PressableCardStyle())
    }

    @MainActor private func render() -> UIImage? {
        guard !needsChoice else { return nil }
        let renderer = ImageRenderer(content: canvas(includePrivateRoutes: privateChoice == true))
        renderer.scale = 3
        guard let image = renderer.uiImage else {
            toast = ToastItem(type: .error, message: AppStrings.exportFailed(lang.language))
            return nil
        }
        return image
    }

    @MainActor private func save(_ image: UIImage, language: LanguageManager.Language) async {
        defer { saving = false }
        let access = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard access == .authorized || access == .limited else {
            toast = ToastItem(type: .error, message: AppStrings.photoAccessAlertBody(language))
            return
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }
            Haptics.success()
            toast = ToastItem(type: .success, message: AppStrings.rewind2026SavedToast(language))
        } catch {
            Haptics.error()
            toast = ToastItem(type: .error, message: AppStrings.exportFailed(language))
        }
    }
}

private struct RewindActivityView: UIViewControllerRepresentable {
    let image: UIImage
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [image], applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
