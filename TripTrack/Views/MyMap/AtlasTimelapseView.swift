import MapKit
import SwiftUI

private final class TimelapseCameraBox {
    var rect: MKMapRect?
}

struct AtlasTimelapseView: View {
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model: AtlasTimelapseModel
    @State private var chromeVisible = true
    @State private var dateLabel = ""
    @State private var chromeTask: Task<Void, Never>?
    /// Ролик собирается: доля готовых кадров. `nil` — не собирается.
    @State private var exportProgress: Double?
    @State private var exportTask: Task<Void, Never>?
    @State private var toast: ToastItem?
    @State private var cameraBox = TimelapseCameraBox()

    private let initialCameraRect: MKMapRect?
    private let appearance: AtlasMapAppearance
    private let captionTag: String?
    private let endCardOverride: String?

    init(mapViewModel: MyMapViewModel, tripManager: TripManager,
         focusedTripID: UUID? = nil, year: Int? = nil, cameraRect: MKMapRect?,
         appearance: AtlasMapAppearance, captionTag: String? = nil, endCardLine: String? = nil) {
        _model = StateObject(wrappedValue: AtlasTimelapseModel(
            mapViewModel: mapViewModel, tripManager: tripManager,
            focusedTripID: focusedTripID, year: year))
        initialCameraRect = cameraRect
        self.appearance = appearance
        self.captionTag = captionTag
        self.endCardOverride = endCardLine
    }

    init(timelineTrips: [FogTimelineTrip], appearance: AtlasMapAppearance, captionTag: String, endCardLine: String) {
        _model = StateObject(wrappedValue: AtlasTimelapseModel(timelineTrips: timelineTrips))
        initialCameraRect = nil
        self.appearance = appearance
        self.captionTag = captionTag
        endCardOverride = endCardLine
    }

    var body: some View {
        ZStack {
            AtlasTimelapseMapRepresentable(
                cameraRect: FogTimelineFactory.camera(viewport: initialCameraRect,
                                                      routes: model.routeRect),
                appearance: appearance,
                mesh: model.mesh,
                cutoff: model.cutoff,
                glowWindow: model.glowWindow,
                glowGain: reduceMotion ? 0 : model.glowGain,
                glowFloor: model.glowFloor,
                onTap: { revealChrome() },
                onVisibleMapRectChange: { rect in
                    if rect.width > 0, rect.height > 0 { cameraBox.rect = rect }
                })
                .ignoresSafeArea()

            if model.isLoading {
                ProgressView()
                    .tint(AtlasTheme.ink)
                    .padding(18)
                    .atlasGlass(Circle())
                    .accessibilityIdentifier("atlas_timelapse_loading")
            }

            // Дата, пройденное и знак TripTrack видны всегда, и во время проигрывания тоже:
            // это то, что попадает в запись экрана. Пропадают только кнопки и перемотка.
            VStack(spacing: 12) {
                Spacer()
                if let exportProgress {
                    exportBar(exportProgress)
                        .padding(.horizontal, 16)
                        .transition(.opacity)
                } else if chromeVisible, model.isPrepared {
                    scrubber
                        .padding(.horizontal, 16)
                        .transition(.opacity)
                }
                HStack(alignment: .bottom) {
                    if !dateLabel.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(dateLabel)
                                .font(AppType.meta)
                                .foregroundStyle(AtlasTheme.secondary)
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(Measure.distance(km: model.openedKm, unit: distanceUnit,
                                                      lang: lang.language, style: .adaptive))
                                    .font(AppType.statValue)
                                    .foregroundStyle(AtlasTheme.ink)
                                    .contentTransition(.numericText())
                                Text((captionTag ?? AppStrings.atlasTotalShort(lang.language)).uppercased(lang.language))
                                    .font(AppType.statCaption)
                                    .foregroundStyle(AtlasTheme.secondary)
                            }
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("atlas_timelapse_counter")
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .atlasGlass(RoundedRectangle(cornerRadius: AtlasTheme.cardRadius, style: .continuous))
                    }
                    Spacer()
                    Text("TripTrack")
                        .font(AppType.chipActive)
                        .tracking(0.2)
                        .foregroundStyle(AtlasTheme.accent)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .atlasGlass(Capsule())
                        .accessibilityIdentifier("atlas_timelapse_wordmark")
                }
                .padding(.horizontal, 16)
                .allowsHitTesting(false)
            }
            .padding(.bottom, 52)

