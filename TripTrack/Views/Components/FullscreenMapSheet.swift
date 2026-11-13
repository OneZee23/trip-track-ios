import SwiftUI
import MapKit
import QuartzCore

/// Full-screen, interactive route viewer presented from both TripDetailView
/// and SocialTripDetailView — and, when the track carries per-point
/// timestamps, the replay itself.
///
/// The replay used to be a screen of its own (`TripReplayView`): the same
/// route, on the same real map, one level deeper than the map you had just
/// opened. Two full-screen surfaces showing the same thing is one too many,
/// so the cinema moved in here — you open the map, press play, and watch the
/// drive on the map you were already looking at.
///
/// Chrome per Figma 117:1803: a close circle top-left and a «+» / «−» pair on
/// the right edge. The playback chrome joins that stack only when there is
/// something to play.
///
/// The bottom used to also carry a full-width key explaining what the route's
/// colours meant. It is gone: it took a band of every screen to restate a
/// legend, and the route's own colours already run from green to red in front
/// of you.
struct FullscreenMapSheet: View {
    let coordinates: [CLLocationCoordinate2D]
    /// m/s, aligned with `coordinates` — paints the route and sets the top
    /// end of the speed plaque's scale.
    var speeds: [Double] = []
    var routeBreaks: [Int] = []
    var hiddenRuns: [[CLLocationCoordinate2D]] = []
    var hiddenLockPoints: [CLLocationCoordinate2D] = []
    var playbackBreaks: [Date] = []
    /// Per-point timestamps, aligned with `coordinates`. Their presence is
    /// what turns this sheet into the replay: a social preview polyline ships
    /// none, and without them there is no clock to play a drive against.
    /// Per-point times for the replay. May be a DOWNSAMPLED series — see
    /// `replayCoordinates`.
    var timestamps: [Date] = []
    /// Coordinates the replay walks, when the caller has a cheaper series
    /// than the one the route is drawn from. The trail overlay is rebuilt
    /// every time the head passes a waypoint, so a raw ten-hour track makes
    /// that tens of thousands of rebuilds of an ever-longer polyline. The
    /// route itself is still drawn from `coordinates`, at full resolution.
    var replayCoordinates: [CLLocationCoordinate2D] = []
    /// m/s aligned with `replayCoordinates` — what the car's speed readout is
    /// interpolated from. Separate from `speeds` for the same reason the
    /// coordinates are: those paint the route at full resolution, these walk
    /// the downsampled series, and the two counts do not match. Feeding the
    /// engine the route's copy is what pinned the readout at «0 км/ч» — the
    /// count check rejected it and left the engine with no speeds at all.
    var replaySpeeds: [Double] = []
    /// The trip's own distance in metres — the second half of the replay
    /// readout. 0 (the default, and every call site without timestamps)
    /// simply drops that half.
    var distanceMeters: Double = 0
    /// Whose drive this is — the play control says «Прожить заново» on your
    /// own and «Смотреть» on someone else's.
    var isOwnTrip: Bool = true
    var fogCutoffDate: Date?
    /// Отметки маршрута — с подписью: это карта, с которой снимают ролик.
    var checkpointMarkers: [CheckpointMarker] = []
    /// Снимки, расставленные по маршруту, с готовыми миниатюрами.
    var photoPins: [PhotoPin] = []
    /// Нажатие на снимок на карте.
    var onPhotoTap: ((UUID) -> Void)?
    /// Собственная скрытая граница открывает редактор этой поездки.
    var onHiddenLockTap: ((CLLocationCoordinate2D) -> Void)?
    /// Точки трека для «поставить отметку пальцем». Пусто — палец ничего не
    /// делает: считать «сколько до сюда» не по чему.
    var trackPoints: [TrackPoint] = []
    /// Старт поездки как его знает сама поездка — от него считается «сколько
    /// до сюда», чтобы сходиться с отметками, поставленными на ходу.
    var tripStartDate: Date?
    /// Человек подтвердил место. Пусто — режим отметок выключен (чужая поездка).
    var onAddCheckpoint: ((TripRouteLocator.Fix) -> Void)?
    /// Forwarded to the map — someone else's trip carries no fog of mine.
    var showsFog: Bool = true
    var elevationStyle: MKStandardMapConfiguration.ElevationStyle = .realistic
    /// Social trips pass `true` — their preview polyline is sparsely sampled
    /// and the gap-splitting in RouteMapView would zero out the bounds.
    var treatAsPreview: Bool = false
    /// Used for the speed plaque's "km/h" unit and the replay readout. Default
    /// keeps the social call site (speeds empty → no plaque) unchanged.
    var language: LanguageManager.Language = .en
    /// Можно ли вообще проигрывать этот маршрут.
    ///
    /// Замедленный проход (`canCrawl`) выводится из одних координат, а
    /// путешествие отдаёт сюда СКЛЕЙКУ плеч: машинка поехала бы через пустоту
    /// между Владикавказом и Тбилиси, потому что для неё это соседние точки
    /// одного массива. Реплей живёт у поездки, где время есть у каждой точки;
    /// путешествие ставит здесь `false` и кнопки «играть» не получает.
    var allowsPlayback: Bool = true
    /// Цвет машины этой поездки — им красится машинка реплея. `nil` у чужой
    /// поездки и у поездки без транспорта: маркер возьмёт умолчание гаража.
    var carColorName: String? = nil
    /// Карта, пережившая своё представление (`TripMapHost`). Непустой хост
    /// означает: эта раскладка НЕ строит вторую `MKMapView`, а забирает ту,
    /// что уже стоит в герое экрана поездки.
    var host: TripMapHost? = nil
    /// Меняется — карта вписывает маршрут в свои нынешние границы. Бумает его
    /// экран, когда кадр приехал на полный размер.
    var fitTick: Int = 0
    var animatesFit: Bool = true
    /// Принимает ли карта пальцы. На едущем кадре — нет: жест спорил бы с
    /// пружиной раскрытия.
    var mapIsInteractive: Bool = true
    /// Виден ли хром. Он появляется ПОСЛЕ движения (`MapExpansionState
    /// .chromeFraction`): кнопка, приехавшая вместе с картой, заставляет
    /// глаз следить за ней, а не за тем, что открылось.
    var chromeVisible: Bool = true
    /// Как закрыться. Пусто — обычный `dismiss()` (путешествие открывает эту
    /// раскладку системным `fullScreenCover`); у экрана поездки это выход из
    /// собственного слоя, который системе не принадлежит вовсе.
    var onClose: (() -> Void)? = nil
    /// Нажали на карточку предпросмотра снимка — открыть просмотрщик.
    /// Пусто — карточка остаётся карточкой.
    var onOpenPhoto: ((UUID) -> Void)? = nil
    /// Безопасная зона, СНЯТАЯ С ОКНА один раз.
    ///
    /// Шторка (`fullScreenCover`) получала зону от системы, и хром вставал
    /// под статус-бар сам. Накладка внутри экрана поездки живёт под
    /// `.ignoresSafeArea()`, и вставок в её поддереве нет вовсе — без добавки
    /// «×» садится на часы.
    ///
    /// Добавку приносит ВЫЗЫВАЮЩИЙ готовым числом, а не считает здесь.
    /// Считали — через `UIApplication.tt_safeAreaInsets`, то есть у КЛЮЧЕВОГО
    /// окна на каждом проходе `body`, — и это разъезжалось: на кадре с
    /// карточкой снимка ответ пришёл нулевой, весь хром уехал на 44 pt вверх
    /// и подсказка «нажмите на маршрут» легла на кнопку закрытия (видно на
    /// `w070_fsmap_photo_preview.png` первой съёмки). Окно карты известно в
    /// момент раскрытия и после этого не меняется — снимать зону надо там.
    ///
    /// `nil` — презентация: у неё зона настоящая, и добавка увела бы кнопки
    /// на второй статус-бар вниз.
    var windowSafeArea: UIEdgeInsets? = nil
    /// Через сколько после начала движения проявляется хром. Гаснет он
    /// всегда без задержки: уходящая карта не должна уносить кнопки с собой.
    var chromeDelay: Double = 0
    /// Ставить ли `.preferredColorScheme(.dark)`.
    ///
    /// У презентации (путешествие) — да: схема живёт внутри неё. У слоя
    /// ВНУТРИ экрана поездки — нет: тот же модификатор уходит до контроллера
    /// всего экрана и перекрашивает страницу под картой, а на сворачивании
    /// возвращает её отдельным кадром. Слой красит свою ветку сам.
    var scopesColorScheme: Bool = true

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit
    /// Bumped by the zoom buttons; the map reads the change, not the value.
    @State private var zoomTick = 0
    @StateObject private var engine = TripReplayEngine()
    /// Fallback playback for a route with no per-point times.
    ///
    /// A trip that arrived over sync carries only a preview polyline, so
    /// there is nothing to play in REAL time — but «watch this trip» should
    /// still mean something. This is the paced crawl the trip detail used to
    /// offer for exactly those trips; when the port moved replay in here it
    /// took the timestamped half only, and synced trips silently lost the
    /// ability to be watched at all.
    @StateObject private var crawl = RoutePlaybackController()
    /// Camera rides with the car instead of framing the whole route.
    ///
    /// OFF to start with, unlike the old replay screen. There the map was not
    /// interactive, so riding with the car was the only way to see a street;
    /// here you arrived by panning and zooming a map yourself, and grabbing
    /// the camera the instant you press play would throw away the framing you
    /// just chose. The toggle is one tap away when you want the ride.
    @State private var followsCar = false
    /// Playback was running when a scrub began — resume on release.
    @State private var resumeAfterScrub = false

