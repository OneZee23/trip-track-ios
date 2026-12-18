import SwiftUI

struct Rewind2026View: View {
    let tripManager: TripManager
    let vehicles: [Vehicle]
    let displayName: String?

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var lang: LanguageManager
    @State private var summary: Rewind2026Summary?

    var body: some View {
        Group {
            if let summary {
                Rewind2026Stories(summary: summary)
            } else {
                ZStack(alignment: .topTrailing) {
                    Rewind2026Theme.Surface.winter.background.ignoresSafeArea()
                    ProgressView().tint(.white).frame(maxWidth: .infinity, maxHeight: .infinity)
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark").frame(width: 44, height: 44)
                    }
                    .foregroundStyle(.white)
                    .padding()
                    .accessibilityLabel(AppStrings.close(lang.language))
                }
            }
        }
        .task {
            guard summary == nil else { return }
            summary = await Rewind2026Summary.load(
                tripManager: tripManager, vehicles: vehicles, displayName: displayName)
        }
    }
}

struct Rewind2026Stories: View {
    enum Slide: String, Hashable {
        case cover, numbers, atlas, highlight, vehicle, gift, community, plans, thanks

        var surface: Rewind2026Theme.Surface {
            switch self {
            case .cover, .plans: return .winter
            case .atlas, .gift: return .nightNavy
            case .numbers: return .warmPaper
            case .highlight: return .peach
            case .vehicle, .thanks: return .ice
            case .community: return .mint
            }
        }

        static func deck(for summary: Rewind2026Summary) -> [Self] {
            var result: [Self] = [.cover]
            if summary.tripCount > 0 {
                result.append(.numbers)
                if summary.hasTimelapseRoutes { result.append(.atlas) }
                if summary.tier == .full {
                    result.append(.highlight)
                    if summary.topVehicle != nil { result.append(.vehicle) }
                }
                result.append(.gift)
            }
            result += [.community, .plans, .thanks]
            return result
        }
    }

    let summary: Rewind2026Summary
    let slides: [Slide]
    @State private var index: Int
    @State private var showPoster = false
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(summary: Rewind2026Summary, start: Slide = .cover) {
        self.summary = summary
        let slides = Slide.deck(for: summary)
        self.slides = slides
        _index = State(initialValue: slides.firstIndex(of: start) ?? 0)
    }

    private var slide: Slide { slides[index] }
    private var surface: Rewind2026Theme.Surface { slide.surface }

    var body: some View {
        VStack(spacing: 0) {
            header
            page
                .id(slide)
                .transition(.opacity)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("rewind_page_\(slide.rawValue)")
            controls
        }
        .foregroundStyle(surface.ink)
        .background(surface.background.ignoresSafeArea())
        .preferredColorScheme(surface.preferredScheme)
        .simultaneousGesture(swipes)
        .task(id: slide) {
            if slide == .gift, summary.eligibleForVeteran2026, BadgeManager.unlock(id: "veteran_2026") != nil {
                Haptics.success()
            }
        }
        .sheet(isPresented: $showPoster) {
            Rewind2026ShareSlide(summary: summary)
                .environmentObject(lang)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("rewind_2026_screen")
    }

    private var header: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                ForEach(slides.indices, id: \.self) { i in
                    Capsule().fill(surface.ink.opacity(i <= index ? 0.94 : 0.19)).frame(height: 3)
                }
            }
            .accessibilityHidden(true)

            HStack(spacing: 9) {
                Image("poster_car").resizable().interpolation(.none).scaledToFit().frame(width: 25)
                    .accessibilityHidden(true)
                Text(verbatim: "TripTrack").font(.inter(15, weight: .black)).tracking(-0.6)
                Text(verbatim: "\(index + 1) / \(slides.count)")
                    .font(.inter(13, weight: .medium).monospacedDigit())
                    .foregroundStyle(surface.muted)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .padding(.trailing, -10)
                .accessibilityLabel(AppStrings.close(lang.language))
                .accessibilityIdentifier("rewind_2026_close")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }

    @ViewBuilder
    private var page: some View {
        switch slide {
        case .cover: Rewind2026CoverSlide(summary: summary)
        case .numbers: Rewind2026NumbersSlide(summary: summary)
        case .atlas: Rewind2026AtlasSlide(summary: summary)
        case .highlight: Rewind2026HighlightSlide(summary: summary)
        case .vehicle:
            if let vehicle = summary.topVehicle { Rewind2026VehicleSlide(vehicle: vehicle, summary: summary) }
        case .gift: Rewind2026GiftSlide()
        case .community: Rewind2026CommunitySlide()
        case .plans: Rewind2026Plans2027Slide()
        case .thanks: Rewind2026ThanksSlide(summary: summary)
        }
    }

    private var controls: some View {
        let last = slide == .thanks
        let l = lang.language
        return VStack(spacing: 8) {
            if (last || slide == .atlas) && summary.tripCount > 0 {
                Button {
                    showPoster = true
                } label: {
                    Label(AppStrings.rewind2026ShareEyebrow(l), systemImage: "square.and.arrow.up")
                        .font(.inter(16, weight: .bold))
                        .foregroundStyle(surface.accent)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityIdentifier("rewind_open_poster")
            }
            HStack(spacing: 10) {
                if index > 0 {
                    roundButton("arrow.left", name: AppStrings.back(l)) { move(to: index - 1) }
                        .accessibilityIdentifier("rewind_back")
                }
                if last {
                    roundButton("arrow.counterclockwise", name: AppStrings.rewindReplay(l)) { move(to: 0) }
                        .accessibilityIdentifier("rewind_replay")
                }
                Button {
                    if last { dismiss() } else { move(to: index + 1) }
                } label: {
                    HStack(spacing: 10) {
                        Text(buttonTitle)
                        Image(systemName: last ? "checkmark" : "arrow.right")
                    }
                    .font(.inter(17, weight: .bold))
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .foregroundStyle(surface.isDark ? surface.background : Color.white)
                    .background(surface.isDark ? surface.ink : surface.accent, in: Capsule())
                }
                .accessibilityIdentifier(last ? "rewind_2026_done_button" : "rewind_next")
            }
        }
        .buttonStyle(PressableCardStyle())
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
    }

    private var buttonTitle: String {
        switch slide {
        case .cover: return AppStrings.rewind2026BannerOpen(lang.language)
        case .thanks: return AppStrings.rewind2026Close(lang.language)
        default: return AppStrings.onboardingContinue(lang.language)
        }
    }

    private func roundButton(_ symbol: String, name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 19, weight: .medium))
                .frame(width: 52, height: 52)
                .overlay(Circle().strokeBorder(surface.ink.opacity(0.32)))
                .contentShape(Circle())
        }
        .accessibilityLabel(name)
    }

    private var swipes: some Gesture {
        DragGesture(minimumDistance: 24).onEnded { value in
            let delta = value.translation
            guard abs(delta.width) > 44, abs(delta.width) > abs(delta.height) * 1.4 else { return }
            move(to: index + (delta.width < 0 ? 1 : -1))
        }
    }

    private func move(to destination: Int) {
        guard slides.indices.contains(destination), index != destination else { return }
        Haptics.selection()
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.21)) { index = destination }
    }
}
