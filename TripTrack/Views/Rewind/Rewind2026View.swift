import SwiftUI

/// Full-screen Rewind 2026 road-journal experience.
///
/// Alternates TripTrack's two authentic materials — Night Navy (`#0C1122`) for
/// 16-bit pixel-art vignettes & maps, and Archival Warm Paper (`#F4EFE6`) for
/// Swiss odometer figures, thank-you letter, 2027 roadmap, and share studio.
struct Rewind2026View: View {
    let summary: Rewind2026Summary
    let tripManager: TripManager

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    enum SlideKind: Hashable {
        case cover
        case numbers
        case atlas
        case highlight
        case gift
        case thanks
        case plans2027
        case share

        var surface: Rewind2026Theme.Surface {
            switch self {
            case .cover, .atlas, .highlight, .gift:
                return .nightNavy
            case .numbers, .thanks, .plans2027, .share:
                return .warmPaper
            }
        }
    }

    @State private var currentIndex = 0
    @State private var slideProgress: Double = 0
    @State private var isHolding = false
    @State private var dragOffset: CGFloat = 0
    @State private var showTimelapse2026 = false
    @State private var showTipJar = false
    @State private var didUnlockVeteran = false

    private let slideDuration: TimeInterval = 7.0
    private let tickInterval: TimeInterval = 0.05

    private var slides: [SlideKind] {
        switch summary.tier {
        case .zeroTrips:
            return [.cover, .thanks, .plans2027, .share]
        case .starter:
            var list: [SlideKind] = [.cover, .numbers]
            if summary.hasTimelapseRoutes { list.append(.atlas) }
            list.append(contentsOf: [.gift, .thanks, .plans2027, .share])
            return list
        case .full:
            return [.cover, .numbers, .atlas, .highlight, .gift, .thanks, .plans2027, .share]
        }
    }

    private var activeSlide: SlideKind {
        slides[max(0, min(currentIndex, slides.count - 1))]
    }

    private var activeSurface: Rewind2026Theme.Surface {
        activeSlide.surface
    }

    /// Pause auto-advance on interactive slides (Atlas Timelapse, Plans, Share) or under VoiceOver / Reduce Motion.
    private var shouldAutoAdvance: Bool {
        guard !isHolding, !showTimelapse2026, !showTipJar, !reduceMotion, !voiceOverEnabled else {
            return false
        }
        switch activeSlide {
        case .cover, .numbers, .highlight, .gift, .thanks:
            return true
        case .atlas, .plans2027, .share:
            return false
        }
    }

    var body: some View {
        ZStack {
            activeSurface.background
                .ignoresSafeArea()
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.28), value: activeSurface)

            // Tap zones behind interactive controls (left 30% back, right 70% next)
            GeometryReader { geo in
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { location in
                        if location.x < geo.size.width * 0.30 {
                            goBack()
                        } else {
                            goNext()
                        }
                    }
                    .onLongPressGesture(minimumDuration: 0.2, pressing: { pressing in
                        isHolding = pressing
                    }, perform: {})
            }
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 18)
                    .padding(.top, 10)

                slideContent(activeSlide)
                    .id(currentIndex)
                    .transition(.opacity)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .offset(y: max(0, dragOffset))
        .gesture(
            DragGesture(minimumDistance: 24)
                .onChanged { value in
                    if value.translation.height > 0 && abs(value.translation.height) > abs(value.translation.width) {
                        dragOffset = value.translation.height
                    }
                }
                .onEnded { value in
                    if value.translation.height > 120 {
                        dismiss()
                    } else {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.88)) {
                            dragOffset = 0
                        }
                    }
                }
        )
        .statusBarHidden(false)
        .preferredColorScheme(activeSurface.preferredScheme)
        .task(id: currentIndex) {
            slideProgress = 0
            if activeSlide == .gift {
                unlockVeteranBadgeIfNeeded()
            }
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                guard !Task.isCancelled else { return }
                guard shouldAutoAdvance else { continue }
                slideProgress += tickInterval / slideDuration
                if slideProgress >= 1.0 {
                    goNext()
                    return
                }
            }
        }
        .fullScreenCover(isPresented: $showTimelapse2026) {
            AtlasTimelapseView(
                mapViewModel: MyMapViewModel.shared,
                tripManager: tripManager,
                year: 2026,
                cameraRect: nil,
                appearance: AtlasMapAppearance.saved,
                captionTag: "2026",
                endCardLine: AppStrings.rewind2026PosterTitle(lang.language)
            )
            .environmentObject(lang)
        }
        .sheet(isPresented: $showTipJar) {
            TipJarSheet()
                .environmentObject(lang)
                .presentationDetents([.medium])
        }
        .accessibilityIdentifier("rewind_2026_screen")
    }

    private var topBar: some View {
        VStack(spacing: 12) {
            RewindProgressBar(
                count: slides.count,
                currentIndex: currentIndex,
                progress: shouldAutoAdvance ? slideProgress : 1.0,
                surface: activeSurface
            )

            HStack(alignment: .center) {
                HStack(spacing: 6) {
                    Text("TRIPTRACK")
                        .font(.custom(Rewind2026Theme.pixelFontName, size: 9))
                        .foregroundStyle(activeSurface.ink)
                    Text("2026")
                        .font(.inter(12, weight: .bold).monospacedDigit())
                        .foregroundStyle(activeSurface.accent)
                }

                Spacer()

                Button {
                    Haptics.tap()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(activeSurface.ink)
                        .frame(width: 34, height: 34)
                        .background(activeSurface.ink.opacity(0.08), in: Circle())
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("rewind_2026_close")
            }
        }
    }

    @ViewBuilder
    private func slideContent(_ kind: SlideKind) -> some View {
        switch kind {
        case .cover:
            Rewind2026CoverSlide(summary: summary)
        case .numbers:
            Rewind2026NumbersSlide(summary: summary)
        case .atlas:
            Rewind2026AtlasSlide(summary: summary) {
                showTimelapse2026 = true
            }
        case .highlight:
            Rewind2026HighlightSlide(summary: summary)
        case .gift:
            Rewind2026GiftSlide()
        case .thanks:
            Rewind2026ThanksSlide(summary: summary)
        case .plans2027:
            Rewind2026Plans2027Slide()
        case .share:
            Rewind2026ShareSlide(
                summary: summary,
                onOpenTipJar: { showTipJar = true },
                onDone: { dismiss() }
            )
        }
    }

    private func goNext() {
        if currentIndex < slides.count - 1 {
            Haptics.selection()
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                currentIndex += 1
                slideProgress = 0
            }
        }
    }

    private func goBack() {
        if currentIndex > 0 {
            Haptics.selection()
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.22)) {
                currentIndex -= 1
                slideProgress = 0
            }
        } else {
            slideProgress = 0
        }
    }

    private func unlockVeteranBadgeIfNeeded() {
        guard summary.eligibleForVeteran2026, !didUnlockVeteran else { return }
        didUnlockVeteran = true
        _ = BadgeManager.unlock(id: "veteran_2026")
        Haptics.success()
    }
}