    /// Whether this route can be replayed at all.
    ///
    /// Timestamps decide, and they have to line up with the coordinates:
    /// the engine no-ops on a misaligned series, so chrome gated on the count
    /// alone would offer a play button that does nothing.
    /// The series the replay actually walks — the caller's cheap one when it
    /// gave us one, otherwise the drawn route.
    private var playbackSeries: [CLLocationCoordinate2D] {
        replayCoordinates.isEmpty ? coordinates : replayCoordinates
    }

    private var canReplay: Bool {
        allowsPlayback && playbackSeries.count > 1 && timestamps.count > 1
            && timestamps.count == playbackSeries.count
    }

    /// No usable times, but a route worth watching — the crawl's case.
    private var canCrawl: Bool { allowsPlayback && !canReplay && playbackSeries.count > 1 }

    private var isPlaying: Bool { canReplay ? engine.isPlaying : crawl.isPlaying }

    var body: some View {
        ZStack {
            RouteMapView(
                coordinates: coordinates,
                speeds: speeds,
                routeBreaks: routeBreaks,
                hiddenRuns: hiddenRuns,
                hiddenLockPoints: hiddenLockPoints,
                onHiddenLockTap: onHiddenLockTap,
                isInteractive: mapIsInteractive,
                checkpointMarkers: checkpointMarkers,
                checkpointMarkerStyle: .labelled,
                photoPins: photoPins,
                onPhotoTap: { tapPhotoPin($0) },
                onCheckpointTap: { id in
                    Haptics.selection()
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        photoPreview = nil
                        selectedMarkerId = selectedMarkerId == id ? nil : id
                    }
                },
                focusCoordinate: previewCoordinate ?? selectedMarker?.coordinate,
                checkpointCandidates: checkpointCandidates,
                onRouteTap: onAddCheckpoint == nil ? nil : { handleTap($0, metersPerPoint: $1) },
                fogCutoffDate: fogCutoffDate,
                showsFog: showsFog,
                elevationStyle: elevationStyle,
                treatAsPreview: treatAsPreview,
                carColorName: carColorName,
                zoomTick: zoomTick,
                // The car and its trail are RouteMapView's job already — the
                // replay only has to say where the head is this frame.
                playbackCarCoord: canReplay ? engine.headCoord : crawl.currentCoord,
                playbackCarOpacity: canReplay ? engine.headOpacity : crawl.currentOpacity,
                playbackTrailIndex: canReplay ? engine.trailIndex : crawl.currentTrailIndex,
                playbackCoords: (canReplay || canCrawl) ? playbackSeries : nil,
                playbackFollow: followsCar,
                fitInsets: (canReplay || canCrawl) ? replayFitInsets : plainFitInsets,
                animatesFit: animatesFit,
                host: host,
                hostPresentation: .fullscreen,
                fitTick: fitTick
            )
            .ignoresSafeArea()
            // На самой карте, а не на всём экране: хром рисуется следующими
            // слоями ZStack и остаётся поверх дымки. Низ не трогаем — там
            // и так стоит своя плашка (зум, транспорт, карточка отметки).
            // Под туманом карта ночная всегда, и дымка уходит в тёмную
            // ВМЕСТЕ с глифами статус-бара (`.preferredColorScheme` ниже):
            // порознь получилось бы чёрное на чёрном.
            .edgeScrims(top: true, dark: showsFog ? true : nil)

            // Pinned to the MAP's centre, not the chrome's: the map ignores
            // the safe area, so the two centres are ~12pt apart and the bubble
            // would sit visibly off the car.
            speedBubble
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .ignoresSafeArea()
                .offset(y: -46)
                .allowsHitTesting(false)

            // The chrome deliberately does NOT ignore the safe area, so every
            // control lands inside it instead of being nudged there by hand.
            // Layout follows what every map app has taught people: the way out
            // is top-left and the zoom is thumb-height on the right.
            //
            // The replay controls slot into the two gaps that layout leaves
            // rather than on top of anything: the timecode takes the empty
            // middle of the top bar (where it is also furthest from both
            // thumbs — it is a readout, not a target) with the camera toggle
            // filling the unused top-right corner, and the transport bar
            // becomes a full-width plaque along the bottom. Everything down
            // there is one VStack, so the transport can never land under the
            // zoom column — it pushes it, it does not overlap it.
            VStack(spacing: 0) {
                HStack {
                    mapCircleButton(
                        systemImage: "xmark",
                        label: AppStrings.closeSheet(language),
                        identifier: "fullscreen_map_close"
                    ) {
                        if let onClose { onClose() } else { dismiss() }
                    }
                    Spacer(minLength: 0)
                    // Riding with the car has nothing to do with WHICH kind of
                    // playback is running — the car moves either way. Gating
                    // this on the timestamped one made someone else's trip a
                    // visibly poorer screen than your own for no reason the
                    // viewer could see.
                    if canReplay || canCrawl { cameraToggle }
                }
                // The timecode has to read as centred on the bar, and between
                // two Spacers it would not be: the camera toggle makes the
                // right side a whole button wider than the left. An overlay
                // puts it on the bar's true centre whatever flanks it.
                .overlay(alignment: .center) {
                    if canReplay { timecodePill }
                }

                Spacer(minLength: 0)

                HStack(spacing: 12) {
                    Spacer(minLength: 0)
                    zoomControls
                }

                // Карточка отметки — над плашкой, не вместо неё: во время
                // реплея она мелькает на пару секунд, и прыгающие под ней
                // кнопки были бы хуже, чем лишние 70 пунктов высоты.
                // Подтверждение отметки — в этой же колонке, на месте плашки:
                // отдельный слой поверх карты накрывал кнопки зума, а колонка
                // их сдвигает.
                if !tappedPasses.isEmpty {
                    checkpointConfirmBar
                        .padding(.top, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let preview = photoPreview {
                    photoPreviewCard(preview)
                        .padding(.top, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let marker = shownMarker {
                    checkpointCard(marker)
                        .padding(.top, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                if canReplay || canCrawl, tappedPasses.isEmpty {
                    transportPlaque
                        .padding(.top, 12)
                }

            }
            .opacity(chromeVisible ? 1 : 0)
            .allowsHitTesting(chromeVisible)
            .animation(.easeOut(duration: 0.2).delay(chromeVisible ? chromeDelay : 0),
                       value: chromeVisible)
            .padding(.horizontal, 16)
            .padding(.top, 8 + chromeTopInset)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: shownMarker?.id)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: tappedPasses.count)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: photoPreview)
            // Clears the «Apple Maps · Legal» strip along the bottom edge,
            // which Apple requires to stay visible and which the speed key was
            // sitting directly on top of.
            .padding(.bottom, 36 + chromeBottomInset)

            // Подсказка «нажмите на маршрут» — под верхней полосой.
            VStack {
                checkpointHint
                    .padding(.top, 64 + chromeTopInset)
                Spacer()
            }
            .opacity(chromeVisible ? 1 : 0)
            .allowsHitTesting(chromeVisible)
            .animation(.easeOut(duration: 0.2).delay(chromeVisible ? chromeDelay : 0),
                       value: chromeVisible)
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: hintDismissed)
        }
        .task {
            // Seeded, not started: the sheet opens as a map — the drive plays
            // when you ask for it. Засев не рисует ничего: ни машинки на
            // старте, ни «×». Экран, на который только зашли, обязан
            // выглядеть как карта (`ReplayBarState.idle`).
            guard canReplay else { return }
            engine.configure(
                coords: playbackSeries,
                timestamps: timestamps,
                speeds: replaySpeeds.count == playbackSeries.count ? replaySpeeds : [],
                breaks: playbackBreaks
            )
            engine.setHolds(at: checkpointMarkers.map(\.timestamp))
        }
        .onChange(of: checkpointMarkers) { _, markers in
            engine.setHolds(at: markers.map(\.timestamp))
        }
        .onChange(of: engine.holdingIndex) { _, index in
            if index != nil { Haptics.selection() }
        }
        .onDisappear {
            engine.stop()
            crawl.stop()
        }
        // Полноэкранная карта — своя презентация, и схема здесь меняется
        // одна: глифы статус-бара уходят в светлые над ночной картой, а лист
        // ниже (экран поездки) остаётся каким был. Без тумана — как было.
        .preferredColorScheme(scopesColorScheme && showsFog ? .dark : nil)
    }

    // MARK: - Replay chrome

    /// Framing padding for the whole-route fit, replay only.
    ///
    /// Left `nil` the map keeps its stock 30pt fit — that is today's
    /// fullscreen map and it must not move. With the transport plaque and the
    /// speed key stacked along the bottom, that same fit would tuck the last
    /// kilometres of the route under the chrome, so a replay asks for a bottom
    /// margin the size of what actually sits there.
    /// Сколько внизу занимает карточка, когда она есть.
    ///
    /// Логотип Apple и «Legal» обязаны быть видны (CLAUDE.md), а ставит их
    /// MapKit по `layoutMargins`, то есть по нижней границе рамки. Карточка
    /// встаёт НАД плашкой реплея и добирает высоту, которой в рамке не
    /// заложено, — и накрывает строку атрибуции собой. Измерено на
    /// `w070_fsmap_photo_preview.png`: карточка от 594 pt, строка на 622.
    ///
    /// Числа — высота карточки со своими полями плюс её верхний отступ;
    /// карточка предпросмотра выше карточки отметки, потому что миниатюра у
    /// неё 96 pt против 56.
    private var bottomCardHeight: CGFloat {
        if !tappedPasses.isEmpty { return 152 }
        if photoPreview != nil { return 132 }
        if shownMarker != nil { return 92 }
        return 0
    }

    private var replayFitInsets: UIEdgeInsets {
        UIEdgeInsets(
            // 190, not 160: the chrome stack (transport plaque + speed key +
            // its bottom padding) reaches ~192pt off the screen bottom, and
            // the map puts Apple's legal strip at this margin. At 160 the
            // strip landed INSIDE the blurred plaque and was unreadable —
            // which is not a thing we are allowed to do to it.
            top: safeAreaTop + 56, left: 28,
            bottom: safeAreaBottom + 190 + bottomCardHeight, right: 28
        )
    }

    /// Рамка для карты БЕЗ реплея.
    ///
    /// Стояло `nil`, и до 0.7.0 это ничего не значило: подгонка на полном
    /// экране не заказывалась вовсе. Теперь она заказывается на приехавшем
    /// кадре, и `nil` означал бы 30 pt со всех сторон — то есть маршрут под
    /// «×» сверху и под строкой «Apple Maps · Legal» снизу.
    private var plainFitInsets: UIEdgeInsets {
        UIEdgeInsets(
            top: safeAreaTop + 56, left: 28,
            bottom: safeAreaBottom + 56 + bottomCardHeight, right: 28
        )
    }

    /// The insets go to a UIKit map that ignores the safe area, so the numbers
    /// have to be looked up rather than laid out (see `tt_safeAreaInsets`).
    /// У слоя ответ приходит снаружи и не зависит от того, какое окно сейчас
    /// ключевое, — см. `windowSafeArea`.
    private var safeAreaTop: CGFloat {
        windowSafeArea?.top ?? UIApplication.tt_safeAreaInsets?.top ?? 47
    }

    private var safeAreaBottom: CGFloat {
        windowSafeArea?.bottom ?? UIApplication.tt_safeAreaInsets?.bottom ?? 34
    }

    /// Сколько хром добавляет себе сам — см. `windowSafeArea`.
    private var chromeTopInset: CGFloat { windowSafeArea?.top ?? 0 }
    private var chromeBottomInset: CGFloat { windowSafeArea?.bottom ?? 0 }

    /// A button says what it will DO, not what is already true.
    ///
    /// The glyph used to name the current state — the arrow while the camera
    /// was already following, the map while it already showed the whole route
    /// — which is exactly backwards for a control: following the car, you were
    /// offered a «follow the car» arrow. Its spoken label had it right all
    /// along («Показать весь маршрут» while following), so the two contradicted
    /// each other; the glyph is what moved.
    private var cameraToggle: some View {
        mapCircleButton(
            systemImage: followsCar ? "map" : "location.fill",
            label: followsCar
                ? AppStrings.replayShowWholeRoute(language)
                : AppStrings.replayFollowTheCar(language),
            identifier: "replay_camera_toggle"
        ) {
            withAnimation(.easeInOut(duration: 0.25)) { followsCar.toggle() }
        }
    }

    /// «02:14 / 04:58 · 12,4 км» — how far into the drive the playhead is, in
    /// both units a drive is measured in.
    ///
    /// The total is the TRACK's own span rather than the trip's stored
    /// duration: what plays back is the track, and a readout counting towards
    /// a total the playhead can never reach lies by however much the two
    /// differ.
    private var timecodePill: some View {
        let c = AppTheme.colors(for: scheme)
        return Text(readoutText)
            .font(.inter(12, weight: .semibold).monospacedDigit())
            .foregroundStyle(c.text)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(c.border, lineWidth: 1))
            // Purely a readout — it must never swallow a tap meant for the
            // buttons it now sits between.
            .allowsHitTesting(false)
    }