            if chromeVisible {
                chrome
                    .transition(.opacity)
            }
        }
        .background(AtlasTheme.background)
        .statusBarHidden(true)
        // `.contain`: без него имя корня перебивает имена кнопок и подписей внутри
        // (та же ловушка, что в CLAUDE.md про контейнеры SwiftUI).
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("atlas_timelapse_screen")
        .task {
            model.setReduceMotion(reduceMotion)
            updateDateLabel()
            await model.prepare()
        }
        .onChange(of: reduceMotion) { _, value in model.setReduceMotion(value) }
        .onChange(of: voiceOverEnabled) { _, enabled in
            if enabled {
                chromeTask?.cancel()
                chromeTask = nil
                chromeVisible = true
            }
        }
        .onChange(of: model.currentDate) { _, _ in updateDateLabel() }
        .onChange(of: lang.language) { _, _ in updateDateLabel() }
        .onChange(of: model.isPlaying) { _, playing in
            if playing { scheduleChromeFade() } else { revealChromeAfterFinish() }
        }
        .onDisappear { model.close(); chromeTask?.cancel(); exportTask?.cancel() }
        .toast(item: $toast)
    }

    private var chrome: some View {
        VStack {
            HStack(alignment: .top) {
                if model.hasFocusedTrip, !model.revealsNothing {
                    Button {
                        revealChrome()
                        Task { await model.setWholeAtlas(!model.showsWholeAtlas) }
                    } label: {
                        Label(AppStrings.timelapseWholeAtlas(lang.language),
                              systemImage: model.showsWholeAtlas ? "checkmark.circle.fill" : "globe.europe.africa")
                            .font(AppType.chip)
                            .foregroundStyle(AtlasTheme.ink)
                            .padding(.horizontal, 14)
                            .frame(height: 44)
                            .atlasGlass(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("atlas_timelapse_whole_atlas")
                }
                Spacer()
                HStack(spacing: 8) {
                    chromeButton(
                        model.isPlaying ? "pause.fill" : "play.fill",
                        label: model.isPlaying ? AppStrings.pauseAction(lang.language)
                            : AppStrings.resumeAction(lang.language),
                        id: "atlas_timelapse_play_pause") {
                            revealChrome()
                            model.isPlaying ? model.pause() : model.play()
                        }
                    chromeButton("backward.end.fill", label: AppStrings.timelapseReplay(lang.language),
                                 id: "atlas_timelapse_replay") {
                        revealChrome()
                        model.replay()
                        model.play()
                    }
                    if !model.revealsNothing {
                        chromeButton("square.and.arrow.up", label: AppStrings.timelapseSaveVideo(lang.language),
                                     id: "atlas_timelapse_export") { startExport() }
                            .disabled(exportProgress != nil || !model.isPrepared)
                    }
                    chromeButton("xmark", label: AppStrings.close(lang.language),
                                 id: "atlas_timelapse_close") { dismiss() }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            Spacer()
        }
        .padding(.top, 0)
    }

    /// Перемотка: палец ведёт линию сам, и рисунок проявляется ровно под ним. Пока
    /// палец на полосе, проигрывание стоит.
    private var scrubber: some View {
        GeometryReader { geo in
            let inset: CGFloat = 18
            let width = max(geo.size.width - inset * 2, 1)
            let drawn = CGFloat(model.drawnFraction)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(AtlasTheme.secondary.opacity(0.28))
                    .frame(height: 4)
                Capsule()
                    .fill(AtlasTheme.accent)
                    .frame(width: max(4, width * drawn), height: 4)
                Circle()
                    .fill(Color.white)
                    .frame(width: 18, height: 18)
                    .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                    .offset(x: width * drawn - 9)
            }
            .padding(.horizontal, inset)
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                model.scrub(to: Double((value.location.x - inset) / width))
            })
        }
        .frame(height: 44)
        .atlasGlass(Capsule())
        .accessibilityElement()
        .accessibilityLabel(AppStrings.timelapseScrub(lang.language))
        .accessibilityValue(model.drawnFraction.formatted(
            .percent.precision(.fractionLength(0)).locale(lang.language.locale)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: model.scrub(to: model.drawnFraction + 0.1)
            case .decrement: model.scrub(to: model.drawnFraction - 0.1)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("atlas_timelapse_scrubber")
    }

    /// Ролик собирается: что происходит, сколько готово и как остановить. Стоит на месте
    /// перемотки — пока файл пишется, водить линию незачем.
    private func exportBar(_ value: Double) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text(AppStrings.timelapseExporting(lang.language) + " · "
                     + value.formatted(.percent.precision(.fractionLength(0)).locale(lang.language.locale)))
                    .font(AppType.meta)
                    .foregroundStyle(AtlasTheme.ink)
                    .monospacedDigit()
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(AtlasTheme.secondary.opacity(0.28))
                        Capsule().fill(AtlasTheme.accent)
                            .frame(width: max(4, geo.size.width * CGFloat(value)))
                    }
                }
                .frame(height: 4)
            }
            Button { exportTask?.cancel() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(AtlasTheme.ink)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppStrings.cancel(lang.language))
            .accessibilityIdentifier("atlas_timelapse_export_cancel")
        }
        .padding(.leading, 18)
        .padding(.trailing, 6)
        .frame(height: 56)
        .atlasGlass(Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("atlas_timelapse_export_progress")
    }

    /// Ролик — тот же кадр, что на экране: та же камера, те же мгла и стиль. Сначала
    /// снимок карты (он из сети), потом кадры вне главного потока, потом «Поделиться».
    private func startExport() {
        guard exportTask == nil, let mesh = model.mesh, !mesh.isEmpty,
              let camera = cameraBox.rect ?? FogTimelineFactory.camera(viewport: initialCameraRect,
                                                                       routes: model.routeRect) else { return }
        model.pause()
        revealChrome()
        let clock = model.clock
        let job = AtlasTimelapseExporter.Job(
            mesh: mesh,
            camera: AtlasTimelapseExporter.videoRect(around: camera),
            palette: appearance.usesDarkFog ? .night : .mist,
            cells: appearance.usesCells,
            // Ролик смотрят на чужих телефонах, с их настройками: «Уменьшение движения»
            // этого телефона в файл не уезжает.
            clock: TimelapseClock(playbackStart: clock.playbackStart, playbackEnd: clock.playbackEnd,
                                  duration: clock.duration, reduceMotion: false),
            language: lang.language,
            unit: distanceUnit,
            captionTag: captionTag)
        let language = lang.language
        let endCardLine = endCardOverride ?? AppStrings.timelapseEndCard(language)
        let foreground = AtlasTimelapseExporter.ForegroundGate()
        withAnimation(.easeOut(duration: 0.2)) { exportProgress = 0 }
        exportTask = Task {
            defer {
                exportTask = nil
                withAnimation(.easeOut(duration: 0.2)) { exportProgress = nil }
            }
            guard let background = await AtlasTimelapseExporter.snapshot(
                of: job.camera, foreground: foreground) else {
                if !Task.isCancelled {
                    toast = ToastItem(type: .error, message: AppStrings.timelapseExportNoMap(language))
                }
                return
            }
            do {
                let url = try await AtlasTimelapseExporter.export(
                    job, background: background, endCardLine: endCardLine, foreground: foreground
                ) { value in
                    Task { @MainActor in
                        // Отменённый ролик не возвращает полосу запоздавшим кадром.
                        if exportProgress != nil { exportProgress = value }
                    }
                }
                withAnimation(.easeOut(duration: 0.2)) { exportProgress = nil }
                await ShareLinkPresenter.present(fileURL: url)
            } catch is CancellationError {
            } catch {
                toast = ToastItem(type: .error, message: AppStrings.exportFailed(language))
            }
        }
    }

    private func chromeButton(_ symbol: String, label: String, id: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AtlasTheme.ink)
                .frame(width: 44, height: 44)
                .atlasGlass(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }

    private func updateDateLabel() {
        guard let date = model.currentDate else { dateLabel = ""; return }
        let formatter = DateFormatter()
        formatter.locale = lang.language.locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        dateLabel = formatter.string(from: date)
    }

    private func revealChrome() {
        chromeTask?.cancel()
        chromeTask = nil
        if reduceMotion {
            chromeVisible = true
        } else {
            withAnimation(.easeOut(duration: 0.2)) { chromeVisible = true }
        }
        // Кнопки позвали тапом — значит, до них сейчас дотянутся: три секунды, а не одна,
        // как на старте, где они уходят, чтобы не попасть в запись экрана.
        if model.isPlaying { scheduleChromeFade(after: 3) }
    }

    /// Законченная карта стоит чистой полторы секунды, и только потом возвращаются
    /// кнопки: этот кадр и попадает в запись экрана. Пауза и перемотка случаются при
    /// видимых кнопках, поэтому ждать там нечего.
    private func revealChromeAfterFinish() {
        chromeTask?.cancel()
        chromeTask = nil
        guard !chromeVisible else { return }
        chromeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled, !model.isPlaying else { return }
            if reduceMotion { chromeVisible = true }
            else { withAnimation(.easeOut(duration: 0.25)) { chromeVisible = true } }
        }
    }

    private func scheduleChromeFade(after seconds: Double = 1) {
        chromeTask?.cancel()
        guard !voiceOverEnabled else {
            chromeVisible = true
            return
        }
        chromeTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled, model.isPlaying, !voiceOverEnabled else { return }
            if reduceMotion { chromeVisible = false }
            else { withAnimation(.easeOut(duration: 0.25)) { chromeVisible = false } }
        }
    }
}
