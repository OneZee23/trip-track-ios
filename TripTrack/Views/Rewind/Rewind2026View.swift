import SwiftUI

/// Full-screen Spotify-Wrapped-style Stories experience for TripTrack 2026.
///
/// Supports tap left/right navigation, hold-to-pause, swipe-down to dismiss,
/// automatic Veteran 2026 badge unlock on the gift slide, direct 2026 Atlas
/// Fog Timelapse + 9:16 MP4 export launch, and shareable 2026 posters.
struct Rewind2026View: View {
    let summary: Rewind2026Summary
    let tripManager: TripManager

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    private enum SlideKind: Hashable {
        case cover
        case numbers
        case atlas
        case highlight
        case gift
        case thanks
        case plans2027
        case share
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
            Rewind2026Theme.gradient(for: currentIndex)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.45), value: currentIndex)

            RewindSnowBackdrop(flakeCount: 34, warmGlow: true)

            // Tap zones behind interactive buttons (left 30% back, right 70% next)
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
                    .padding(.horizontal, 16)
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
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                            dragOffset = 0
                        }
                    }
                }
        )
        .statusBarHidden(false)
        .preferredColorScheme(.dark)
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
                progress: shouldAutoAdvance ? slideProgress : 1.0
            )

            HStack {
                HStack(spacing: 6) {
                    Text("TRIPTRACK")
                        .font(.custom(Rewind2026Theme.pixelFontName, size: 9.5))
                        .foregroundStyle(AppTheme.accent)
                    Text("2026")
                        .font(.inter(12, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.65))
                }

                Spacer()

                Button {
                    Haptics.tap()
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.14), in: Circle())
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
            withAnimation(.easeInOut(duration: 0.22)) {
                currentIndex += 1
                slideProgress = 0
            }
        }
    }

    private func goBack() {
        if currentIndex > 0 {
            Haptics.selection()
            withAnimation(.easeInOut(duration: 0.22)) {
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