    private var readoutText: String {
        let elapsed = Self.hmm(engine.progress * trackDuration)
        let total = Self.hmm(trackDuration)
        guard distanceMeters > 0 else { return "\(elapsed) / \(total)" }
        let covered = Measure.distance(
            metres: distanceMeters * engine.distanceFraction,
            unit: distanceUnit, lang: language, style: .tenths)
        return "\(elapsed) / \(total) · \(covered)"
    }

    private var trackDuration: TimeInterval {
        guard let first = timestamps.first, let last = timestamps.last else { return 0 }
        return max(0, last.timeIntervalSince(first))
    }

    /// Live speed, riding just above the car.
    ///
    /// Only while the camera follows: MapKit then holds the car at the map's
    /// own centre, so the bubble can sit above that centre with no projection
    /// maths at all. Pulled back to the whole route the car's screen position
    /// belongs to MapKit and nobody else, and a bubble parked in a corner
    /// labels nothing — there the coloured route and the key along the bottom
    /// already answer "how fast was I going here".
    @ViewBuilder
    private var speedBubble: some View {
        if canReplay, followsCar, engine.headCoord != nil, engine.hasSpeeds, engine.currentSpeedKnown {
            let c = AppTheme.colors(for: scheme)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                let speed = Measure.speedParts(
                    ms: engine.currentSpeedMS, unit: distanceUnit, lang: language)
                Text(speed.value)
                    .font(.inter(15, weight: .heavy).monospacedDigit())
                    .foregroundStyle(AppTheme.accent)
                Text(speed.unit)
                    .font(.inter(10, weight: .medium))
                    .foregroundStyle(c.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay(Capsule().stroke(c.border, lineWidth: 1))
        }
    }

    /// Play / scrub / rate as one plaque, cut to the same width and corner as
    /// the speed key below it so the bottom of the screen reads as one object
    /// with two rows rather than a control bar someone dropped on a legend.
    /// The crawl cannot be seeked and has no timecode to seek TO, so it gets a
    /// line that fills rather than a scrubber and a rate control — two controls
    /// that could not answer what they ask. It does get the line: a lone button
    /// in a full-width plaque read as a bar that had failed to load.
    private var transportPlaque: some View {
        HStack(spacing: 12) {
            playButton
            if canReplay {
                progressBar
                rateButton
            } else {
                crawlProgressBar
            }
            if hasStarted { stopButton }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .glassBackground(cornerRadius: 16)
    }

    /// Carries the role the detail screen's «Прожить заново» pill used to
    /// have — that button is gone, this is where reliving a trip starts now.
    private var playButton: some View {
        Button {
            Haptics.tap()
            if canReplay {
                engine.togglePlay()
            } else {
                crawl.toggle(
                    coords: playbackSeries,
                    timestamps: nil,
                    distanceMeters: distanceMeters
                )
            }
        } label: {
            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(AppTheme.accent)
                .frame(width: 44, height: 44)
                .background(Circle().fill(AppTheme.accent.opacity(0.14)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        // «Смотреть» on someone else's trip: you cannot relive a drive that
        // was not yours. `watchTrip` lost its only call site when the detail's
        // replay pill was deleted — this is where that distinction lives now.
        .accessibilityLabel(isPlaying
            ? AppStrings.stop(language)
            : (isOwnTrip ? AppStrings.reliveTrip(language) : AppStrings.watchTrip(language)))
        .accessibilityIdentifier("fullscreen_replay_play")
    }

    /// The playback has been begun and left something on the map — a car, a
    /// trail, a camera that followed. Only then is there anything to clear.
    ///
    /// Спрашивается СОСТОЯНИЕ реплея, а не три его поля: засеянный нулевой
    /// кадр оставлял `headCoord` не пустым до всякого нажатия, и «×» горел на
    /// экране, где нечего было убирать (`ReplayBarState`).
    private var hasStarted: Bool {
        canReplay
            ? engine.phase.showsStop
            : (crawl.isPlaying || crawl.progress > 0)
    }

    /// Puts the map back the way it was found: no car, no trail, whole route
    /// in frame. Pausing leaves the drive parked on top of the route, which is
    /// no way to go back to just looking at where you went.
    private var stopButton: some View {
        let c = AppTheme.colors(for: scheme)
        return Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.25)) { followsCar = false }
            engine.stop()
            crawl.stop()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(c.textSecondary)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(AppStrings.fullscreenMapClearPlayback(language))
        .accessibilityIdentifier("fullscreen_replay_stop")
    }

    private var rateButton: some View {
        let c = AppTheme.colors(for: scheme)
        return Button {
            Haptics.selection()
            engine.cycleRate()
        } label: {
            Text(Self.rateLabel(engine.rate, language))
                .font(.inter(12, weight: .bold).monospacedDigit())
                .foregroundStyle(c.textSecondary)
                .frame(width: 40, height: 40)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("fullscreen_replay_rate")
    }

    /// How far the crawl has got, and nothing more: no knob, because there is
    /// nothing to grab — a trip that arrived over sync has no per-point times,
    /// so there is no position to seek to. Showing the same knob would promise
    /// a scrub that cannot happen.
    private var crawlProgressBar: some View {
        let c = AppTheme.colors(for: scheme)
        return GeometryReader { g in
            let w = max(g.size.width, 1)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(c.textTertiary.opacity(0.35))
                    .frame(height: 5)
                Capsule()
                    .fill(AppTheme.accent)
                    .frame(width: max(CGFloat(crawl.progress) * w, 0), height: 5)
            }
            .frame(height: g.size.height, alignment: .center)
        }
        .frame(height: 40)
        .animation(.linear(duration: 0.1), value: crawl.progress)
        .accessibilityIdentifier("fullscreen_crawl_progress")
    }

    /// 5pt track + accent fill + 13pt knob; the whole strip is a drag surface
    /// so scrubbing doesn't demand landing on the knob.
    private var progressBar: some View {
        let c = AppTheme.colors(for: scheme)
        return GeometryReader { g in
            let w = max(g.size.width, 1)
            let x = CGFloat(engine.progress) * w
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(c.textTertiary.opacity(0.35))
                    .frame(height: 5)
                Capsule()
                    .fill(AppTheme.accent)
                    .frame(width: max(x, 5), height: 5)
                // Отметки на шкале — там реплей задержится. Видно, что
                // впереди есть остановки, и где именно.
                ForEach(Array(engine.holdFractions.enumerated()), id: \.offset) { pair in
                    Circle()
                        .fill(c.card)
                        .frame(width: 7, height: 7)
                        .overlay(Circle().strokeBorder(AppTheme.accent, lineWidth: 1.5))
                        .position(x: min(max(CGFloat(pair.element) * w, 3.5), w - 3.5), y: g.size.height / 2)
                }
                Circle()
                    .fill(AppTheme.accent)
                    .frame(width: 13, height: 13)
                    .position(x: min(max(x, 6.5), w - 6.5), y: g.size.height / 2)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        // Suspend the clock for the drag — otherwise the
                        // display link keeps advancing progress between touch
                        // events and the playhead runs away from a stationary
                        // finger.
                        if engine.isPlaying {
                            engine.pause()
                            resumeAfterScrub = true
                        }
                        engine.seek(to: Double(value.location.x / w))
                    }
                    .onEnded { _ in
                        if resumeAfterScrub {
                            resumeAfterScrub = false
                            // Released at the very end → hold the final frame
                            // (play() would restart from zero).
                            if engine.progress < 1 { engine.play() }
                        }
                    }
            )
        }
        .frame(height: 28)
    }

    /// «1×», «1,5×», «5×». Whole rates lose the decimal, and the separator
    /// «1×», «1.5×», «2×» — лестница `ReplayEngine.rateLadder`, напечатанная
    /// общим форматтером.
    ///
    /// Свой `NumberFormatter` здесь стоял БЕЗ локали, то есть брал локаль
    /// УСТРОЙСТВА и писал «1,5×» на русском телефоне даже с приложением
    /// по-английски. Разделитель в приложении один (`UnitNumber`), и половинная
    /// ступень — единственная в лестнице, у кого дробная часть вообще есть:
    /// остальным `upToTenth` хвост не приписывает.
    private static func rateLabel(_ rate: Double, _ lang: LanguageManager.Language) -> String {
        "\(UnitNumber.upToTenth(rate, code: lang.rawValue))×"
    }

    /// «02:14» — zero-padded H:MM of a trip-time interval.
    private static func hmm(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        return String(format: "%02d:%02d", s / 3600, (s % 3600) / 60)
    }

    // MARK: - Zoom

    /// «+» / «−» as one grouped control — pinch is not the only way people zoom
    /// a map, and it is a poor one when the other hand is holding a phone.
    private var zoomControls: some View {
        let c = AppTheme.colors(for: scheme)
        return VStack(spacing: 0) {
            zoomButton(systemImage: "plus", label: AppStrings.fullscreenMapZoomIn(language)) {
                zoomTick += 1
            }
            Rectangle()
                .fill(c.textTertiary.opacity(0.25))
                .frame(width: 26, height: 1)
            zoomButton(systemImage: "minus", label: AppStrings.fullscreenMapZoomOut(language)) {
                zoomTick -= 1
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(c.card)
                .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
        )
    }

    private func zoomButton(
        systemImage: String,
        label: String,
        action: @escaping () -> Void
    ) -> some View {
        let c = AppTheme.colors(for: scheme)
        return Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(c.text)
                .frame(width: 44, height: 42)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier("fullscreen_map_\(systemImage)")
    }

    private func mapCircleButton(
        systemImage: String,
        label: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        let c = AppTheme.colors(for: scheme)
        return Button {
            Haptics.tap()
            action()
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(c.text)
                .frame(width: 40, height: 40)
                .background(Circle().fill(c.card))
                .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityIdentifier(identifier)
    }

    // MARK: - Отметка пальцем по маршруту

    /// Найденные проезды под пальцем. Один — показываем подтверждение,
    /// несколько — сначала спрашиваем какой.
    @State private var tappedPasses: [TripRouteLocator.Fix] = []

    /// Кандидаты для карты — те же проезды, что и строки в карточке, с теми
    /// же номерами. Один — без номера: нумеровать единственный вариант незачем.
    private var checkpointCandidates: [CheckpointCandidate] {
        tappedPasses.enumerated().map { index, fix in
            CheckpointCandidate(
                id: fix.index,
                latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude,
                number: tappedPasses.count > 1 ? index + 1 : nil,
                accessibilityLabel: "\(AppStrings.checkpointAdd(language)), \(passReading(fix))")
        }
    }

    private func handleTap(_ coordinate: CLLocationCoordinate2D, metersPerPoint: Double) {
        guard !trackPoints.isEmpty else { return }
        hintDismissed = true
        // Радиус — про палец, не про метры: 28 пунктов экрана на любом зуме,
        // но не меньше 40 м (дрожание GPS) и не больше 300 м (обзор страны —
        // там палец всё равно не про конкретный поворот).
        let radius = min(300, max(40, 28 * metersPerPoint))
        let passes = TripRouteLocator.passes(
            near: coordinate, in: trackPoints, radius: radius, startDate: tripStartDate)
        guard !passes.isEmpty else {
            // Мимо маршрута — кандидаты убираем, но молча: карта большая,
            // промахнуться легко, и ругаться на это было бы придиркой.
            tappedPasses = []
            return
        }
        Haptics.selection()
        selectedMarkerId = nil
        // Реплей на паузу и камеру — с поводка: иначе карта подъезжает к
        // кандидату и тут же уезжает за машиной, покадрово.
        if canReplay, engine.isPlaying { engine.pause() }
        if followsCar { withAnimation(.easeInOut(duration: 0.25)) { followsCar = false } }
        tappedPasses = passes
    }

    /// Подсказка «нажмите на маршрут» — только своей поездке, только пока нет
    /// ни одной отметки, и уходит сама: после первого касания или через
    /// несколько секунд. Постоянная подсказка — это шум; отсутствие подсказки —
    /// это фича, о которой никто не узнает.
    @State private var hintDismissed = false

    @ViewBuilder
    private var checkpointHint: some View {
        let c = AppTheme.colors(for: scheme)
        if onAddCheckpoint != nil, checkpointMarkers.isEmpty, tappedPasses.isEmpty, !hintDismissed {
            HStack(spacing: 8) {
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                Text(AppStrings.checkpointEmptyHint(language))
                    .font(.inter(13, weight: .semibold))
                    .foregroundStyle(c.text)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(c.card, in: Capsule())
            .shadow(color: .black.opacity(0.18), radius: 10, y: 3)
            .padding(.horizontal, 24)
            .transition(.move(edge: .top).combined(with: .opacity))
            .task {
                try? await Task.sleep(for: .seconds(6))
                hintDismissed = true
            }
        }
    }

    /// Подтверждение под пальцем: сначала показываем ЧИСЛО, потом спрашиваем.
    ///
    /// Наоборот было бы нечестно: человек ставит отметку ради «сколько до сюда»,
    /// и узнать ответ он должен до того, как согласится, а не после.
    @ViewBuilder
    private var checkpointConfirmBar: some View {
        let c = AppTheme.colors(for: scheme)
        if !tappedPasses.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                if tappedPasses.count > 1 {
                    Text(AppStrings.checkpointChoosePass(language))
                        .font(.inter(15, weight: .bold))
                        .foregroundStyle(c.text)
                    Text(AppStrings.checkpointChoosePassHint(language))
                        .font(.inter(12, weight: .medium))
                        .foregroundStyle(c.textTertiary)
                }
                ForEach(Array(tappedPasses.enumerated()), id: \.offset) { pair in
                    Button {
                        Haptics.success()
                        onAddCheckpoint?(pair.element)
                        tappedPasses = []
                    } label: {
                        HStack(spacing: 10) {
                            if tappedPasses.count > 1 {
                                // Тот же номер, что на кандидате на карте.
                                Text("\(pair.offset + 1)")
                                    .font(.inter(12, weight: .bold))
                                    .foregroundStyle(AppTheme.accent)
                                    .frame(width: 22, height: 22)
                                    .background(.white, in: Circle())
                            } else {
                                Image(systemName: "flag.fill")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            Text(passReading(pair.element))
                                .font(.inter(15, weight: .bold))
                                .monospacedDigit()
                            Spacer(minLength: 8)
                            Text(AppStrings.checkpointAdd(language))
                                .font(.inter(13, weight: .semibold))
                                .opacity(0.85)
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 46)
                        .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(PressableCardStyle())
                }
                // Видимая кнопка, а не голый текст с зоной нажатия вокруг:
                // невидимая зона читалась как пустое место в карточке.
                Button {
                    Haptics.tap()
                    tappedPasses = []
                } label: {
                    Text(AppStrings.cancel(language))
                        .font(.inter(14, weight: .semibold))
                        .foregroundStyle(c.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(c.cardAlt, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(PressableCardStyle())
            }
            .padding(12)
            .background(c.card, in: RoundedRectangle(cornerRadius: 18))
            .shadow(color: .black.opacity(0.22), radius: 14, y: 4)
        }
    }

    private func passReading(_ fix: TripRouteLocator.Fix) -> String {
        CheckpointReading.text(
            elapsed: fix.elapsedFromStart,
            metres: fix.distanceFromStart,
            unit: distanceUnit,
            lang: language)
    }

    // MARK: - Предпросмотр снимка

    /// Снимок, нажатый на карте, — карточкой внизу, а не просмотрщиком.
    ///
    /// До этого тап по булавке открывал полный экран сразу: сначала выезжала
    /// карта, потом поверх неё разворачивалась картинка — два тяжёлых захода
    /// подряд на один вопрос «что это за кадр». Карточка отвечает на него
    /// сразу и в том же слоте, что карточка отметки; полный экран остаётся в
    /// одном тапе от неё.
    @State private var photoPreview: MapPhotoPreview?
    /// Ступень 600 pt для карточки. Та же картинка первой ложится в
    /// просмотрщик — он берёт её из памяти синхронно.
    @State private var previewImage: UIImage?
    @State private var previewTask: Task<Void, Never>?

    private var previewCoordinate: CLLocationCoordinate2D? {
        guard let id = photoPreview?.photoId else { return nil }
        return photoPins.first { $0.id == id }?.coordinate
    }

    /// Нажали булавку. Второй тап по ТОЙ ЖЕ булавке — это уже «покажи
    /// целиком»: карточка на экране, и повторять её незачем.
    private func tapPhotoPin(_ id: UUID) {
        if photoPreview?.photoId == id {
            openPreviewedPhoto(id)
            return
        }
        // Карточке нужно что показать. Вызывающий, не заполнивший ни
        // миниатюру, ни «сколько до сюда», получил бы серый квадрат с одной
        // ссылкой — такому лучше сразу полный экран.
        guard let preview = MapPhotoPreview.build(photoId: id, pins: photoPins),
              preview.filename != nil || preview.reading != nil || preview.total > 1 else {
            onPhotoTap?(id)
            return
        }
        Haptics.selection()
        previewImage = nil
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            selectedMarkerId = nil
            photoPreview = preview
        }
        previewTask?.cancel()
        guard let filename = preview.filename else { return }
        previewTask = Task { @MainActor in
            let image = await PhotoStorageService.loadThumbnail(
                filename: filename, maxSize: PhotoStorageService.previewTier)
            guard !Task.isCancelled, photoPreview?.photoId == id else { return }
            previewImage = image
        }
    }

    private func openPreviewedPhoto(_ id: UUID) {
        Haptics.tap()
        if let onOpenPhoto { onOpenPhoto(id) } else { onPhotoTap?(id) }
    }

    /// Карточка снимка: миниатюра 96 pt, «сколько до сюда», номер в стопке.
    private func photoPreviewCard(_ preview: MapPhotoPreview) -> some View {
        let c = AppTheme.colors(for: scheme)
        return HStack(spacing: 12) {
            ZStack {
                if let previewImage {
                    Image(uiImage: previewImage)
                        .resizable()
                        .scaledToFill()
                } else {
                    c.cardAlt
                }
            }
            .frame(width: 96, height: 96)
            .clipShape(RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 4) {
                if let counter = preview.counterText(language) {
                    Text(counter)
                        .font(.inter(13, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(c.textSecondary)
                }
                if let reading = preview.reading {
                    Text(reading)
                        .font(.inter(15, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(c.text)
                        .lineLimit(1)
                }
                Text(AppStrings.openPhotoAction(language))
                    .font(.inter(13, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
        }
        .padding(12)
        .background(c.card, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.22), radius: 14, y: 4)
        .overlay(alignment: .topTrailing) {
            Button {
                Haptics.tap()
                previewTask?.cancel()
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { photoPreview = nil }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(c.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(c.cardAlt, in: Circle())
            }
            .buttonStyle(PressableCardStyle())
            .padding(10)
            .accessibilityLabel(AppStrings.closeSheet(language))
        }
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .onTapGesture { openPreviewedPhoto(preview.photoId) }
        .accessibilityIdentifier("map_photo_preview")
    }

    // MARK: - Выбранная отметка

    /// Отметка, на которую нажали. Реплей на задержке показывает ту, у
    /// которой стоит, — тем же кодом и той же карточкой.
    @State private var selectedMarkerId: UUID?

    private var selectedMarker: CheckpointMarker? {
        checkpointMarkers.first { $0.id == selectedMarkerId }
    }

    private var shownMarker: CheckpointMarker? {
        if let selectedMarker { return selectedMarker }
        guard let index = engine.holdingIndex, checkpointMarkers.indices.contains(index) else { return nil }
        return checkpointMarkers[index]
    }

    /// Карточка внизу: обложка, имя, «1 ч 19 мин · 106 км». Маркер на карте
    /// говорит то же самое, но мелко и подписью — здесь это можно прочитать,
    /// а обложку — открыть.
    private func checkpointCard(_ marker: CheckpointMarker) -> some View {
        let c = AppTheme.colors(for: scheme)
        return HStack(spacing: 12) {
            Button {
                if let id = marker.coverPhotoId { onPhotoTap?(id) }
            } label: {
                ZStack {
                    if let image = marker.image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(AppTheme.accent)
                    }
                }
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(alignment: .bottomTrailing) {
                    if marker.photoCount > 1 {
                        Text("+\(marker.photoCount - 1)")
                            .font(.inter(10, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(c.card)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(c.text, in: Capsule())
                            .offset(x: 4, y: 4)
                    }
                }
            }
            .buttonStyle(PressableCardStyle())
            .disabled(marker.coverPhotoId == nil)
            .accessibilityLabel(AppStrings.nounPhotos(language, max(1, marker.photoCount)))

            VStack(alignment: .leading, spacing: 3) {
                Text(marker.name ?? "")
                    .font(.inter(16, weight: .bold))
                    .foregroundStyle(c.text)
                    .lineLimit(1)
                Text(marker.reading)
                    .font(.inter(13, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(c.textSecondary)
            }
            Spacer(minLength: 8)

            if selectedMarkerId != nil {
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) { selectedMarkerId = nil }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(c.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(c.cardAlt, in: Circle())
                }
                .buttonStyle(PressableCardStyle())
                .accessibilityLabel(AppStrings.closeSheet(language))
            }
        }
        .padding(12)
        .background(c.card, in: RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.22), radius: 14, y: 4)
    }

}

// MARK: - Engine

/// Playback clock for the replay. Sibling of `RoutePlaybackController` (which
/// stays untouched for the inline poster crawl) with the transport the replay
/// needs: pause/resume, scrub-seek, a rate ladder, published progress and
/// speed-at-head.
///
/// It moved here with the replay itself, from the screen that used to host it.
///
/// Follows the same CADisplayLink + O(1)-per-frame contract: the playhead maps
/// `progress` → trip time and walks a monotonic cursor through the (≤300-point)
/// timestamp array; seeks reset the cursor.
final class TripReplayEngine: NSObject, ObservableObject {
    /// Playback position 0…1 over the track's time span.
    @Published private(set) var progress: Double = 0
    /// Состояние плашки — ОДНО и явное. Всё, что она рисует («×», иконка
    /// кнопки, машинка на карте), выводится отсюда и больше ниоткуда:
    /// прежнее `isPlaying || progress > 0 || headCoord != nil` считало
    /// засеянный нулевой кадр за начатое воспроизведение (см.
    /// `ReplayBarState`).
    @Published private(set) var phase: ReplayBarState = .idle
    var isPlaying: Bool { phase == .playing }
    /// Interpolated car position for the current frame.
    @Published private(set) var headCoord: CLLocationCoordinate2D?
    @Published private(set) var headOpacity: Double = 1
    /// Last passed original coordinate — feeds the map's trail.
    @Published private(set) var trailIndex: Int = -1
    /// Interpolated speed at the head, km/h.
    /// Метры в секунду — как в самом треке. Переводит их `Measure` на
    /// экране: движок реплея про выбор единицы не знает и знать не должен.
    @Published private(set) var currentSpeedMS: Double = 0
    /// Скорость в этой точке известна. У достроенного участка её нет (спека
    /// §2.3), и пузырь скорости там прячется, а не врёт нулём.
    @Published private(set) var currentSpeedKnown = true
    /// Whether this playback carries speeds at all — the readout is hidden
    /// rather than parked at zero when it does not.
    var hasSpeeds: Bool { !speeds.isEmpty }
    /// Fraction of the route's LENGTH the head has covered, 0…1.
    ///
    /// Separate from `progress` on purpose: time and distance are not the same
    /// story. Twenty minutes at a level crossing move the clock and not the
    /// odometer, so a covered-kilometres readout scaled off the clock would
    /// invent distance the drive never made.
    @Published private(set) var distanceFraction: Double = 0
    /// Playback rate multiplier. 1× is real time — the car covers the road at
    /// the speed it was actually driven.
    @Published private(set) var rate: Double = 1

    /// The ladder the rate button walks. Starts at truth and climbs from there;
    /// the old 1/2/4 ladder started at "watchable" and never offered truth at
    /// all, which made every drive look like a getaway.
    static let rateLadder: [Double] = [1, 1.5, 2, 3, 5, 20, 100]

    private var coords: [CLLocationCoordinate2D] = []
    private var timestamps: [Date] = []
    private var speeds: [Double] = []
    private var breaks: [Date] = []
    /// Metres from the start at each coordinate — built once per configure, so
    /// the distance readout costs one lerp per frame instead of a walk.
    private var cumulativeMetres: [Double] = []
    /// Wall-clock seconds for a full 1× run. This is the trip's OWN duration,
    /// so at 1× the playback and the drive take the same time and the car
    /// moves across the map at the speed it really moved. The previous value
    /// was an adaptive 7–40 s window, which squeezed a two-hour drive into
    /// half a minute and made the car tear along the road at an impossible
    /// pace — the whole point of reliving a trip is that it looks like the
    /// trip.
    private var baseDuration: Double = 12
    private var displayLink: CADisplayLink?
    private var lastTick: CFTimeInterval = 0
    /// Monotonic segment cursor — reset on seeks/backward jumps.
    private var cursor = 0

    /// Доли шкалы, на которых реплей задерживается: отметки маршрута. Ролик
    /// «до моря за полтора часа» без остановки у моря — не ролик.
    @Published private(set) var holdFractions: [Double] = []
    /// Индекс отметки, у которой стоим сейчас; nil — едем.
    @Published private(set) var holdingIndex: Int?
    private var holdUntil: CFTimeInterval = 0
    /// Достаточно, чтобы прочитать имя и число; мало, чтобы захотеть промотать.
    static let holdDuration: Double = 1.8

    func setHolds(at dates: [Date]) {
        guard timestamps.count >= 2 else { holdFractions = []; return }
        let t0 = timestamps[0]
        let span = timestamps[timestamps.count - 1].timeIntervalSince(t0)
        guard span > 0 else { holdFractions = []; return }
        holdFractions = dates
            .map { $0.timeIntervalSince(t0) / span }
            .filter { $0 > 0 && $0 < 1 }
            .sorted()
        holdingIndex = nil
    }

    /// Seeds the series and nothing else — no car, no frame.
    ///
    /// Раньше здесь рисовался нулевой кадр («машинка на стартовой точке
    /// рекламирует, что есть что посмотреть»), и он же зажигал «×» на экране,
    /// куда только зашли. Реклама стоила мёртвой кнопки; машинка появляется
    /// по нажатию «играть», как и обещает кнопка.
    ///
    /// No-ops on malformed input (fewer than 2 points or misaligned
    /// timestamps) — the map simply shows the route and no car.
    func configure(
        coords: [CLLocationCoordinate2D],
        timestamps: [Date],
        speeds: [Double],
        breaks: [Date] = []
    ) {
        guard coords.count >= 2, timestamps.count == coords.count else { return }
        self.coords = coords
        self.timestamps = timestamps
        self.speeds = speeds.count == coords.count ? speeds : []
        self.breaks = breaks.sorted()
        var running: [Double] = [0]
        running.reserveCapacity(coords.count)
        for i in 1..<coords.count {
            running.append(running[i - 1] + GeometryUtils.haversineDistance(coords[i - 1], coords[i]))
        }
        cumulativeMetres = running
        // The track's own span. A floor keeps a degenerate track (all points
        // stamped the same second) from dividing by zero and jumping straight
        // to the end.
        let span = timestamps[timestamps.count - 1].timeIntervalSince(timestamps[0])
        baseDuration = max(1, span)
        rate = 1
        phase = .idle
        progress = 0
        distanceFraction = 0
        currentSpeedMS = 0
        currentSpeedKnown = true
        headCoord = nil
        headOpacity = 1
        trailIndex = -1
        cursor = 0
    }

    func play() {
        guard coords.count >= 2, displayLink == nil else { return }
        // Replaying from the end restarts the ride.
        if progress >= 1 {
            progress = 0
            cursor = 0
        }
        phase = .playing
        // Кадр СРАЗУ: машинка обязана появиться в момент нажатия, а не через
        // первый тик — из `idle` её на карте нет вовсе.
        applyFrame()
        lastTick = CACurrentMediaTime()
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 120, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func pause() {
        stopClock(.tapPlayPause)
    }

    /// Гасит часы и проводит состояние через тот же редьюсер, что и кнопки.
    ///
    /// Только из `playing`: «пауза» — не переключатель (её зовут и жест
    /// подмотки, и тап по маршруту), и из `idle` она не имеет права
    /// ЗАПУСТИТЬ воспроизведение, которого не было.
    private func stopClock(_ event: ReplayBarState.Event) {
        displayLink?.invalidate()
        displayLink = nil
        if phase == .playing { phase = ReplayBarState.reduce(phase, event) }
        holdingIndex = nil
    }

    func togglePlay() {
        ReplayBarState.reduce(phase, .tapPlayPause) == .playing ? play() : pause()
    }

    /// «×»: карта возвращается такой, какой её открыли — ни машинки, ни
    /// погашенного маршрута, ни бегунка посреди шкалы. Отметки на шкале
    /// остаются: они позиции, а не прогресс.
    func stop() {
        pause()
        phase = ReplayBarState.reduce(phase, .tapStop)
        headCoord = nil
        trailIndex = -1
        progress = 0
        distanceFraction = 0
        currentSpeedMS = 0
        currentSpeedKnown = true
        cursor = 0
        holdingIndex = nil
    }

    /// Walks the ladder and wraps. Rate multiplies the per-tick advance, so
    /// changing it mid-flight is seamless (no clock re-anchor needed).
    func cycleRate() {
        let ladder = Self.rateLadder
        let next = ladder.firstIndex(of: rate).map { ($0 + 1) % ladder.count } ?? 0
        rate = ladder[next]
    }

    /// Scrub seek — works from any state: подмотка из `idle` и есть начало
    /// просмотра, просто стоящего на выбранном кадре.
    func seek(to p: Double) {
        guard coords.count >= 2 else { return }
        phase = ReplayBarState.reduce(phase, .scrub)
        progress = min(max(p, 0), 1)
        cursor = 0
        holdingIndex = nil
        applyFrame()
    }

    @objc private func tick(_ link: CADisplayLink) {
        let now = CACurrentMediaTime()
        // Clamp: CADisplayLink is suspended in background while the media
        // clock keeps running — an unclamped dt after re-foregrounding
        // would jump the playhead to the end in one frame.
        let dt = min(now - lastTick, 0.5)
        lastTick = now
        if holdingIndex != nil {
            guard now >= holdUntil else { return }
            holdingIndex = nil
        }
        let before = progress
        progress = min(1, before + dt * rate / baseDuration)
        // Проехали отметку за этот кадр — откатываемся ровно на неё и стоим.
        // Задержка не зависит от скорости: на 5× у моря стоят столько же.
        if let hit = holdFractions.enumerated().first(where: { $0.element > before && $0.element <= progress }) {
            progress = hit.element
            holdingIndex = hit.offset
            holdUntil = now + Self.holdDuration
        }
        applyFrame()
        if progress >= 1 {
            // Hold the final frame — the play button restarts from zero.
            stopClock(.reachedEnd)
        }
    }

    private func applyFrame() {
        // В `idle` машинки не существует — ни на карте, ни в полях движка.
        guard coords.count >= 2, phase != .idle else { return }
        let t0 = timestamps[0]
        let span = timestamps[timestamps.count - 1].timeIntervalSince(t0)
        guard span > 0 else {
            // Degenerate span (all-same timestamps) — park at the end.
            headCoord = coords[coords.count - 1]
            trailIndex = coords.count - 1
            distanceFraction = 1
            return
        }
        let target = t0.addingTimeInterval(span * progress)
        if cursor > 0, timestamps[cursor] > target { cursor = 0 }
        while cursor + 1 < timestamps.count, timestamps[cursor + 1] <= target {
            cursor += 1
        }
        let lo = cursor
        let hi = min(lo + 1, coords.count - 1)
        let segDur = timestamps[hi].timeIntervalSince(timestamps[lo])
        let frac = segDur > 0
            ? min(1, max(0, target.timeIntervalSince(timestamps[lo]) / segDur))
            : 0
        headCoord = CLLocationCoordinate2D(
            latitude: coords[lo].latitude + (coords[hi].latitude - coords[lo].latitude) * frac,
            longitude: coords[lo].longitude + (coords[hi].longitude - coords[lo].longitude) * frac
        )
        headOpacity = Self.opacity(at: target, breaks: breaks)
        trailIndex = lo
        if !speeds.isEmpty {
            let known = speeds[lo] >= 0 && speeds[hi] >= 0
            currentSpeedKnown = known
            let s = speeds[lo] + (speeds[hi] - speeds[lo]) * frac
            currentSpeedMS = known ? max(0, s) : 0
        }
        if cumulativeMetres.count == coords.count, let total = cumulativeMetres.last, total > 0 {
            let covered = cumulativeMetres[lo] + (cumulativeMetres[hi] - cumulativeMetres[lo]) * frac
            distanceFraction = min(1, max(0, covered / total))
        }
    }

    private static func opacity(at date: Date, breaks: [Date]) -> Double {
        guard let boundary = breaks.min(by: { abs($0.timeIntervalSince(date)) < abs($1.timeIntervalSince(date)) }) else { return 1 }
        let delta = abs(boundary.timeIntervalSince(date))
        guard delta < 5 else { return 1 }
        return min(1, max(0, delta / 5))
    }
}
