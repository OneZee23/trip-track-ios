import SwiftUI
import MapKit

struct TripDetailView: View {
    let tripId: UUID
    @ObservedObject var viewModel: TripsViewModel
    /// When present, reactor-avatar taps push onto this shared path
    /// (capped via `cappedAppend`) instead of attaching a local
    /// `.navigationDestination(isPresented:)`. Using the typed path dodges
    /// the SwiftUI NavigationStack flash at depth 4+ that the chained
    /// isPresented approach was triggering from Feed → Trip → Profile → …
    var pushPath: Binding<[ProfilePreviewDest]>?
    /// Where to land: top (default), the discussion, or one specific
    /// comment that also gets highlighted on arrival.
    var focus: TripFocus = .top
    /// The feed's copy, when we arrived from there. Used for a trip that is
    /// NOT in our own database — someone else's — which this screen renders
    /// through `Trip(social:)`. A trip of our own ignores it and reads the
    /// local record, which has the full track the server does not send.
    var social: SocialFeedTrip?
    /// Metadata already visible in the history card, with no synchronous
    /// full-track read on a tap. It is replaced by the authoritative load.
    var preview: Trip? = nil
    /// The server's copy of someone else's trip as of the last pull-to-refresh.
    /// `social` is what we arrived holding and cannot be written back to (it is
    /// the caller's value); this is where a re-read lands.
    @State private var refreshedSocial: SocialFeedTrip?
    /// The freshest copy of the feed payload — the re-read when there has been
    /// one, otherwise the one we arrived with. Everything on screen that is fed
    /// by the feed's copy reads this, so a refresh moves all of it at once
    /// rather than leaving the author or the comment count a version behind.
    private var liveSocial: SocialFeedTrip? { refreshedSocial ?? social }
    /// This screen is drawn from the server's copy, not from a CoreData row —
    /// someone else's trip, or one of ours this device never recorded. It is
    /// exactly the case where the trip's own fields can change behind our back
    /// and the only case where re-reading them is worth a round trip.
    @State private var isRemoteBacked = false
    /// Someone else's drive, as something that can be PLAYED. The feed's copy
    /// of a trip carries only the preview polyline — a shape with no clock —
    /// so a viewer got a paced crawl with no timecode, no scrubbing and no
    /// speed while the owner of the same trip got all three. `/social/trip`
    /// serves the points; this is where they land.
    @State private var remoteTrack: [SocialTrackPoint] = []
    @State private var remotePlaybackBreaks: [Date] = []
    @State private var trip: Trip?
    @State private var openingTransitionFinished = false
    /// Photos of someone else's trip live on the server, not in Documents.
    @State private var remotePhotos: [SocialTripPhoto] = []
    /// Ours to edit, delete, publish and photograph. Decided at load: a trip
    /// in our own database is ours whatever the token says, which is what
    /// keeps a cold start from opening our own trip read-only.
    @State private var isOwn = true
    /// Nothing came back from the server for someone else's trip. Neither flag
    /// means much alone — see `showLoadError`.
    /// These coordinates are a simplified preview, not a recorded track — see
    /// `buildCaches`.
    @State private var isPreviewRoute = false
    /// The server said this trip is not ours to see — `TRIP_NOT_PUBLIC`, the
    /// author took it out of the feed. A different thing from a failed load,
    /// and it deserves a different screen: nothing here will improve by
    /// retrying.
    @State private var accessDenied = false
    @State private var reactionsLoadFailed = false
    @State private var photosLoadFailed = false
    /// The reaction WE left on someone else's trip, EXACTLY as the server
    /// spells it. Legacy prod reactions (❤️ 🏎️ 🗺️) display as the icon that
    /// replaced them, but un-reacting has to send back the emoji the server
    /// actually stored — canonicalising it first made "take mine back" read as
    /// "leave a different one".
    @State private var myReaction: String?
    @State private var showReactionPicker = false
    /// Who left this reaction — the same peek the feed's pills offer, which
    /// the detail's own chips never had: holding one here did nothing, on the
    /// screen where "who reacted to my trip" is the whole question.
    @State private var reactorsPeek: ReactorsPeekTarget?
    /// Set by a chip's long press so the touch-up that follows doesn't also
    /// count as a tap and move the viewer's reaction.
    @State private var didLongPressChip = false
    /// The fullscreen cinema replay (canon 117:533).
    @State private var showPhotoPicker = false
    @State private var pickedImages: [PickedPhoto] = []
    @State private var selectedPhotoIndex: Int?
    @State private var selectedDetailBadge: Badge?
    @State private var badgeLastEarnedDates: [String: Date] = [:]
    /// Fix 1: carries enough of a merged `OwnTripPhotosModel.Item` to delete
    /// either a local photo (existing CoreData path) or a remote-only one
    /// (a companion's upload — no local row to delete; goes through
    /// `/photos/delete`, see `deleteOwnPhoto`).
    @State private var photoToDelete: OwnTripPhotosModel.Item?
    @State private var toastItem: ToastItem?
    @State private var cachedCoordinates: [CLLocationCoordinate2D] = []
    @State private var cachedSpeeds: [Double] = []
    @State private var cachedRouteBreaks: [Int] = []
    @State private var cachedHiddenRuns: [[CLLocationCoordinate2D]] = []
    /// «Проявить на карте» показывает только публичный маршрут: поездку, скрытую
    /// целиком, проявлять нечего, и пункта меню у неё нет.
    @State private var revealHasPublicRoute = true
    @State private var cachedHiddenLocks: [CLLocationCoordinate2D] = []
    /// Shape selection happens on data load, never during map expansion.
    @State private var localReplayInput = TripReplayInput.empty
    @State private var remoteReplayInput = TripReplayInput.empty
    /// Downsampled (≤200 pts) chart series — empty when the trip carries
    /// no full trackPoints (sync-pulled preview-only trips) so the chart
    /// sections hide themselves.
    @State private var elevationSeries: [DetailChartPoint] = []
    @State private var speedSeries: [DetailChartPoint] = []
    /// Movement split + altitude stats cached once per trip load —
    /// `Trip.drivingTime` walks every trackPoint per call, which the body
    /// must not do on every playback frame.
    @State private var cachedDrivingTime: TimeInterval = 0
    @State private var cachedStoppedTime: TimeInterval = 0
    @State private var cachedElevationGain: Double = 0
    @State private var cachedMaxAltitude: Double = 0
    /// Высоту приложение действительно измерило: трек не плоский (то же
    /// условие, что прячет график) и значения не пришли пустыми. Нет —
    /// плиток высоты нет вовсе: «+0 м» на плоском треке и у чужой поездки
    /// старого клиента было бы обещанием измерения, которого не было (то же
    /// правило, по которому у вписанной поездки нет «Макс.»).
    @State private var hasElevation = false
    @State private var storyShare: (data: StoryShareData, url: String?)?
    @State private var isGeneratingShare = false
    @State private var showDeleteConfirm = false
    /// «…» popover on the poster header.
    @State private var showTripActions = false
    @State private var showHiddenPartsEditor = false
    @State private var showTimelapse = false
    @State private var hiddenEditorFocusCoordinate: CLLocationCoordinate2D?
    @State private var didHandleDebugScreenLaunch = false
    /// Открытая отметка — лист с именем, снимком и удалением.
    @State private var selectedCheckpoint: TripCheckpoint?
    /// Открытый отрезок — лист с именем и удалением (0.6.8).
    @State private var selectedSegment: TripSegment?
    /// «Вы ехали этот отрезок 3 раза» — по проездам обоих мест отрезка.
    /// Ключ — id отрезка; считается на загрузке, как `placeChips`, не в `body`.
    @State private var segmentHistory: [UUID: [TimeInterval]] = [:]
    /// Раскладка энергии этой поездки (0.8.3).
    ///
    /// Живёт в состоянии, а не считается в `body`: гибриду нужны СОСЕДНИЕ
    /// поездки того же дня (запас хода тратится по дню), а это запрос в базу —
    /// в `body`, который перерисовывается на каждый кадр, ему не место. Тот же
    /// приём, что у `placeChips` и `segmentHistory`.
    @State private var energyEstimate: EnergyEstimate?
    /// Выбранный режим энергии — СВОИМ состоянием экрана, а не полем внутри
    /// `trip`.
    ///
    /// Так же, как заголовок и описание, которые экран правит своими
    /// `@State`-строками: `trip` тут снимок загрузки, и правка поля внутри
    /// него до экрана не доезжает — проверено кадром (зонд показывал
    /// `b:auto-a:auto` сразу после присваивания). Из базы значение приходит
    /// один раз, на загрузке; дальше выбором командует экран, а базу
    /// обновляет `setEnergyMode`.
    @State private var energyMode: TripEnergyMode = .auto
    /// Лист «Объединить в путешествие» — соседи за ±7 дней и имя.
    @State private var showJourneyComposer = false
    /// Открытое путешествие этой поездки — пушится в тот же стек.
    @State private var openedJourneyId: UUID?
    /// Наблюдаем, чтобы меню перестроилось сразу после создания.
    @ObservedObject private var journeyManager = JourneyManager.shared
    /// Снимки, расставленные по маршруту, вместе с готовыми миниатюрами.
    @State private var photoPins: [PhotoPin] = []
    /// Отметки с подписью и миниатюрой прикреплённого снимка — для карты.
    @State private var checkpointMarkers: [CheckpointMarker] = []
    @State private var pinsTask: Task<Void, Never>?
    /// Invalidates photo work when a refreshed trip replaces the route under
    /// the same id. Comparing whole tracks after every thumbnail would be O(n).
    @State private var photoGeometryRevision = 0
    private struct PhotoPinsInputKey: Equatable {
        let geometryRevision: Int
        let photos: [TripPhoto]?
    }
    /// Лента «Моменты» — отметки и стопки снимков по порядку дороги.
    @State private var tripMoments: [TripMoment] = []
    /// Чипы мест у отметок (0.6.8) — ключ id отметки; только у своих поездок:
    /// у чужой `placeId` тоже приходит, но места локальные (см. `reloadPlaceChips`).
    @State private var placeChips: [UUID: PlaceChip] = [:]
    /// Нажатый на герое маркер: лента прокручивается к его строке.
    @State private var momentScrollTarget: UUID?
    /// `focus` фокусирует ленту на отметке только ОДИН раз за жизнь экрана:
    /// `rebuildPhotoPins()` перезапускается на каждое фото и правку отметки,
    /// а `jumpToMoment` обнуляет цель после прокрутки — без флага экран
    /// прыгал бы обратно к отметке, с которой человек уже ушёл.
    @State private var focusConsumed = false
    /// Строка, к которой только что приехали, — подсвечена на секунду, чтобы
    /// глаз нашёл её после прокрутки.
    @State private var highlightedMomentId: UUID?
    /// Снимки каждой отметки — выведены по времени и месту, обложка первой.
    @State private var checkpointPhotoLinks: [UUID: [TripPhoto]] = [:]
    /// 0 while the map fills the hero, 1 once it has scrolled away — drives
    /// the top bar's glass→toolbar morph. Quantized in steps of 0.05 before
    /// it lands here (see `heroScrolled`).
    @State private var heroProgress: Double = 0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Bumped by pull-to-refresh; the comments section reloads on change.
    @State private var refreshToken = 0
    /// Fix 3: confirmation for a companion leaving someone else's trip.
    @State private var showLeaveConfirm = false
    /// Fix 3: guards `leaveTrip()` against a double-tap firing two
    /// concurrent `/companions/remove` calls.
    @State private var isLeavingTrip = false
    /// «Редактировать поездку» — name, description, car, access in one sheet.
    @State private var showEditSheet = false
    /// Паспорт машины, открытый с чипа поездки (0.6.4).
    @State private var openVehicleId: UUID?
    /// Task 3's candidate picker, opened from `TripCompanionsSection`'s
    /// empty-state «Позвать» affordance via `openCompanionsPicker`. Once a
    /// roster exists, inviting happens inside `CompanionsRosterSheet`
    /// instead, which presents its own copy of this picker.
    @State private var showCompanionsPicker = false
    /// The roster screen behind the companions plaque.
    @State private var showCompanionsRoster = false
    /// Publish confirmation sheet (Figma 533:119) — replaces the old plain
    /// alert. The user consciously acknowledges the visibility change and
    /// can attach an optional description in the same step.
    @State private var showPublishSheet = false
    /// Staged discovery-exclusion flag carried from `TripEditSheet` (or
    /// defaulted to `false` on direct «Опубликовать») into `PublishTripSheet`.
    @State private var pendingPublishExcludeFromDiscovery = false
    @State private var debugPublishTrip: Trip?
    @State private var showHiddenQuestionForPublish = false
    /// Drives the «Публикуется…» / publish-error toast overlay after the
    /// user confirms a publish. Watches SyncQueue for the trip's upload op.
    @State private var publishWatchActive = false
    /// Going public→private is also gated: once a trip has been seen by
    /// others, demoting it isn't undoable in the social-record sense
    /// (reactions/comments don't survive a republish). One-shot confirm.
    @State private var unpublishConfirm = false
    /// Считается ОДИН раз, в момент запроса (`requestUnpublish`), не в
    /// `body`: `unpublishMessage(for:)` со Step 3 (0.6.8) ходит в
    /// `JourneyManager.shared.trips(in:)` + `JourneyAggregate.build`, когда
    /// поездка — плечо публичного путешествия, а `body` перерисовывается на
    /// каждый кадр записи/скролла — поход в базу и агрегат там не место.
    @State private var unpublishMessageText = ""
    @State private var reactionEntries: [SocialReactionEntry] = []
    @State private var selectedReactorAuthor: SocialAuthor?
    /// Карта поездки — ОДНА на экран. Герой и полноэкранная раскладка это
    /// два её представления, а не две карты: см. `TripMapHost`.
    @StateObject private var mapHost = TripMapHost()
    @State private var mapExpansion: MapExpansionState = .collapsed
    /// Безопасная зона окна, снятая в момент раскрытия.
    ///
    /// Спрашивать её у ключевого окна на каждом проходе `body` нельзя: на
    /// кадре с карточкой снимка ответ пришёл нулевой, весь хром уехал на
    /// 44 pt вверх и подсказка легла на кнопку закрытия. Окно карты в этот
    /// момент известно точно и больше не меняется.
    @State private var mapWindowSafeArea: UIEdgeInsets = .zero
    /// Requests a fit at the first valid fullscreen/hero size on transfer.
    @State private var mapFitTick = 0
    /// Drives the «Прожить заново» CTA on the poster. Owned via
    /// `@StateObject` so the timer survives view re-renders and is
    /// stopped cleanly on `.onDisappear`. Since the fullscreen replay
    /// (117:533) shipped, this only runs for preview-only trips whose
    /// track carries no timestamps — the cinema screen needs them.
    /// Presents the fullscreen cinema replay (Figma 117:533). Timestamped
    /// own trips only; preview-only trips fall back to the inline crawl.
    @ObservedObject private var auth = AuthService.shared
    @ObservedObject private var filmingMode = FilmingModeManager.shared
    /// Reacting goes through the same store the feed uses, so a reaction left
    /// here shows on the card you came from.
    @ObservedObject private var socialFeed = SocialFeedStore.shared
    /// Task 6: same roster `companionsSection` already fetches for this
    /// trip — `canAddCompanionPhoto` reads it to decide whether the add-
    /// photo control shows on a foreign trip.
    @ObservedObject private var companionsStore = CompanionsStore.shared
    /// Task 6: owns upload-in-progress/error state for a companion's
    /// add-photo control. `@StateObject` because this view creates it.
    @StateObject private var companionPhotoUpload = CompanionPhotoUploadController()
    /// Sign-in prompt for the signed-out edge state (e.g. «keep public and
    /// sign out» leaves own public trips visible): the comments composer
    /// routes guests here instead of letting them post into USER_NOT_AUTH.
    @State private var signInPrompt: SignInPromptSheet.Action?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var inheritedScheme
    /// Человек попросил меньше движения — раскрытие карты становится
    /// кроссфейдом на месте. Читается из окружения, а не у `UIAccessibility`:
    /// так перерисовка приходит вместе с переключением настройки.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.distanceUnit) private var distanceUnit
    @EnvironmentObject private var lang: LanguageManager
    @EnvironmentObject private var mapVM: MapViewModel
    @EnvironmentObject private var themeManager: ThemeManager
    @ObservedObject private var settings = SettingsManager.shared

    /// A new navigation destination can initially inherit the phone's style
    /// before joining the overridden window. Honor the saved app theme from
    /// its first frame, including the loading state and all child views.
    private var scheme: ColorScheme { themeManager.preferredColorScheme ?? inheritedScheme }

    private var openingPreview: Trip? {
        if let preview, preview.id == tripId { return preview }
        if let social, social.id == tripId { return Trip(social: social) }
        return nil
    }

    /// Poster hero: 380pt of canvas below the status bar (Figma 360×380),
    /// with the navy canvas extending up under the status bar + scrim.
    /// Release map-hero height: ~45% of the screen (same as pre-0.6).
    private var posterHeight: CGFloat {
        (UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.bounds.height ?? 844) * 0.45
    }

    /// Scroll target for the «Комментарии» block.
    private static let commentsAnchor = "comments"

    private func jumpToMoment(_ id: UUID?, proxy: ScrollViewProxy) {
        guard let id else { return }
        momentScrollTarget = nil
        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) {
            proxy.scrollTo(id, anchor: .center)
        }
        highlightedMomentId = id
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1400))
            if highlightedMomentId == id {
                withAnimation(.easeOut(duration: 0.4)) { highlightedMomentId = nil }
            }
        }
    }

    /// See `SocialTripDetailView.scrollToCommentsIfRequested`.
    private func scrollToCommentsIfRequested(_ proxy: ScrollViewProxy) async {
        // Отметка — не комментарии: к ней прокручивает свой путь, дальше.
        if case .checkpoint = focus { return }
        // `.comment` lands on the section too — the comments block then
        // homes in on the exact row once it has found it in a page.
        guard focus != .top else { return }
        try? await Task.sleep(nanoseconds: 400_000_000)
        withAnimation(.easeOut(duration: 0.45)) {
            proxy.scrollTo(Self.commentsAnchor, anchor: .top)
        }
    }

    /// Comment id to spotlight, when we were opened from its notification.
    private var highlightedCommentId: UUID? {
        if case .comment(let id) = focus { return id }
        return nil
    }

    /// Whether the poster's Share button should be offered at all. Pulled out
    /// as a pure, testable `static func` (`TripTrackTests
    /// /TripDetailSharePrivacyTests.swift`) rather than an inline `if` —
    /// the same reasoning as `CompanionsCardModel`/`WithMeSectionModel`: a
    /// visibility rule worth pinning with a test shouldn't only live inside
    /// a SwiftUI body. Your own trip can always be shared (public or not —
    /// sharing your own private trip is how you'd publish + share in one
    /// motion). Someone else's trip can be shared only if it's public;
    /// `SocialService.share` refuses a non-owner sharing a private trip
    /// server-side (`TripNotPublic`), so offering the button for that case
    /// is offering an action that can only fail.
    static func canOfferShare(isOwn: Bool, isPrivate: Bool) -> Bool {
        isOwn || !isPrivate
    }

    /// The scroll view and everything attached to it.
    ///
    /// Split from `body` for a hard reason, not tidiness: with the refresh
    /// modifier added, the single expression in `body` grew past what the
    /// Swift type-checker will solve in reasonable time and the build failed
    /// outright.
    ///
    /// Pull to refresh is here. Everything on this screen that somebody else
    /// can change — a companion accepting, a reaction, a comment, a photo the
    /// owner added — used to update only on entry, so the way to see it was
    /// to leave the screen and come back. The gesture is made OF the
    /// over-scroll bounce, which is why the bounce suppressor that used to be
    /// attached here is gone; the dark filler above the map (the reason
    /// bounce was suppressed) does that job on its own.
    private func detailScroll(trip: Trip, c: AppTheme.Colors) -> some View {
        ScrollView {
            scrollContent(trip: trip, c: c)
                // Grows with Dynamic Type up to accessibility2. Beyond it the
                // two-column tiles and the moments' time/node/content grid
                // leave a one-word column on a 393 pt phone — measured on the
                // largest size, review 11 Oct 2026.
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
            .coordinateSpace(name: "detailScroll")
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .refreshable { await refreshDetail() }
    }

    /// The scrollable body, lifted out of `body`.
    ///
    /// Not a style choice: with the refresh modifier added, the single
    /// expression in `body` grew past what the type-checker will solve in
    /// reasonable time and the build failed outright. Splitting it is the
    /// documented fix.
    @ViewBuilder
    private func scrollContent(trip: Trip, c: AppTheme.Colors) -> some View {
        VStack(spacing: 0) {
            heroSection(trip: trip)
                .frame(height: posterHeight)
                // How far the map has scrolled away, for the top bar's
                // glass→toolbar morph. `onGeometryChange`, not a preference
                // from a `GeometryReader` background: inside this ScrollView
                // (refreshable + ScrollViewReader) the preference was
                // delivered once, at 0, and never again while scrolling — the
                // bar stayed transparent and the text ran under the buttons
                // and the clock (review 11 Oct 2026, filmed on a real swipe).
                // The closure only reads the frame; quantizing happens in
                // `heroScrolled`, so the MKMapView body is not re-rendered
                // per scrolled point.
                .onGeometryChange(for: CGFloat.self) { geo in
                    geo.frame(in: .named("detailScroll")).minY
                } action: { minY in
                    heroScrolled(minY)
                }

            infoPanel(trip: trip, c: c)
                .background(c.bg)
        }
        .background(alignment: .top) {
            // Over-scroll filler above the map (release value).
            Color(UIColor(white: 0.12, alpha: 1.0))
                .frame(height: posterHeight + 1000)
                .offset(y: -1000)
        }
    }

    /// The hero's top edge in scroll coordinates → the top bar's 0…1 morph.
    /// Quantized before it reaches state: at full precision every scrolled
    /// point re-renders a body that hosts an MKMapView.
    private func heroScrolled(_ minY: CGFloat) {
        let stepped = Self.heroProgress(
            minY: minY, posterHeight: posterHeight, safeAreaTop: safeAreaTop)
        if stepped != heroProgress { heroProgress = stepped }
    }

    /// Pure, so the bar's thresholds are tested without a ScrollView.
    nonisolated static func heroProgress(
        minY: CGFloat, posterHeight: CGFloat, safeAreaTop: CGFloat
    ) -> Double {
        let span = max(1, posterHeight - safeAreaTop - 52)
        let raw = min(max(-minY / span, 0), 1)
        return (Double(raw) * 20).rounded() / 20
    }

    /// Pull-to-refresh: re-ask the server for everything on this screen that
    /// somebody ELSE can change.
    ///
    /// Deliberately no local reload — trips, photos on disk and the track
    /// itself come from CoreData and cannot go stale behind your back. What
    /// can: the companion roster (someone accepted or declined), reactions,
    /// the discussion, and photos a companion added to your trip.
    ///
    /// A foreign trip's OWN fields — its title, its notes, its privacy — are
    /// the exception, and they are re-read from `/social/trip`: the screen's
    /// only copy of them is the feed payload it was opened with, and the
    /// author can change any of it while it is on screen.
    private func refreshDetail() async {
        await withTaskGroup(of: Void.self) { group in
            if isRemoteBacked {
                group.addTask { @MainActor in await refreshRemoteTrip() }
            }
            if companionsGate == .allowed {
                group.addTask { @MainActor in
                    _ = try? await CompanionsStore.shared.list(
                        tripId: tripId, treatTripNotFoundAsEmpty: isOwn)
                }
            }
            // Privacy is not the question — existence on the server is. An
            // own private trip that was once public still has its reactions
            // there, and its owner may still read them.
            if trip?.isOnServer == true || !isOwn {
                group.addTask { @MainActor in await loadReactions() }
            }
            if auth.isSignedIn, trip?.isOnServer == true || !isOwn {
                group.addTask { @MainActor in await loadRemotePhotos() }
            }
            // The comments thread owns its own store, so it is refreshed by
            // bumping the token its load task keys on rather than from here.
            refreshToken &+= 1
        }
    }

    /// What the pinned bar says once the map has scrolled away — the same
    /// answer `titleBlock` gives, so the bar and the heading under it can't
    /// name the trip differently.
    private func barTitle(for trip: Trip) -> String {
        let named = trip.hasDisplayableName
        if named { return trip.title ?? "" }
        if let region = RegionDisplay.localized(trip.region, language: lang.language),
           !region.isEmpty { return region }
        return formattedDateFallback(trip.startDate)
    }

    /// Whose trip this is — shown only on someone else's, where the answer is
    /// not obvious and is the first thing you want to know. Tapping it opens
    /// their profile, the same as tapping the author on a feed card.
    @ViewBuilder
    private var authorPill: some View {
        if let author = liveSocial?.author, !isOwn {
            Button {
                Haptics.tap()
                if let pushPath {
                    pushPath.wrappedValue.cappedAppend(.profile(author.id, author))
                } else {
                    selectedReactorAuthor = author
                }
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(Color(red: 0xF4/255, green: 0xF2/255, blue: 0xEE/255))
                        .frame(width: 28, height: 28)
                        .overlay { Text(author.avatarEmoji ?? "🚗").font(.inter(16)) }
                    Text(author.displayName ?? (AppStrings.companionsNoName(lang.language)))
                        .font(.inter(13, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    // App-wide LVL convention — uppercase in both languages.
                    Text("LVL \(author.profileLevel)")
                        .font(.custom("PressStart2P-Regular", size: 7))
                        .foregroundStyle(Color(red: 0xD9/255, green: 0xDB/255, blue: 0xE5/255).opacity(0.7))
                }
                .padding(.leading, 5)
                .padding(.trailing, 12)
                .padding(.vertical, 5)
                .background(.black.opacity(0.42), in: Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("detail_author_pill")
        }
    }

    /// Путешествие, внутри которого лежит эта поездка.
    ///
    /// По опубликованному списку менеджера, а НЕ через
    /// `journey(containing:)`: поповер «…» — хранимое `@ViewBuilder`-свойство
    /// шапки, и `ownerActions` пересчитывается на каждой перерисовке героя
    /// (на прокрутке — два десятка раз). Поход в базу на этом пути стоил бы
    /// двух выборок в главном потоке за кадр; `Journey.contains` отвечает на
    /// тот же вопрос тем же правилом и без базы.
    private var tripJourney: Journey? {
        guard let trip else { return nil }
        return journeyManager.journeys.first { $0.contains(trip) }
    }

    /// Edit · publish/hide · delete, in that order: the two reversible ones
    /// first, the irreversible one last and in red.
    ///
    /// The popover has to be dismissed before anything is presented from it —
    /// UIKit drops a sheet requested while a popover is still on screen — hence
    /// the short sleep each item shares.
    private func ownerActions(trip: Trip) -> [ActionPopoverList.Item] {
        func present(_ work: @escaping @MainActor () -> Void) {
            showTripActions = false
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 260_000_000)
                work()
            }
        }
        var items: [ActionPopoverList.Item] = [
            .init(
                title: AppStrings.hiddenEditorTitle(lang.language), systemImage: "eye.slash",
                accessibilityId: "detail_action_hidden_parts"
            ) {
                present { showHiddenPartsEditor = true }
            },
            .init(
                title: AppStrings.edit(lang.language), systemImage: "pencil",
                accessibilityId: "detail_action_edit"
            ) {
                present { showEditSheet = true }
            },
            .init(
                title: trip.isPrivate
                    ? AppStrings.publishAction(lang.language)
                    : AppStrings.makePrivateAction(lang.language),
                systemImage: trip.isPrivate ? "globe" : "lock",
                accessibilityId: "detail_action_publish"
            ) {
                present {
                    Haptics.selection()
                    // Publishing puts the trip on a server that has no idea who
                    // we are until we sign in. Offering it to a signed-out
                    // owner produced a confirmation, a spinner and a failure.
                    if trip.isPrivate { requestPublish() } else { requestUnpublish() }
                }
            },
        ]
        if !trip.isDraft, trip.endDate != nil, revealHasPublicRoute {
            items.append(.init(
                title: AppStrings.timelapseRevealTrip(lang.language),
                systemImage: "sparkles",
                accessibilityId: "detail_action_reveal"
            ) {
                present { showTimelapse = true }
            })
        }
        if !trip.isPrivate && !trip.isDraft && trip.endDate != nil {
            let pinned = SettingsManager.shared.pinnedTripIds.contains(trip.id)
            items.append(.init(
                title: pinned ? AppStrings.profileUnpin(lang.language) : AppStrings.profilePin(lang.language),
                systemImage: pinned ? "pin.slash" : "pin",
                accessibilityId: "detail_action_profile_pin"
            ) {
                showTripActions = false
                Haptics.selection()
                if !SettingsManager.shared.togglePinnedTrip(trip.id) {
                    toastItem = ToastItem(type: .info, message: AppStrings.profileShowcaseLimit(lang.language))
                }
            })
        }
        // Ровно один пункт из двух: поездку либо ещё не с чем объединять, либо
        // она уже лежит в путешествии — и тогда единственное, что с ним можно
        // сделать отсюда, это открыть. Объединять её второй раз некуда.
        if let journey = tripJourney {
            items.append(.init(
                title: AppStrings.journeyOpen(lang.language),
                systemImage: "suitcase",
                accessibilityId: "detail_action_journey"
            ) {
                present { openedJourneyId = journey.id }
            })
        } else {
            items.append(.init(
                title: AppStrings.journeyCombine(lang.language),
                systemImage: "suitcase",
                accessibilityId: "detail_action_journey"
            ) {
                present { showJourneyComposer = true }
            })
        }
        // Own trip only — a companion's copy has no local track to read.
        items.append(.init(
            title: AppStrings.exportGPX(lang.language),
            systemImage: "square.and.arrow.down",
            accessibilityId: "detail_action_export_gpx"
        ) {
            present { exportGPX(trip: trip) }
        })
        items.append(.init(
            title: AppStrings.exportCSV(lang.language),
            systemImage: "tablecells",
            accessibilityId: "detail_action_export_csv"
        ) {
            present { exportCSV(trip: trip) }
        })
        // Last in the list, and the only destructive entry. It lived as a
        // red button at the foot of the screen for a while; a screen that
        // ENDS on «delete» reads as if that were the conclusion of looking
        // back at a trip.
        items.append(.init(
            title: AppStrings.deleteTripAction(lang.language),
            systemImage: "trash",
            isDestructive: true,
            accessibilityId: "detail_action_delete"
        ) {
            present { showDeleteConfirm = true }
        })
        return items
    }

    /// «Экспорт GPX» — same trip.track this screen already replays, written
    /// to a `.gpx` file and handed to the system share sheet.
    private func exportGPX(trip: Trip) {
        performExport(trip: trip, fileExtension: "gpx", build: GPXExporter.gpx(for:points:))
    }

    /// «Экспорт CSV» — same track, same plumbing, a different pure function
    /// building the file content.
    private func exportCSV(trip: Trip) {
        performExport(trip: trip, fileExtension: "csv", build: CSVExporter.csv(for:points:))
    }

    /// Shared plumbing for every «Экспорт …» action: read the track, build
    /// the file off the main actor, write it into a per-format export folder
    /// cleared before every run, and hand it to the system share sheet.
    /// `exportGPX`/`exportCSV` differ only in `fileExtension` and which pure
    /// function turns points into a file's content — everything else (folder
    /// cleanup, safe file name, share sheet, error toast) is one path.
    ///
    /// Points come straight off `trip.trackPoints`: for an own trip that's
    /// the same array the replay engine and the checkpoint locator already
    /// read (line 2153 et al.), loaded in full by
    /// `TripRepository.fetchTripDetail`. A trip with no points (should not
    /// happen for a saved trip, but an empty file would be useless to share
    /// either way) is a toast, not a share sheet with nothing in it.
    private func performExport(
        trip: Trip, fileExtension: String, build: @escaping (Trip, [TrackPoint]) -> String
    ) {
        // Our own trip opened from the feed (`isOwn` compares the author id,
        // not where the data came from) never gets a local CoreData row —
        // `Trip(social:)` hands it `trackPoints: []` — so `trip.trackPoints`
        // is the wrong array to ask here. Its drive lives in `remoteTrack`,
        // the same field `replayInput` reads for the map/replay when the
        // trip is remote-backed.
        let points: [TrackPoint] = isRemoteBacked
            ? Self.trackPoints(from: remoteTrack)
            : trip.trackPoints
        guard !points.isEmpty else {
            toastItem = ToastItem(type: .error, message: AppStrings.exportFailed(lang.language))
            return
        }
        let fileName = GPXExporter.displayName(for: trip)
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let safeName = fileName.isEmpty ? "TripTrack" : fileName
        Task {
            // Building the file is the heavy part on a long trip (tens of
            // thousands of points) — off the main actor per CLAUDE.md, while
            // the project is still on Swift 5.9 (`Task.detached`, not
            // `@concurrent`).
            let content = await Task.detached(priority: .userInitiated) {
                build(trip, points)
            }.value
            // Own subfolder per format, cleared before every export: a file
            // written to `temporaryDirectory` directly is never cleaned up by
            // anything, and a phone that exports often would slowly pile up
            // one file per trip forever.
            let fm = FileManager.default
            let dir = fm.temporaryDirectory.appendingPathComponent("\(fileExtension)-export", isDirectory: true)
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            if let existing = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
                for file in existing { try? fm.removeItem(at: file) }
            }
            let url = dir.appendingPathComponent(safeName).appendingPathExtension(fileExtension)
            guard let data = content.data(using: .utf8),
                  (try? data.write(to: url, options: .atomic)) != nil else {
                await MainActor.run {
                    toastItem = ToastItem(type: .error, message: AppStrings.exportFailed(lang.language))
                }
                return
            }
            // Same wrapper the debug-log journal shares its file through:
            // waits for a controller that can actually present, since this
            // fires right after the «…» popover finishes dismissing.
            await ShareLinkPresenter.present(url: url, title: safeName)
        }
    }

    /// `SocialTrackPoint` → `TrackPoint`: the same three fields `replayInput`
    /// already reads off `remoteTrack` (`lat`/`lon`, `speed`, `t`) — the wire
    /// carries nothing else, so altitude, course and accuracy land on
    /// `TrackPoint`'s own "unknown" defaults (0, -1, 0) rather than a second,
    /// slightly different guess at the same three fields.
    private static func trackPoints(from remote: [SocialTrackPoint]) -> [TrackPoint] {
        remote.map { TrackPoint(latitude: $0.lat, longitude: $0.lon, speed: $0.speed, timestamp: $0.t) }
    }

    /// Fix 3: whether `myAccountId` is an ACCEPTED companion on a trip it
    /// doesn't own — the only case that earns the «…» leave affordance.
    /// Pulled out as a pure, testable `static func`
    /// (`TripTrackTests/TripDetailSharePrivacyTests.swift`) same reasoning
    /// as `canOfferShare` above: a visibility rule worth pinning with a
    /// test shouldn't only live inside a SwiftUI body. An own trip never
    /// qualifies (an owner isn't a companion of their own trip), and a
    /// signed-out viewer (`myAccountId == nil`) can't be matched against
    /// any roster row.
    static func companionCanLeave(isOwn: Bool, myAccountId: UUID?, companions: [CompanionItem]) -> Bool {
        guard !isOwn, let myAccountId else { return false }
        return companions.contains { $0.accountId == myAccountId && $0.status == .accepted }
    }

    /// Whether the SIGNED-IN viewer is an accepted companion on THIS trip.
    /// Reads the same roster `TripCompanionsSection` already fetches
    /// (`companionsStore.companionsByTrip[tripId]`) rather than issuing a
    /// separate call.
    private var isAcceptedCompanion: Bool {
        TripDetailView.companionCanLeave(
            isOwn: isOwn, myAccountId: TokenStore.shared.accountId,
            companions: companionsStore.companionsByTrip[tripId] ?? [])
    }

    /// Fix 3: the only action a companion has on someone else's trip —
    /// removing themselves (design doc §2.4: "убрать себя из поездки").
    /// Same popover-then-sleep-then-present shape as `ownerActions`, so the
    /// confirmation dialog it triggers isn't dropped by UIKit while the
    /// popover is still dismissing.
    private func companionActions() -> [ActionPopoverList.Item] {
        [
            .init(
                title: AppStrings.companionsLeaveTrip(lang.language),
                systemImage: "rectangle.portrait.and.arrow.right",
                isDestructive: true,
                accessibilityId: "detail_action_leave"
            ) {
                showTripActions = false
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 260_000_000)
                    showLeaveConfirm = true
                }
            },
        ]
    }

    /// Fix 3: a companion removing themselves from someone else's trip —
    /// `/companions/remove` with the viewer's own account id, which the
    /// server already permits (`CompanionsService.remove`'s `isSelf`
    /// branch). Dismisses the screen on success: the viewer just lost
    /// access to a trip that, if it's private, they can no longer reload.
    private func leaveTrip() {
        guard let myId = TokenStore.shared.accountId, !isLeavingTrip else { return }
        isLeavingTrip = true
        Haptics.action()
        Task {
            do {
                try await companionsStore.remove(tripId: tripId, accountId: myId)
                dismiss()
            } catch {
                isLeavingTrip = false
                toastItem = ToastItem(type: .error, message: AppStrings.companionsLeaveFailed(lang.language))
            }
        }
    }

    /// Someone else's trip whose data never arrived: no route to draw, and
    /// both server calls failed. Our own trips are never in this state — they
    /// come from our own database, and a missing polyline there just means an
    /// old trip.
    private var showLoadError: Bool {
        !isOwn && trip?.previewPolyline == nil && reactionsLoadFailed && photosLoadFailed
    }

    /// «Поездка закрыта» — the author took it out of the feed while we were
    /// holding a link to it.
    ///
    /// Separate from the load failure below because it is not a failure: the
    /// request worked and the answer was no. Offering «попробовать снова» for
    /// that would be an invitation to keep knocking on a door that has been
    /// locked on purpose, so this screen offers only the way back.
    private func noAccessState(_ c: AppTheme.Colors) -> some View {
        VStack(spacing: 0) {
            HStack {
                PosterCircleButton(
                    systemImage: "chevron.left",
                    accessibilityLabelText: AppStrings.back(lang.language)
                ) { dismiss() }
                Spacer()
                Text(AppStrings.tripTitle(lang.language))
                    .font(.inter(16, weight: .bold))
                    .foregroundStyle(c.text)
                Spacer()
                Color.clear.frame(width: 36, height: 36)
            }
            .padding(.horizontal, 16)
            .padding(.top, safeAreaTop + 8)

            Spacer()

            Image(systemName: "lock.fill")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(c.textTertiary)
                .frame(width: 108, height: 108)
                .background(Circle().strokeBorder(c.cardAlt, lineWidth: 10))
                .padding(.bottom, 26)

            Text(AppStrings.tripPrivateTitle(lang.language))
                .font(.inter(20, weight: .bold))
                .foregroundStyle(c.text)
                .multilineTextAlignment(.center)

            Text(AppStrings.tripPrivateBody(lang.language))
                .font(.inter(14))
                .foregroundStyle(c.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 8)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(c.bg)
        .accessibilityIdentifier("trip_private_state")
    }

    /// «Не удалось загрузить поездку» (canon 519:158). Replaces the whole
    /// screen: a poster with no route, empty stats and no photos is not a trip,
    /// it is a failure pretending to be one.
    private func loadErrorState(_ c: AppTheme.Colors) -> some View {
        VStack(spacing: 0) {
            HStack {
                PosterCircleButton(
                    systemImage: "chevron.left",
                    accessibilityLabelText: AppStrings.back(lang.language)
                ) { dismiss() }
                Spacer()
                Text(AppStrings.tripTitle(lang.language))
                    .font(.inter(16, weight: .bold))
                    .foregroundStyle(c.text)
                Spacer()
                // Balances the chevron so the title sits centred.
                Color.clear.frame(width: 36, height: 36)
            }
            .padding(.horizontal, 16)
            .padding(.top, safeAreaTop + 8)

            Spacer()

            Circle()
                .strokeBorder(c.cardAlt, lineWidth: 10)
                .frame(width: 108, height: 108)
                .padding(.bottom, 26)

            Text(AppStrings.tripLoadFailed(lang.language))
                .font(.inter(20, weight: .bold))
                .foregroundStyle(c.text)
                .multilineTextAlignment(.center)

            Text(AppStrings.tripLoadFailedBody(lang.language))
                .font(.inter(14))
                .foregroundStyle(c.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 8)

            Button {
                Haptics.tap()
                Task {
                    reactionsLoadFailed = false
                    photosLoadFailed = false
                    await loadRemotePhotos()
                    await loadReactions()
                }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 14, weight: .bold))
                    Text(AppStrings.tryAgain(lang.language))
                        .font(.inter(15, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .padding(.vertical, 13)
                .background(Capsule().fill(AppTheme.accent))
            }
            .buttonStyle(.plain)
            .padding(.top, 22)
            .accessibilityIdentifier("trip_load_retry")

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(c.bg)
        .ignoresSafeArea()
    }

    var body: some View {
        // Лист отметки вынесен из основного тела намеренно. Тело экрана — это
        // четыреста строк модификаторов, и вывод типов в SwiftUI на таком
        // размере перестаёт укладываться в отведённое время: сборка падает по
        // таймауту, причём в случайном месте, а не там, где добавили строку.
        // Разбиение на два выражения возвращает компилятору дыхание.
        tripDetailBody
        .onChange(of: trip?.id) { _, _ in handleDebugScreenLaunchIfRequested() }
        .sheet(item: $selectedCheckpoint) { checkpointPresentation($0) }
        .sheet(item: $selectedSegment) { segmentPresentation($0) }
        .sheet(isPresented: $showJourneyComposer) { journeyPresentation() }
        .fullScreenCover(isPresented: $showTimelapse) {
            AtlasTimelapseView(
                mapViewModel: MyMapViewModel.shared,
                tripManager: mapVM.tripManager,
                focusedTripID: tripId,
                cameraRect: nil,
                appearance: AtlasMapAppearance.saved)
        }
        // Полноэкранная карта — НЕ презентация системы, а слой этого экрана,
        // в корне и поверх всего. Отсюда и бесшовность: карта в нём та же,
        // что в герое, и переезд ей стоит переноса вида, а не сборки второй
        // `MKMapView` за едущей шторкой.
        .overlay { fullscreenMapLayer() }
        // Просмотрщик — ПОСЛЕ карты и в том же корне.
        //
        // Двух системных презентаций подряд UIKit не даёт вовсе, и раньше это
        // стоило 450 мс ожидания между картой и снимком. Слой снимает и
        // запрет, и ожидание, и заодно шторку — но порядок накладок здесь
        // важнее всего остального: накладки ложатся в порядке ПРИМЕНЕНИЯ, и
        // просмотрщик, повешенный раньше карты, оказался бы ПОД ней. Снимок
        // разворачивался бы под непрозрачной картой, а «Открыть снимок»
        // выглядела бы мёртвой кнопкой. Ставишь сюда третий слой — ставь его
        // после этой строки и подумай, кто кого закрывает.
        .overlay { photoViewerLayer() }
        .environment(\.colorScheme, scheme)
        .onChange(of: filmingMode.isActive) { _, _ in
            guard isOwn, let trip else { return }
            buildCaches(for: trip)
            photoGeometryRevision &+= 1
        }
    }

    private func handleDebugScreenLaunchIfRequested() {
        #if DEBUG
        guard !didHandleDebugScreenLaunch, trip != nil else { return }
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("-open-hidden-editor") || arguments.contains("-open-publish-sheet") || arguments.contains("-open-trip-map") else { return }
        didHandleDebugScreenLaunch = true
        if arguments.contains("-open-hidden-editor") { showHiddenPartsEditor = true }
        else if arguments.contains("-open-publish-sheet") {
            debugPublishTrip = trip
            showPublishSheet = true
        }
        else if !arguments.contains("-open-trip-map") { expandMap() }
        #endif
    }

    /// Просмотрщик снимков — слой поверх всего, включая раскрытую карту.
    @ViewBuilder
    private func photoViewerLayer() -> some View {
        if let index = selectedPhotoIndex {
            photoViewer(index: index)
                .transition(.opacity)
        }
    }

    /// Лист отметки — отдельным методом по той же причине, что и остальные:
    /// каждое выражение с замыканиями в `body` этого экрана приближает
    /// таймаут вывода типов.
    private func checkpointPresentation(_ checkpoint: TripCheckpoint) -> some View {
        CheckpointEditorSheet(
            checkpoint: checkpoint,
            number: (trip?.checkpoints.firstIndex { $0.id == checkpoint.id } ?? 0) + 1,
            nearbyPhotos: checkpointPhotoLinks[checkpoint.id] ?? [],
            otherPhotos: (trip?.photos ?? []).filter { photo in
                !(checkpointPhotoLinks[checkpoint.id] ?? []).contains { $0.id == photo.id }
            },
            language: lang.language,
            onSave: { name, nameEdited, photoId, photoIds in
                // Нетронутое поле — берём имя, каким оно СЕЙЧАС лежит в базе:
                // геокодер мог дописать его, пока лист был открыт.
                let currentName = trip?.checkpoints.first { $0.id == checkpoint.id }?.name
                mapVM.tripManager.updateCheckpoint(
                    id: checkpoint.id, name: nameEdited ? name : currentName,
                    photoId: photoId, photoIds: photoIds)
                reloadCheckpoints()
            },
            onDelete: {
                mapVM.tripManager.deleteCheckpoint(id: checkpoint.id)
                reloadCheckpoints()
            },
            otherCheckpoints: isOwn ? otherCheckpoints(besides: checkpoint.id) : [],
            // Потолок отрезков (`TripSegment.maxPerTrip`) убирает кнопку
            // «Отрезок до…» совсем: нажатие, которое ничего не делает, хуже
            // отсутствующего — правило «не притворяемся» из CLAUDE.md.
            onCreateSegment: isOwn && canAddSegment ? { createSegment(from: checkpoint.id, to: $0) } : nil
        )
        .environmentObject(lang)
        .environmentObject(themeManager)
        .contentSizedSheet(background: AppTheme.colors(for: scheme).bg)
    }

    /// Лист отрезка (0.6.8).
    private func segmentPresentation(_ segment: TripSegment) -> some View {
        SegmentEditorSheet(
            segment: segment,
            title: TripSegmentName.text(
                segment, in: trip?.checkpoints ?? [], lang: lang.language),
            language: lang.language,
            onSave: { name in
                mapVM.tripManager.updateSegment(id: segment.id, name: name)
                reloadCheckpoints()
            },
            onDelete: {
                mapVM.tripManager.deleteSegment(id: segment.id)
                reloadCheckpoints()
            }
        )
        .environmentObject(lang)
        .environmentObject(themeManager)
        .contentSizedSheet(background: AppTheme.colors(for: scheme).bg)
    }

    /// Остальные отметки поездки с номерами во времени — вторая стадия листа
    /// отметки. Номер тот же, что рисует лента: отметки уже приходят из базы
    /// отсортированными по времени.
    private func otherCheckpoints(besides id: UUID) -> [(checkpoint: TripCheckpoint, number: Int)] {
        (trip?.checkpoints ?? []).enumerated()
            .filter { $0.element.id != id }
            .map { (checkpoint: $0.element, number: $0.offset + 1) }
    }

    /// Отрезков у поездки меньше потолка — значит, есть что заводить.
    private var canAddSegment: Bool {
        (trip?.segments.count ?? 0) < TripSegment.maxPerTrip
    }

    /// Создать отрезок между двумя отметками. Повтор той же пары возвращает
    /// уже существующий отрезок (см. `addSegment`) — это «уже есть», а не
    /// ошибка, и человеку показывается то же подтверждение.
    private func createSegment(from: UUID, to: UUID) {
        guard let tripId = trip?.id,
              mapVM.tripManager.addSegment(tripId: tripId, from: from, to: to) != nil else { return }
        reloadCheckpoints()
        toastItem = ToastItem(type: .success, message: AppStrings.segmentCreated(lang.language))
    }

    /// Лист «Объединить в путешествие» — отдельным методом по той же причине,
    /// что и лист отметки выше: каждое лишнее выражение в `body` этого экрана
    /// приближает таймаут вывода типов.
    ///
    /// Путешествие из замыкания нужно ровно на тост. Открыть его есть чем и
    /// после 0.6.6 — но человек нажал «Объединить», а не «Открыть»: увозить
    /// его с экрана поездки, о которой он не договорил, значит решить за него.
    /// «…» → «Открыть путешествие» стоит на том же экране строкой ниже.
    @ViewBuilder
    private func journeyPresentation() -> some View {
        if let trip {
            JourneyComposerSheet(anchor: trip) { _ in
                toastItem = ToastItem(
                    type: .success,
                    message: AppStrings.journeyCreated(lang.language)
                )
            }
            .environmentObject(lang)
            .environmentObject(themeManager)
            .contentSizedSheet(background: AppTheme.colors(for: scheme).bg)
        }
    }

    /// Первая половина экрана: содержимое и модификаторы до листов.
    ///
    /// Цепочка модификаторов у этого экрана перевалила за три десятка, и
    /// вывод типов в SwiftUI на такой длине перестаёт укладываться в
    /// отведённое время — сборка падает по таймауту, причём в случайном
    /// месте цепочки, а не там, где добавили строку. Разрез посередине
    /// возвращает компилятору дыхание и ничего не меняет в поведении.
    private var tripDetailStage: some View {
        let c = AppTheme.colors(for: scheme)
        return ZStack(alignment: .topLeading) {
            if accessDenied, !isOwn {
                noAccessState(c)
            } else if showLoadError {
                loadErrorState(c)
            } else if let trip {
                ScrollViewReader { proxy in
                detailScroll(trip: trip, c: c)
                .accessibilityIdentifier("detail_content")
                .task { await scrollToCommentsIfRequested(proxy) }
                .onChange(of: momentScrollTarget) { _, id in jumpToMoment(id, proxy: proxy) }
                }

            } else {
                // Loading skeleton
                loadingSkeleton(c)
            }
        }
        // Дымка под статус-бар — НИЖЕ шапки: кружки «Назад» и «…» должны
        // остаться чёткими, приглушается карта под ними. Когда экран прокручен,
        // шапка становится непрозрачной и закрывает накладку собой.
        .edgeScrims(top: true)
        // The one top bar. Pinned to the screen, not to the map, so «Назад»
        // survives scrolling; declared before `PublishStatusOverlay` so the
        // publish toast still stacks above it.
        .overlay(alignment: .top) {
            if let trip, !showLoadError {
                TripDetailTopBar(
                    progress: heroProgress,
                    topInset: safeAreaTop,
                    title: barTitle(for: trip),
                    language: lang.language,
                    showShare: TripDetailView.canOfferShare(
                        isOwn: isOwn, isPrivate: trip.isPrivate),
                    shareDisabled: isGeneratingShare,
                    showActions: isOwn || isAcceptedCompanion,
                    actionsPresented: $showTripActions,
                    onBack: { dismiss() },
                    onShare: { Task { await openStoryShare(for: trip) } },
                    pill: { authorPill },
                    popover: {
                        ActionPopoverList(
                            items: isOwn ? ownerActions(trip: trip) : companionActions())
                    }
                )
            } else if !accessDenied, !showLoadError {
                MapChromeButton(systemImage: "chevron.left",
                                accessibilityLabelText: AppStrings.back(lang.language)) {
                    dismiss()
                }
                .accessibilityIdentifier("detail_loading_back")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 16)
                .padding(.top, safeAreaTop + 8)
            }
        }
        .background(c.bg)
        // Tap anywhere puts the keyboard away app-wide (`TripTrackApp`);
        // sending a comment does NOT — the send button sits in the field's row.
        .background(NavBarKiller(onDidAppear: {
            // Native push completion, not an arbitrary timer. Delay only the
            // expensive live map; metadata and the route preview draw now.
            openingTransitionFinished = true
        }))
        // `.container` (not the default all-regions) — the keyboard inset
        // must survive so the comments composer rises above the keyboard.
        .ignoresSafeArea(.container)
        .navigationBarHidden(true)
        .modifier(TripDetailLocalReactorDestination(
            selectedReactorAuthor: $selectedReactorAuthor,
            enabled: pushPath == nil
        ))
        .hideAppTabBar()
        .appConfirm(
            isPresented: $showDeleteConfirm,
            title: AppStrings.deleteTrip(lang.language),
            actions: [
                AppDialogAction(AppStrings.delete(lang.language), kind: .destructive) {
                    mapVM.tripManager.deleteTrip(id: tripId)
                    NotificationCenter.default.post(name: .tripDeleted, object: tripId)
                    dismiss()
                }
            ]
        )
        // Fix 3: a companion leaving someone else's trip.
        .appConfirm(
            isPresented: $showLeaveConfirm,
            title: AppStrings.companionsLeaveConfirmTitle(lang.language),
            actions: [
                AppDialogAction(
                    AppStrings.companionsLeaveTrip(lang.language),
                    kind: .destructive
                ) { leaveTrip() }
            ]
        )
        .task(id: tripId) {
            if trip == nil {
                // Reading tens of thousands of CoreData points must not hold
                // the navigation transition on the main actor.
                let local = await viewModel.tripDetailAsync(id: tripId)
                guard !Task.isCancelled else { return }
                if let local {
                    guard let replay = try? await TripReplayInput.prepare(points: local.trackPoints),
                          !Task.isCancelled else { return }
                    isOwn = true
                    replaceTrip(with: local)
                    buildCaches(for: local, replay: replay)
                    // A manual trip that arrived from the web as a summary
                    // downloads its full route once, here, rather than in the
                    // pull: the pull carries previews only.
                    if let hydrated = await ManualTripTrackLoader.shared.loadIfNeeded(id: tripId),
                       let hydratedReplay = try? await TripReplayInput.prepare(points: hydrated.trackPoints) {
                        guard !Task.isCancelled else { return }
                        replaceTrip(with: hydrated)
                        isPreviewRoute = false
                        buildCaches(for: hydrated, replay: hydratedReplay)
                    }
                    // Fix 1: a companion's photo never gets a local CoreData
                    // row on the owner's device — `/sync/pull` deliberately
                    // excludes photos on trips the account doesn't own (by
                    // design: a foreign trip must never gain a local row).
                    // The owner's own photo section has to read the server
                    // roster too, then union it with `trip.photos` by id
                    // (`OwnTripPhotosModel.merge`) — otherwise the entire
                    // point of the feature, someone else adding photos to
                    // YOUR trip, stays invisible to you. Gated exactly like
                    // `canQueryCompanions`: a trip that was never published
                    // cannot have a companion on it at all (an invite
                    // targets a real server trip id), so asking would just
                    // be a guaranteed `TRIP_NOT_FOUND` round trip for the
                    // overwhelmingly common (cloud sync OFF) case.
                    if auth.isSignedIn, local.isOnServer {
                        await loadRemotePhotos()
                    }
                } else if social == nil {
                    // Nothing to show: no local row and no feed payload. Rather
                    // than a skeleton that shimmers forever with no way back,
                    // treat it as what it is — a trip we cannot load.
                    reactionsLoadFailed = true
                    photosLoadFailed = true
                    isOwn = false
                } else if let social {
                    // Someone else's trip, or one of ours that this device has
                    // never recorded. Everything below works off a `Trip`, so
                    // the feed's copy becomes one.
                    isOwn = social.author.id == TokenStore.shared.accountId
                    isRemoteBacked = true
                    apply(social)
                    // The feed handed us everything except the drive itself.
                    async let track: Void = refreshRemoteTrip()
                    await loadRemotePhotos()
                    await track
                }
                // Earned-on dates come from OUR trip history, so they mean
                // nothing on somebody else's badge — and printing our date
                // under their achievement is worse than printing none.
                if isOwn {
                    badgeLastEarnedDates = BadgeManager.lastEarnedDates(
                        for: trip?.earnedBadgeIds ?? [],
                        using: mapVM.tripManager
                    )
                }
            }
            await loadReactions()
        }
        // Reloaded, never wiped. Taking a trip out of the feed does not undo
        // what happened while it was in it: the reactions are still there, on
        // the server and in the owner's memory, and the owner is still allowed
        // to read them. Clearing them here is what made a private trip look
        // like a trip nobody ever responded to.
        .onChange(of: trip?.isPrivate) { _, _ in
            Task { await loadReactions() }
        }
        // Режим приезжает из базы ОДИН раз — вместе с поездкой. Дальше им
        // командует экран (см. `energyMode`).
        .onChange(of: trip?.energyMode, initial: true) { _, mode in
            energyMode = mode ?? .auto
        }
        .sheet(isPresented: $showPhotoPicker) {
            TripPhotoPicker { images in
                pickedImages = images
            }
            .environmentObject(lang)
            // The canon draws a grab handle (117:602). Without one the sheet
            // looked like a pushed screen, and the only way out was «Отмена» —
            // people swiped anyway and could not tell whether it was allowed.
            .presentationDragIndicator(.visible)
        }
    }

    private var tripDetailBody: some View {
        tripDetailStage
        .onChange(of: pickedImages) { _, picked in handlePickedPhotos(picked) }
        // One start after mount/update, including same-count replacements and
        // corrected EXIF. Starting from onChange(initial:) duplicated the
        // replacement's rebuild during the map's first render phase.
        .task(id: PhotoPinsInputKey(geometryRevision: photoGeometryRevision, photos: trip?.photos)) {
            restartPinsRebuild()
        }
        // Имя отметки дозревает из геокодера уже после того, как она встала
        // на карту, — без этого маркер до выхода с экрана звался бы «#1».
        .onReceive(NotificationCenter.default.publisher(for: .tripCheckpointsChanged), perform: handleCheckpointChange)
        // Место переименовали или удалили во вкладке «Места», либо досчитался
        // новый проезд — чип у отметки обновляется без перезахода на экран.
        .onReceive(NotificationCenter.default.publisher(for: .placesChanged)) { _ in
            reloadPlaceChips()
            reloadSegmentHistory()
        }
        // Черновик решён — здесь или из уведомления, пока экран открыт.
        .onReceive(NotificationCenter.default.publisher(for: .draftTripResolved)) { note in
            guard let id = note.object as? UUID, id == tripId else { return }
            if let local = viewModel.tripDetail(id: tripId) {
                replaceTrip(with: local)
            } else {
                dismiss()
            }
        }
        .overlay {
            if showReactionPicker {
                ReactionPickerOverlay(
                    currentReaction: myReaction,
                    onPick: { emoji in
                        showReactionPicker = false
                        react(with: emoji)
                    },
                    onDismiss: { showReactionPicker = false }
                )
            }
        }
        .overlay {
            if let badge = selectedDetailBadge {
                BadgeDetailOverlay(
                    badge: badge,
                    isUnlocked: true,
                    language: lang.language,
                    colorScheme: scheme,
                    // Our own tally, so it is gated exactly like the earned-on
                    // date below — «получен 3 раза» under someone else's badge
                    // would be counting our drives on their card.
                    earnCount: isOwn && badge.isRepeatable
                        ? BadgeManager.earnCount(for: badge.id)
                        : nil,
                    lastEarnedDate: badgeLastEarnedDates[badge.id],
                    // «47.3 км» under «проедьте 42.2 км». The card has drawn
                    // this line since it was written, but no call site ever
                    // passed a value — and this is one of the two screens that
                    // holds the earning trip, so it can.
                    recordValue: trip.flatMap {
                        badge.recordValue(for: $0, unit: distanceUnit, language: lang.language)
                    },
                    // The trip is what earned it, and it is the trip we are
                    // standing on — so the card can name it.
                    earnedOnTripTitle: trip?.title,
                    onDismiss: { selectedDetailBadge = nil }
                )
            }
        }
        .toast(item: $toastItem)
        .overlay(alignment: .top) {
            PublishStatusOverlay(
                tripId: tripId,
                isActive: $publishWatchActive,
                language: lang.language
            )
            .padding(.horizontal, 12)
            // On the bar's own line. The pill is a compact capsule that sits
            // between the buttons; the error card carries its own drop below
            // them, because that one IS full-width.
            .padding(.top, safeAreaTop + 8)
        }
        // The subject lives in an optional, so this is the item-driven form —
        // no separate Bool to keep in step with it. The destructive row plays
        // `Haptics.action()` itself, which is why the handler no longer does.
        .appConfirm(
            item: $photoToDelete,
            title: { _ in AppStrings.deletePhoto(lang.language) },
            actions: { item in
                [
                    AppDialogAction(AppStrings.delete(lang.language), kind: .destructive) {
                        deleteOwnPhoto(item)
                    }
                ]
            }
        )
        .sheet(isPresented: Binding(
            get: { storyShare != nil },
            set: { if !$0 { storyShare = nil } }
        )) {
            if let share = storyShare {
                // The sheet sizes its own detent from its measured content.
                StoryShareSheet(data: share.data, shareUrl: share.url)
                    .presentationDragIndicator(.visible)
                    .environmentObject(lang)
                    // Sheets are separate presentations — the app-root
                    // preferredColorScheme does not reach them.
            }
        }
        .sheet(isPresented: $showPublishSheet) {
            PublishTripSheet(
                language: lang.language,
                message: publishConfirmMessage,
                cloudSyncOff: !settings.cloudSyncEnabled,
                descriptionText: trip?.tripDescription ?? "",
                excludeFromDiscovery: pendingPublishExcludeFromDiscovery,
                trip: debugPublishTrip ?? trip,
                onEditHidden: {
                    showPublishSheet = false
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 260_000_000)
                        showHiddenPartsEditor = true
                    }
                },
                onQuickHide: { edge in
                    guard let trip else { return }
                    var parts = trip.hiddenParts ?? TripHiddenParts()
                    if edge == .start { parts.startMetres = 500 } else { parts.endMetres = 500 }
                    CoreDataTripRepository(persistenceController: .shared).updateHiddenParts(for: trip.id, parts: parts)
                    reloadAfterHiddenPartsEdit(tripId: trip.id)
                },
                onPublish: { desc, exclude in
                    handlePublishConfirm(descriptionText: desc, excludeFromDiscovery: exclude)
                }
            )
            .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showHiddenPartsEditor, onDismiss: { hiddenEditorFocusCoordinate = nil }) {
            if let trip {
                HiddenPartsEditorView(
                    trip: trip,
                    onSave: { parts in
                        CoreDataTripRepository(persistenceController: .shared)
                            .updateHiddenParts(for: trip.id, parts: parts)
                        reloadAfterHiddenPartsEdit(tripId: trip.id)
                    },
                    onRename: {
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 260_000_000)
                            showEditSheet = true
                        }
                    },
                    initialFocusCoordinate: hiddenEditorFocusCoordinate
                )
                .environmentObject(lang)
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showHiddenQuestionForPublish) {
            HiddenEdgesQuestionSheet(onboarding: false) { metres in
                var settings = PrivacySettings.load()
                settings.edgeMetres = metres
                settings.save()
                UserDefaults.standard.set(true, forKey: "privacy.edgeQuestionAnswered")
                UserDefaults.standard.set(false, forKey: "privacy.edgeQuestionPendingOnPublish")
                showHiddenQuestionForPublish = false
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 260_000_000)
                    showPublishSheet = true
                }
            }
            .environmentObject(lang)
        }
        .sheet(item: $reactorsPeek) { peek in
            ReactionsListSheet(
                tripId: tripId,
                initialEmoji: peek.emoji,
                onSelectUser: { author in
                    reactorsPeek = nil
                    // Pushing in the same runloop as the dismissal drops one
                    // of the two — the feed's peek learned this the same way.
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 260_000_000)
                        if let pushPath {
                            pushPath.wrappedValue.cappedAppend(.profile(author.id, author))
                        } else {
                            selectedReactorAuthor = author
                        }
                    }
                }
            )
            .environmentObject(lang)
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $signInPrompt) { action in
            SignInPromptSheet(action: action)
                .environmentObject(lang)
                .environmentObject(auth)
        }
        // Паспорт машины пушится в тот же стек, что и всё остальное с этого
        // экрана: «а что ещё она видела» — продолжение поездки, а не шторка
        // поверх неё.
        .navigationDestination(item: $openVehicleId) { id in
            VehicleDetailView(vehicleId: id)
                .environmentObject(lang)
        }
        // Путешествие — продолжение поездки, а не шторка поверх неё: тот же
        // стек, что у паспорта машины. Отдельным модификатором, чтобы место
        // назначения не добавляло выражений в и без того длинную цепочку.
        .modifier(TripDetailJourneyDestination(
            journeyId: $openedJourneyId, lang: lang, enabled: isOwn))
        .sheet(isPresented: $showEditSheet) {
            if let t = trip {
                TripEditSheet(
                    trip: t,
                    vehicles: settings.vehicles,
                    onEditHiddenParts: {
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 260_000_000)
                            showHiddenPartsEditor = true
                        }
                    },
                    onSave: { newTitle, newNotes, newVehicleId, newVisibility, newIsTransfer in
                        let saved = applyEdits(
                            title: newTitle, notes: newNotes,
                            vehicleId: newVehicleId, isTransfer: newIsTransfer, to: t
                        )
                        // Access last, and only once the text is safely written:
                        // publishing and hiding both raise a confirmation, and
                        // this screen owns them. Flipping between the two
                        // public levels (profileAndDiscovery ↔ profileAndFollowers)
                        // is non-destructive and applies synchronously on the same
                        // tick so SyncQueue never pushes the edited text with the
                        // previous discovery visibility.
                        guard saved, newVisibility != t.visibility else { return }
                        if newVisibility != .onlyMe && !t.isPrivate {
                            if auth.isSignedIn || !t.isOnServer {
                                applyVisibilityChange(
                                    isPrivate: false,
                                    excludeFromDiscovery: newVisibility.excludeFromDiscovery
                                )
                            } else {
                                Task { @MainActor in
                                    try? await Task.sleep(nanoseconds: 260_000_000)
                                    signInPrompt = .publish
                                }
                            }
                            return
                        }
                        Task { @MainActor in
                            try? await Task.sleep(nanoseconds: 260_000_000)
                            if newVisibility == .onlyMe {
                                requestUnpublish()
                            } else {
                                requestPublish(excludeFromDiscovery: newVisibility.excludeFromDiscovery)
                            }
                        }
                    }
                )
                .environmentObject(lang)
            }
        }
        .sheet(isPresented: $showCompanionsPicker) {
            if let t = trip {
                CompanionsPickerSheet(tripId: t.id)
                    .environmentObject(lang)
                    .environmentObject(themeManager)
            }
        }
        .sheet(isPresented: $showCompanionsRoster) {
            if let t = trip {
                CompanionsRosterSheet(
                    tripId: t.id, isOwn: isOwn, cachedCompanions: t.companions,
                    canInvite: t.isOnServer, isOnServer: t.isOnServer
                )
                .environmentObject(lang)
                .environmentObject(themeManager)
            }
        }
        // Copy kept verbatim from the alert this replaced — including the two
        // literals, which never went through AppStrings. `makePrivateAction`
        // is the one string of the three that already had a key with exactly
        // this wording in both languages.
        .appConfirm(
            isPresented: $unpublishConfirm,
            title: AppStrings.tripDetailMakeTripPrivate(lang.language),
            message: unpublishMessageText,
            actions: [
                AppDialogAction(
                    AppStrings.makePrivateAction(lang.language),
                    kind: .destructive
                ) { applyPrivacyChange(isPrivate: true) }
            ]
        )
    }

    private func handleCheckpointChange(_ note: Notification) {
        guard let changed = note.object as? UUID, changed == tripId else { return }
        reloadCheckpoints()
    }

    // MARK: - Caches

    /// A full re-read may carry new route points even if its id, dates and
    /// photos are unchanged. Every replacement invalidates pending photo work;
    /// checking a revision after an await avoids comparing thousands of points.
    private func replaceTrip(with updated: Trip) {
        photoGeometryRevision &+= 1
        pinsTask?.cancel()
        trip = updated
        // The keyed task schedules the next rebuild after the view updates.
    }

    /// The map draws hidden runs and locks from caches built off the trip, so
    /// an edit rebuilds them at once. In TestFlight 101 they waited for the
    /// next opening of the screen, and «Готово» looked like it did nothing.
    private func reloadAfterHiddenPartsEdit(tripId: UUID) {
        guard let updated = viewModel.tripDetail(id: tripId) else { return }
        replaceTrip(with: updated)
        buildCaches(for: updated)
    }

    private func openHiddenEditor(at coordinate: CLLocationCoordinate2D) {
        guard isOwn else { return }
        Haptics.selection()
        hiddenEditorFocusCoordinate = coordinate
        showHiddenPartsEditor = true
    }

    /// One-pass derivation of everything the body must not recompute per
    /// frame: full coords for the fullscreen map, downsampled poster/
    /// playback series, chart series and the movement/altitude stats.
    private func buildCaches(for t: Trip, replay: TripReplayInput? = nil) {
        let shouldMaskForFilming = isOwn && filmingMode.isActive
        let privacyResolution = isOwn ? HiddenPartsResolver.resolve(
            points: t.trackPoints, recordingBreaks: t.recordingBreaks,
            startMetres: t.hiddenParts?.startMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            endMetres: t.hiddenParts?.endMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            sections: t.hiddenParts?.sections ?? [], zone: HomeSettings.load().activeZone) : nil
        cachedHiddenRuns = (isOwn && !shouldMaskForFilming) ? (privacyResolution?.hiddenRuns.map { $0.map(\.coordinate) } ?? []) : []
        // Пока точки не пришли, ответа нет: пункт остаётся, решает модель проявления.
        revealHasPublicRoute = t.trackPoints.isEmpty || !(privacyResolution?.previewPoints.isEmpty ?? false)
        cachedHiddenLocks = (isOwn && !shouldMaskForFilming) ? (privacyResolution?.lockPoints ?? []) : []
        let mask = shouldMaskForFilming ? privacyResolution : nil
        let routeRuns: [[TrackPoint]]
        if let mask { routeRuns = mask.visibleRuns }
        else {
            let annotated = RecordingBreaks.annotate(t.trackPoints, breaks: t.recordingBreaks)
            var runs: [[TrackPoint]] = []
            for point in annotated {
                if runs.last?.last?.recordingSegmentIndex != point.recordingSegmentIndex { runs.append([]) }
                runs[runs.count - 1].append(point)
            }
            routeRuns = runs
        }
        var breakOffsets: [Int] = []
        var routePointCount = 0
        for (index, run) in routeRuns.enumerated() {
            if index > 0 { breakOffsets.append(routePointCount) }
            routePointCount += run.count
        }
        cachedRouteBreaks = breakOffsets
        let pts = routeRuns.flatMap { $0 }
        if pts.count > 1 {
            localReplayInput = replay ?? TripReplayInput(points: pts)
            cachedCoordinates = pts.map(\.coordinate)
            cachedSpeeds = pts.map(\.speed)

            // Графики — не по всем точкам (спека §2.4). Скорость: грубые точки
            // да (доплер честен и при плохой позиции), достроенные нет — у них
            // скорости нет вовсе. Высота: только точки, которым можно верить.
            // Километры каждого ряда набираются по его же точкам.
            let elev = Self.chartSeries(t.measuredPoints) { $0.altitude }
            // Метры в секунду, а не километры в час: график красится по
            // `SpeedColorScale` (СИ) и подписывается `Measure` (СИ).
            let spd = Self.chartSeries(pts.filter { !$0.isInterpolated }) { max(0, $0.speed) }
            // A dead-flat altitude series (simulator, barometer-less data)
            // renders as a meaningless line — hide the section instead.
            let altValues = elev.map(\.y)
            let flat = (altValues.max() ?? 0) - (altValues.min() ?? 0) <= 0.5
            elevationSeries = flat ? [] : elev
            hasElevation = !flat && t.source == .recorded
            speedSeries = spd

            cachedDrivingTime = t.drivingTime
            cachedStoppedTime = t.stoppedTime
            let measured = t.measuredPoints
            var gain: Double = 0
            for i in measured.indices.dropFirst() {
                let delta = measured[i].altitude - measured[i - 1].altitude
                if delta > 0 { gain += delta }
            }
            cachedElevationGain = gain
            cachedMaxAltitude = measured.map(\.altitude).max() ?? 0
        } else if let preview = t.previewPolyline {
            // Trips synced down via /sync/pull only carry metadata + the
            // preview polyline (server doesn't return full trackPoints).
            // The poster renders the simplified polyline accent-colored;
            // charts and the moving/stops bar stay hidden (no series).
            cachedCoordinates = Trip.decodePolyline(preview)
            hasElevation = false
            localReplayInput = TripReplayInput(coords: cachedCoordinates, speeds: [], timestamps: [])
            cachedSpeeds = []
            // Remember WHERE these coordinates came from. A preview polyline is
            // RDP-simplified, so on a motorway its points sit kilometres apart —
            // and RouteMapView's 1km gap-splitting reads every one of those as a
            // break in the track, drops each singleton segment, and ends up with
            // nothing to draw and no bounds to zoom to. A stranger's intercity
            // trip opened onto a world map with two pins on it.
            isPreviewRoute = true
        }
    }

    private func hiddenPartsSummary(_ trip: Trip) -> String {
        let defaults = PrivacySettings.load().edgeMetres ?? 0
        func formatted(_ value: Int?) -> String {
            let metres = value ?? defaults
            return metres == 0 ? "" :
                Measure.radius(metres: Double(metres), unit: distanceUnit, lang: lang.language)
        }
        return AppStrings.hiddenSummary(
            lang.language,
            start: formatted(trip.hiddenParts?.startMetres),
            end: formatted(trip.hiddenParts?.endMetres),
            sections: trip.hiddenParts?.sections.count ?? 0
        )
    }

    /// Ряд графика по своим точкам. Километры считаются по координатам
    /// напрямую, без `CLLocation`: десятичасовая поездка — десятки тысяч
    /// точек, и столько аллокаций заметны рывком при открытии экрана.
    private static func chartSeries(_ points: [TrackPoint],
                                    value: (TrackPoint) -> Double) -> [DetailChartPoint] {
        guard points.count > 1 else { return [] }
        var cumulativeKm = [Double](repeating: 0, count: points.count)
        var running = 0.0
        for i in 1..<points.count {
            running += GeometryUtils.haversineDistance(points[i - 1].coordinate, points[i].coordinate)
            cumulativeKm[i] = running / 1000
        }
        let buckets = ChartSeriesBuilder.buckets(
            cumulativeKm: cumulativeKm, values: points.map(value),
            dates: points.map(\.timestamp), totalKm: running / 1000
        )
        return buckets.enumerated().map { i, b in
            DetailChartPoint(id: i, x: b.km, y: b.mean, date: b.date, yMin: b.low, yMax: b.high)
        }
    }

    /// Prepared values only: the fullscreen map reads this three times per
    /// update, including updates during its expansion animation.
    private var replayInput: TripReplayInput {
        remoteTrack.isEmpty ? localReplayInput : remoteReplayInput
    }

    private func seedCaches(from social: SocialFeedTrip) {
        cachedDrivingTime = Double(social.drivingTime ?? 0)
        cachedStoppedTime = Double(social.stoppedTime ?? 0)
        cachedElevationGain = social.elevation ?? 0
        cachedMaxAltitude = social.maxAltitude ?? 0
        // `nil` — клиент старше 0.5.6 высоты не слал; вписанную рукой поездку
        // по высоте не меряли вовсе. Набор не больше полуметра — тот же
        // плоский трек, по которому у своей поездки прячется график.
        hasElevation = (social.source ?? .recorded) == .recorded
            && social.maxAltitude != nil
            && (social.elevation ?? 0) > 0.5
    }

    /// Draws the screen from a copy of the feed's payload — on arrival, and
    /// again after a refresh. One function for both so a re-read can never
    /// update half of what the first render set.
    private func apply(_ item: SocialFeedTrip) {
        refreshedSocial = item
        myReaction = item.myReaction
        let adapted = Trip(social: item)
        replaceTrip(with: adapted)
        buildCaches(for: adapted)
        seedCaches(from: item)
    }

    /// Re-reads someone else's trip from the server.
    ///
    /// The owner can rename it, rewrite its notes or make it private while we
    /// are looking at it, and none of that reaches a screen whose only copy is
    /// the feed payload it was opened with. `/social/trip` is the feed's own
    /// item shape for a single id, behind the feed's own visibility gate.
    ///
    /// Failure is deliberately silent and total: on a refused or unreachable
    /// re-read the screen keeps showing what it already had. A trip made
    /// private mid-view is a `TRIP_NOT_PUBLIC` here, and tearing the screen
    /// down under someone in the middle of reading is a worse answer than
    /// letting them finish with the copy they arrived holding — the next
    /// opening of it, from a feed that no longer lists it, is where that
    /// belongs.
    private func refreshRemoteTrip() async {
        let res: SocialTripResponse
        do {
            res = try await APIClient.shared.post(
                APIEndpoint.socialTrip,
                body: SocialTripRequest(tripId: tripId, includeTrack: true),
                requiresAuth: AuthService.shared.isSignedIn
            )
        } catch let error as APIError {
            // The one refusal worth showing: the author closed the trip. Every
            // other failure keeps the copy we already have on screen.
            if case .unknownServer(let code, _) = error, code == "TRIP_NOT_PUBLIC" {
                accessDenied = true
            }
            return
        } catch {
            return
        }
        if let track = res.track {
            remoteTrack = track
            remotePlaybackBreaks = res.breaks ?? []
            remoteReplayInput = TripReplayInput(
                coords: track.map { CLLocationCoordinate2D(latitude: $0.lat, longitude: $0.lon) },
                speeds: track.map(\.speed), timestamps: track.map(\.t))
        }
        // Nothing changed is the ordinary case for a refresh, and applying an
        // identical copy is not free: it rebuilds the trip, re-decodes the
        // route and hands the map a new object to fit itself to. Comparing
        // first keeps a pull that finds no news from visibly redrawing.
        guard res.item != liveSocial else { return }
        apply(res.item)
    }

    private func loadRemotePhotos() async {
        do {
            let res: SocialTripPhotosResponse = try await APIClient.shared.post(
                APIEndpoint.socialTripPhotos,
                body: SocialTripPhotosRequest(tripId: tripId),
                requiresAuth: AuthService.shared.isSignedIn
            )
            remotePhotos = res.photos
            photosLoadFailed = false
        } catch {
            // Non-fatal: the strip stays hidden rather than the screen failing.
            remotePhotos = []
            photosLoadFailed = true
        }
    }

    /// Task 6: a companion's pick goes straight to the server —
    /// `CompanionPhotoUploadController` never touches `remotePhotos`
    /// itself, so this function is the ONLY place that can change what the
    /// strip shows, and it only ever does so by reloading from source of
    /// truth (never an optimistic local append). `succeededAny` is exactly
    /// "at least one image landed on the server" — on a wholly-failed pick
    /// this stays `false`, `loadRemotePhotos()` never runs, and the strip
    /// is left exactly as it was: no phantom thumbnail, no half-state.
    ///
    /// Review fix: the reload that follows a successful upload is its OWN
    /// network call and can itself fail — previously that meant
    /// `loadRemotePhotos()`'s own failure path (`remotePhotos = []`) wiped
    /// out photos that were already on screen before this pick, with no
    /// message at all. Captures the strip's contents beforehand and
    /// restores them if the reload comes back failed, so a transient
    /// second-call blip never blanks anything that was already visible.
    private func uploadCompanionPhotos(_ images: [UIImage]) async {
        let succeededAny = await companionPhotoUpload.upload(tripId: tripId, images: images)

        var reloadFailed = false
        if succeededAny {
            let photosBeforeReload = remotePhotos
            await loadRemotePhotos()
            if photosLoadFailed {
                // `loadRemotePhotos()` just set `remotePhotos = []` — that's
                // correct for ITS OWN failure path (nothing has ever loaded
                // yet), but wrong here: we know good data existed a moment
                // ago. `resolvedPhotosAfterReload` is the pure, tested rule;
                // also un-flip `photosLoadFailed` so it doesn't drift out of
                // sync with `remotePhotos` for any other reader of that flag
                // on this screen.
                remotePhotos = CompanionPhotoUploadModel.resolvedPhotosAfterReload(
                    previous: photosBeforeReload, reloaded: remotePhotos, reloadFailed: true)
                photosLoadFailed = false
                reloadFailed = true
            }
        }

        if reloadFailed {
            // The upload itself may have fully succeeded — this toast is
            // about the SEPARATE refresh call, not the upload, so it must
            // never be conflated with (or overwritten by) the batch outcome
            // toast below.
            toastItem = ToastItem(type: .error, message: AppStrings.companionPhotoReloadFailed(lang.language))
            return
        }

        // Degraded/partial are NOT the same as an outright failure — the
        // photo(s) ARE on the trip, just not all at full quality or not
        // all of them at all — so each gets its own distinct wording,
        // never collapsed into a flat "couldn't upload".
        switch companionPhotoUpload.lastBatchOutcome {
        case .allFull, nil:
            break
        case .allSucceededSomeDegraded:
            toastItem = ToastItem(type: .info, message: AppStrings.companionPhotoUploadDegraded(lang.language))
        case .partial(let succeeded, let total):
            toastItem = ToastItem(type: .info, message: AppStrings.companionPhotoUploadPartial(succeeded, total, lang.language))
        case .allFailed:
            toastItem = ToastItem(type: .error, message: AppStrings.companionPhotoUploadFailed(lang.language))
        }
    }

    // MARK: - Story Share

    private func openStoryShare(for trip: Trip) async {
        guard !isGeneratingShare else { return }
        isGeneratingShare = true
        defer { isGeneratingShare = false }

        let authorName = AuthService.shared.userName
            ?? (AppStrings.tripDetailMyTrip(lang.language))
        let authorEmoji = settings.avatarEmoji
        let data = StoryShareData.from(trip, authorName: authorName, authorEmoji: authorEmoji, unit: distanceUnit, lang: lang.language)

        // If signed in, try to generate a public share link via the server.
        // If offline or not signed in — fall back to image-only share.
        var url: String?
        if AuthService.shared.isSignedIn {
            do {
                let req = SocialShareRequest(tripId: trip.id, expiresInDays: nil)
                let res: SocialShareResponse = try await APIClient.shared.post(
                    APIEndpoint.socialShare, body: req)
                url = res.shareUrl
            } catch {
                url = nil
            }
        }

        storyShare = (data, url)
    }

    /// Добавить выбранные снимки к поездке.
    ///
    /// Вынесено из `body`: обработчик дорос до размера, на котором вывод типов
    /// в SwiftUI-выражении перестал укладываться в разумное время, и сборка
    /// падала не на ошибке, а на таймауте компилятора.
    private func handlePickedPhotos(_ picked: [PickedPhoto]) {
        guard !picked.isEmpty else { return }
        // Owner path writes straight to CoreData via TripManager. A companion
        // has no local TripEntity for this trip (and must never get one).
        guard isOwn else {
            // Путь попутчика грузит снимки на сервер: там ни времени съёмки,
            // ни координаты пока не принимают.
            let images = picked.map(\.image)
            pickedImages = []
            Task { await uploadCompanionPhotos(images) }
            return
        }

        var added = 0
        for item in picked {
            let photo = mapVM.tripManager.addPhoto(
                to: tripId, image: item.image,
                capturedAt: item.meta.capturedAt,
                latitude: item.meta.latitude, longitude: item.meta.longitude)
            if let photo {
                trip?.photos.append(photo)
                added += 1
            }
        }
        pickedImages = []
        // Say it landed. The picker shows the whole library — the photos you
        // just added are in it too — so without this the only difference
        // between "added two" and "changed nothing" was counting tiles.
        if added > 0 {
            toastItem = ToastItem(
                type: .success,
                message: AppStrings.photosAdded(added, lang.language))
        }
    }

    /// Страницы полноэкранного просмотра снимков.
    ///
    /// Вынесено из `body` по той же причине, что и заготовка загрузки: тело
    /// экрана переросло порог вывода типов, и компилятор начал падать по
    /// таймауту в случайных местах.
    private func fullScreenPhotoPages() -> [PhotoFullScreenView.Page] {
isOwn
            ? ownPhotoItems.map { item in
                let source: FullScreenPhotoSource
                switch item.source {
                case .local(let filename), .missing(let filename):
                    // A missing row goes in as the local page it is —
                    // the viewer's own failure state (broken-photo
                    // glyph) is exactly the right screen, and it is
                    // the one place that offers the bin, so the user
                    // can retire the row themselves.
                    source = .local(filename: filename)
                case .remote(let thumbnailURL, let originalURL):
                    source = .remote(url: originalURL ?? thumbnailURL)
                }
                return .init(id: item.id, source: source, timestamp: item.timestamp)
            }
            : remotePhotos.map {
                .init(
                    id: $0.id,
                    source: .remote(url: $0.originalUrl ?? $0.thumbnailUrl),
                    timestamp: $0.timestamp
                )
            }
    }

    /// Заготовка экрана, пока поездка читается.
    ///
    /// Вынесена из `body` не ради красоты: тело выросло до размера, на котором
    /// вывод типов в SwiftUI перестаёт укладываться в отведённое время, и
    /// сборка падает по таймауту в случайном месте — не там, где ошибка.
    @ViewBuilder
    private func loadingSkeleton(_ c: AppTheme.Colors) -> some View {
        VStack(spacing: 0) {
            TripDetailRoutePlaceholder(coordinates: openingPreview?.previewCoordinates ?? [])
                .frame(height: posterHeight)
            VStack(alignment: .leading, spacing: 22) {
                if let preview = openingPreview {
                    VStack(alignment: .leading, spacing: 10) {
                        titleBlock(trip: preview, c: c)
                        chipsRow(trip: preview, c: c).allowsHitTesting(false)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        RoundedRectangle(cornerRadius: 4).fill(c.cardAlt).frame(width: 200, height: 12)
                        RoundedRectangle(cornerRadius: 4).fill(c.cardAlt).frame(width: 160, height: 32)
                        RoundedRectangle(cornerRadius: 16).fill(c.cardAlt).frame(height: 28)
                    }
                    .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 10) {
                    DetailSectionHeader(text: AppStrings.detailsSection(lang.language))
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        if let preview = openingPreview {
                            DetailStatCard(value: tripDistance(preview, lang.language).value,
                                           unit: tripDistance(preview, lang.language).unit,
                                           label: AppStrings.distance(lang.language), color: AppTheme.green)
                            DetailStatCard(segments: TripDetailFormat.durationSegments(preview.duration, lang: lang.language),
                                           label: AppStrings.duration(lang.language), color: AppTheme.accent)
                        }
                        ForEach(0..<4, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 14).fill(c.cardAlt).frame(height: 66)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 22)
            Spacer()
        }
    }

    /// Расставить снимки поездки по маршруту и подготовить миниатюры.
    ///
    /// Миниатюры готовятся здесь, а не в карте: `MKAnnotationView` берёт
    /// картинку синхронно, и чтение с диска внутри него подвесило бы карту.
    private func rebuildPhotoPins() async {
        guard !Task.isCancelled else { return }
        guard let trip, isOwn else {
            photoPins = []
            checkpointMarkers = []
            tripMoments = []
            placeChips = [:]
            segmentHistory = [:]
            return
        }
        let shouldMaskForFilming = filmingMode.isActive
        let mask = shouldMaskForFilming ? HiddenPartsResolver.resolve(
            points: trip.trackPoints, recordingBreaks: trip.recordingBreaks,
            startMetres: trip.hiddenParts?.startMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            endMetres: trip.hiddenParts?.endMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            sections: trip.hiddenParts?.sections ?? [], zone: HomeSettings.load().activeZone) : nil
        let photos = trip.photos.filter { photo in
            guard let mask else { return true }
            return !HiddenPartsResolver.photoIsHidden(
                capturedAt: photo.capturedAt, coordinate: photo.exifCoordinate,
                resolution: mask, points: trip.trackPoints, zone: HomeSettings.load().activeZone)
        }
        let checkpoints = trip.checkpoints.filter { checkpoint in
            guard let mask else { return true }
            return !mask.hiddenRanges.contains { $0.from <= checkpoint.timestamp && checkpoint.timestamp <= $0.to }
        }
        let points = mask?.visiblePoints ?? trip.trackPoints

        // Geometry uses one immutable snapshot off the main actor. A photo's
        // distance prefix and reading are shared by its pin and its moment.
        let geometryRevision = photoGeometryRevision
        guard let prepared = try? await TripPhotoPlacement.prepareAsync(
            photos: photos, checkpoints: checkpoints,
            points: points, startDate: trip.startDate) else { return }
        func isCurrentSnapshot() -> Bool {
            !Task.isCancelled && isOwn && self.trip?.id == trip.id
                && photoGeometryRevision == geometryRevision && self.trip?.startDate == trip.startDate
                && self.trip?.photos == trip.photos && self.trip?.checkpoints == trip.checkpoints
        }
        guard isCurrentSnapshot() else { return }
        let links = prepared.links
        let placed = prepared.placed
        var pins: [PhotoPin] = []
        for item in placed {
            let image = await PhotoStorageService.loadThumbnail(filename: item.filename, maxSize: 80)
            guard isCurrentSnapshot() else { return }
            // «Сколько до сюда» готовит экран: у него трек, единица и язык.
            // Карточка предпросмотра под булавкой только печатает готовое.
            let reading = prepared.fixes[item.id].map {
                CheckpointReading.text(
                    elapsed: $0.elapsedFromStart, metres: $0.distanceFromStart,
                    unit: distanceUnit, lang: lang.language)
            }
            pins.append(PhotoPin(
                id: item.id, latitude: item.latitude, longitude: item.longitude, image: image,
                accessibilityLabel: AppStrings.nounPhotos(lang.language, 1),
                reading: reading, filename: item.filename))
        }
        var markers: [CheckpointMarker] = []
        for (index, checkpoint) in checkpoints.enumerated() {
            // Отметка без места на карту не идёт (0.8.3): она вернулась с
            // сервера обрезанной приватной зоной, и рисовать её в Гвинейском
            // заливе значило бы соврать координатой. В «Моментах» она есть.
            guard checkpoint.hasCoordinate else { continue }
            var image: UIImage?
            let linked = links[checkpoint.id] ?? []
            if let cover = linked.first {
                image = await PhotoStorageService.loadThumbnail(filename: cover.filename, maxSize: 120)
                guard isCurrentSnapshot() else { return }
            }
            markers.append(CheckpointMarker(
                id: checkpoint.id,
                latitude: checkpoint.latitude, longitude: checkpoint.longitude,
                number: index + 1,
                name: checkpoint.name ?? AppStrings.checkpointDefaultName(lang.language, number: index + 1),
                reading: CheckpointReading.text(
                    elapsed: checkpoint.elapsedFromStart,
                    metres: checkpoint.distanceFromStart,
                    unit: distanceUnit,
                    lang: lang.language),
                image: image,
                photoCount: linked.count,
                timestamp: checkpoint.timestamp,
                coverPhotoId: linked.first?.id))
        }
        guard isCurrentSnapshot() else { return }
        checkpointPhotoLinks = links
        photoPins = pins
        checkpointMarkers = markers

        // Свободные снимки для ленты — те же, что стоят булавками на карте,
        // но с «сколько до сюда»: ленте нужны время и километры, не координата.
        let photosByID = Dictionary(photos.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let loose: [TripMoments.PlacedPhoto] = placed.compactMap { item in
            guard let photo = photosByID[item.id], let fix = prepared.fixes[item.id] else { return nil }
            return TripMoments.PlacedPhoto(photo: photo, fix: fix)
        }
        tripMoments = TripMoments.build(checkpoints: trip.checkpoints, links: links, loose: loose)
        reloadPlaceChips()
        reloadSegmentHistory()
        reloadEnergy()
        // Открыты на конкретную отметку (из экрана места) — та же прокрутка,
        // что у тапа по маркеру на карте, лишь бы отметка правда нашлась.
        // Один раз: иначе каждый повторный rebuildPhotoPins() отправлял бы
        // обратно к отметке, с которой уже ушли.
        if case .checkpoint(let id) = focus, !focusConsumed, tripMoments.contains(where: { $0.id == id }) {
            momentScrollTarget = id
            focusConsumed = true
        }
    }

    /// Чипы мест — по отметкам с `placeId`; считается здесь на загрузке и по
    /// `.placesChanged` (см. `tripDetailBody`), не в `body`: `stats(for:)`
    /// ходит в базу. Отметка, чьё место успели удалить, чипа не получает —
    /// `placeId` у неё остаётся (надгробие, см. CLAUDE.md «Места»), и без
    /// проверки по живым местам чип показывал бы «Первый раз здесь» на месте,
    /// которого больше нет.
    private func reloadPlaceChips() {
        guard let trip, isOwn else { placeChips = [:]; return }
        let alive = Set(PlaceManager.shared.places.map(\.id))
        placeChips = Dictionary(uniqueKeysWithValues: trip.checkpoints.compactMap { cp -> (UUID, PlaceChip)? in
            guard let placeId = cp.placeId, alive.contains(placeId) else { return nil }
            return (cp.id, PlaceChip.build(placeId: placeId, stats: PlaceManager.shared.stats(for: placeId)))
        })
    }

    /// Открыть снимок, нажатый на карте или в ленте.
    ///
    /// Раньше здесь стояла задержка в 450 мс: просмотрщик был ВТОРЫМ
    /// `fullScreenCover`, а поверх открытой карты UIKit второй такой молча
    /// отклоняет («already presenting»), — приходилось опускать карту, ждать,
    /// пока она доиграет, и только потом поднимать снимок. Карта больше не
    /// системная презентация, а слой внутри экрана, поэтому ждать нечего.
    private func openPhoto(id: UUID) {
        guard let index = ownPhotoItems.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.easeInOut(duration: 0.2)) { selectedPhotoIndex = index }
    }

    /// Что делать, когда человек подтвердил место на карте.
    ///
    /// Отдельным свойством, а не тернарником прямо в вызове: с замыканием
    /// внутри списка из десятка аргументов вывод типов перестаёт укладываться
    /// в разумное время, и сборка падает по таймауту компилятора.
    private var checkpointAdder: ((TripRouteLocator.Fix) -> Void)? {
        guard isOwn else { return nil }
        // Имя не запекаем: «Отметка 2» в базе разошлась бы с номером в списке
        // (он по времени) и с языком телефона. Номер — при показе.
        return { fix in
            guard let id = trip?.id else { return }
            mapVM.tripManager.addCheckpoint(to: id, at: fix)
            reloadCheckpoints()
        }
    }

    /// Где снят этот кадр — по координате в нём или по времени и треку.
    private func placement(ofPhoto photoId: UUID) -> TripRouteLocator.Fix? {
        guard let trip, let photo = trip.photos.first(where: { $0.id == photoId }) else { return nil }
        if let coordinate = photo.exifCoordinate,
           let pass = TripRouteLocator.passes(
               near: coordinate, in: trip.trackPoints, radius: 300, startDate: trip.startDate).first {
            return pass
        }
        if let capturedAt = photo.capturedAt {
            return TripRouteLocator.fix(at: capturedAt, in: trip.trackPoints, startDate: trip.startDate)
        }
        return nil
    }

    private func canMarkPlace(fromPhoto photoId: UUID) -> Bool {
        placement(ofPhoto: photoId) != nil
    }

    /// Просмотрщик — отдельным методом. Ours from disk, someone else's from the
    /// server, and a companion's remote-only upload on OUR OWN trip — one viewer
    /// either way (canon 117:1086 и его социальный близнец 117:1589).
    ///
    /// Вынесено из `body` не для порядка: с двумя новыми замыканиями вызов
    /// перестал проходить вывод типов за разумное время (см. CLAUDE.md про
    /// предел `TripDetailView`).
    private func photoViewer(index: Int) -> PhotoFullScreenView {
        PhotoFullScreenView(
            pages: fullScreenPhotoPages(),
            initialIndex: index,
            region: trip?.region,
            language: lang.language,
            // Deleting was only ever a long press on a thumbnail — an
            // affordance with nothing on screen to suggest it. The viewer is
            // where you decide a picture isn't worth keeping, so the bin lives
            // here too. Own trips only: on someone else's, deleting isn't ours
            // to offer (the server authorises the TRIP owner).
            onDelete: deletePhotoHandler,
            onMarkPlace: markPlaceHandler,
            canMarkPlace: canMarkPlaceHandler,
            onDismiss: { withAnimation(.easeInOut(duration: 0.2)) { selectedPhotoIndex = nil } }
        )
    }

    private var deletePhotoHandler: ((UUID) -> Void)? {
        guard isOwn else { return nil }
        return { [self] pageId in
            guard let item = ownPhotoItems.first(where: { $0.id == pageId }) else { return }
            selectedPhotoIndex = nil
            deleteOwnPhoto(item)
        }
    }

    // Замыкания с явными типами — вне вызова просмотрщика. Внутри `body`
    // компилятор уже на пределе (см. CLAUDE.md), и два лишних безымянных
    // замыкания в одном вызове роняют его по таймауту.
    private var markPlaceHandler: ((UUID) -> Void)? {
        guard isOwn else { return nil }
        return { [self] pageId in markPlace(fromPhoto: pageId) }
    }

    private var canMarkPlaceHandler: ((UUID) -> Bool)? {
        guard isOwn else { return nil }
        return { [self] pageId in canMarkPlace(fromPhoto: pageId) }
    }

    /// Снимок становится отметкой. Если отметка в этом месте уже есть — снимок
    /// становится её обложкой, а не плодит вторую точку в трёх метрах.
    private func markPlace(fromPhoto photoId: UUID) {
        guard let trip, let fix = placement(ofPhoto: photoId) else { return }
        if let existing = trip.checkpoints.first(where: {
            abs($0.timestamp.timeIntervalSince(fix.timestamp)) <= TripCheckpointPhotos.timeWindow
        }) {
            mapVM.tripManager.attachPhoto(photoId, toCheckpoint: existing)
        } else {
            mapVM.tripManager.addCheckpoint(to: trip.id, at: fix, photoId: photoId)
        }
        reloadCheckpoints()
        toastItem = ToastItem(type: .success, message: AppStrings.checkpointMarkPlace(lang.language))
    }

    /// Место живёт во вкладке «Места»; экран поездки — в ленте или профиле.
    private func openPlace(_ id: UUID) {
        NotificationCenter.default.post(name: .openPlace, object: id)
    }

    /// Перечитать отметки после правки.
    ///
    /// Отдельной функцией, потому что зовётся из трёх мест, и каждое из них
    /// однажды забыло бы: экран рисуется из `trip`, и без перечитывания
    /// переименованная отметка остаётся со старым именем до выхода с экрана.
    private func reloadCheckpoints() {
        guard let id = trip?.id,
              let fresh = mapVM.tripManager.tripDetail(id: id) else { return }
        trip?.checkpoints = fresh.checkpoints
        // Отрезки живут при отметках: удаление отметки уносит их с собой, и
        // без этой строки скобка в ленте пережила бы свою отметку до выхода
        // с экрана.
        trip?.segments = fresh.segments
        reloadSegmentHistory()
        restartPinsRebuild()
    }

    /// История отрезков — по проездам обоих их мест (0.6.8).
    ///
    /// Считается здесь, рядом с `reloadPlaceChips` и по тем же поводам:
    /// `passes(for:)` ходит в базу на каждый вызов, и в `body` ему не место.
    /// Отрезок, у которого хоть одна отметка не стала местом (или чьё место
    /// успели удалить — надгробие в `placeId`, см. CLAUDE.md «Места»),
    /// истории не получает: ответить ему нечем.
    private func reloadSegmentHistory() {
        guard let trip, isOwn, !trip.segments.isEmpty else { segmentHistory = [:]; return }
        let alive = Set(PlaceManager.shared.places.map(\.id))
        func placeId(_ checkpointId: UUID) -> UUID? {
            guard let id = trip.checkpoints.first(where: { $0.id == checkpointId })?.placeId,
                  alive.contains(id) else { return nil }
            return id
        }
        var passesByPlace: [UUID: [PlacePass]] = [:]
        func passes(_ placeId: UUID) -> [PlacePass] {
            if let cached = passesByPlace[placeId] { return cached }
            let fetched = PlaceManager.shared.passes(for: placeId)
            passesByPlace[placeId] = fetched
            return fetched
        }
        segmentHistory = trip.segments.reduce(into: [:]) { result, segment in
            guard let resolved = TripSegmentMetrics.resolve(segment, in: trip.checkpoints),
                  let from = placeId(resolved.from.id), let to = placeId(resolved.to.id) else { return }
            result[segment.id] = SegmentHistory.times(
                fromPasses: passes(from), toPasses: passes(to))
        }
    }

    /// Раскладка энергии: киловатт-часы, литры и деньги этой поездки (0.8.3).
    ///
    /// Считается здесь, рядом с `reloadPlaceChips` и по тем же поводам.
    /// Гибриду нужен ДЕНЬ: запас хода тратится по порядку старта, и соседние
    /// поездки той же машины за тот же календарный день меняют ответ. Выборка
    /// маленькая (поездки одного дня, без точек трека), но это всё равно
    /// запрос в базу, и в `body` ему не место.
    ///
    /// У машины на топливе и у электромобиля дня не существует — там ответ
    /// зависит только от самой поездки, и лишнего запроса нет.
    private func reloadEnergy() {
        guard let trip, let vid = trip.vehicleId,
              let vehicle = settings.vehicles.first(where: { $0.id == vid }),
              // Сто метров — та же граница «ехали или маневрировали», что
              // стояла у прежнего топливного блока.
              trip.distance > 100 else { energyEstimate = nil; return }

        guard vehicle.powertrain == .pluginHybrid else {
            energyEstimate = EnergyEstimate.resolve(
                vehicle: vehicle, metres: trip.distance,
                avgSpeedMS: trip.averageSpeed, mode: energyMode)
            return
        }

        // День — КАЛЕНДАРНЫЙ и по СТАРТУ; правило и запрос живут во
        // вью-модели (спека §3.2).
        var sameDay = viewModel.tripsOfSameDay(as: trip, vehicleId: vid)
        // У СВОЕЙ поездки режим берётся с экрана, а не из выборки: в базе он
        // уже лежит правильный, но порядок «записали — перечитали» не должен
        // решать, что человек увидит после нажатия.
        if let index = sameDay.firstIndex(where: { $0.id == trip.id }) {
            sameDay[index].energyMode = energyMode
        }
        energyEstimate = EnergyEstimate.day(vehicle: vehicle, trips: sameDay)[trip.id]
    }

    /// Перестроение булавок и маркеров — всегда одно, последнее. Две задачи
    /// подряд заканчиваются в случайном порядке, и первая, дольше грузившая
    /// миниатюры, переписала бы свежий результат второй удалённой отметкой.
    private func restartPinsRebuild() {
        pinsTask?.cancel()
        pinsTask = Task { await rebuildPhotoPins() }
    }

    // MARK: - Map hero
    // Release-style hero restored by explicit user decision (2026-08-06):
    // real interactive street map with the speed-colored route, inline
    // playback + fullscreen expand — NOT the Figma navy poster with the
    // pixel car («что за машинка по маршруту? Надо как в релизной версии»).
    // The Figma poster/cinema treatment now lives in the fullscreen map.

    @ViewBuilder
    private func heroSection(trip: Trip) -> some View {
        let c = AppTheme.colors(for: scheme)
        ZStack(alignment: .bottomTrailing) {
            Group {
                if cachedCoordinates.count > 1, mapExpansion.heroShowsSnapshot {
                    // Карта сейчас в полноэкранном слое. Слот показывает её
                    // последний кадр: пустой прямоугольник на её месте —
                    // это моргание, которое видно глазом.
                    heroSnapshot(c)
                } else if cachedCoordinates.count > 1 {
                    ZStack {
                    if openingTransitionFinished {
                    RouteMapView(
                        coordinates: cachedCoordinates,
                        speeds: cachedSpeeds,
                        routeBreaks: isOwn ? cachedRouteBreaks : (liveSocial?.previewBreaks ?? []),
                        hiddenRuns: isOwn ? cachedHiddenRuns : [],
                        hiddenLockPoints: isOwn ? cachedHiddenLocks : [],
                        hiddenLockAccessibilityLabel: AppStrings.hiddenRouteLockAccessibility(lang.language),
                        onHiddenLockTap: isOwn ? { openHiddenEditor(at: $0) } : nil,
                        // Deliberately NOT interactive, and the expand button
                        // below is why: panning happens fullscreen. While this
                        // map took drags it also ate the only one that could
                        // ever start a pull to refresh — the scroll sits at the
                        // top exactly where this map is, so the gesture had
                        // nowhere to begin and the refresh looked broken.
                        isInteractive: false,
                        checkpointMarkers: checkpointMarkers,
                        checkpointMarkerStyle: .compact,
                        photoPins: photoPins,
                        onPhotoTap: { openPhoto(id: $0) },
                        // Кружок на герое выглядит нажимаемым — и нажимается:
                        // ведёт к своей строке в «Моментах», а не открывает
                        // карточку поверх карты, которую нельзя двигать.
                        onCheckpointTap: { id in
                            Haptics.selection()
                            momentScrollTarget = id
                        },
                        // Detail isolates this trip. The historical exploration
                        // layer also draws other trips and belongs in the atlas.
                        showsFog: false,
                        elevationStyle: .flat,
                        treatAsPreview: isPreviewRoute,
                        // Слот героя — единственная карта, которая обязана
                        // ПЕРЕсчитывать кадр на каждую смену размера: она
                        // всегда показывает маршрут целиком, а свой размер
                        // получает последней, уже после того как экран
                        // заказал подгонку.
                        animatesFit: false,
                        refitsOnResize: true,
                        host: mapHost,
                        fitTick: mapFitTick
                    )
                    }
                    if !mapHost.hasRenderedRoute {
                        TripDetailRoutePlaceholder(coordinates: localReplayInput.coords)
                            .transition(.opacity)
                    }
                    }
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: mapHost.hasRenderedRoute)
                } else {
                    c.cardAlt
                        .overlay {
                            if !isOwn, (liveSocial?.distance ?? 0) > 0 {
                                Text(AppStrings.routeHiddenByAuthor(lang.language))
                                    .font(.inter(13, weight: .semibold))
                                    .foregroundStyle(c.textSecondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 24)
                            } else {
                                Image(systemName: "map")
                                    .font(.largeTitle)
                                    .foregroundStyle(c.textTertiary)
                            }
                        }
                }
            }

            // The map's only control. «Прожить заново» moved into the panel
            // below (it was a wide white pill colliding with this button in
            // the same corner) and the speed legend became a strip under the
            // map, so from the bar down to the Apple attribution the route
            // is now uninterrupted.
            if cachedCoordinates.count > 1 {
                MapChromeButton(
                    systemImage: "arrow.up.left.and.arrow.down.right",
                    accessibilityLabelText: AppStrings.openRouteMapA11y(lang.language)
                ) {
                    Haptics.tap()
                    expandMap()
                }
                .accessibilityIdentifier("detail_map_expand")
                .padding(.trailing, 8)
                .padding(.bottom, 8)
            }
        }
    }

    // MARK: - Полноэкранная карта — ТА ЖЕ карта

    /// Последний кадр карты в слоте героя, пока сама карта наверху.
    @ViewBuilder
    private func heroSnapshot(_ c: AppTheme.Colors) -> some View {
        if let snapshot = mapHost.snapshot {
            Image(uiImage: snapshot)
                .resizable()
                .scaledToFill()
                .clipped()
                .allowsHitTesting(false)
        } else {
            c.cardAlt
        }
    }

    /// Transfer the existing map at its destination size, then crossfade.
    /// Animating MapKit's bounds reruns tile/layout work on every frame.
    private func expandMap() {
        guard mapExpansion == .collapsed else { return }
        mapWindowSafeArea = mapHost.mapView?.window?.safeAreaInsets ?? mapWindowSafeArea
        mapHost.captureSnapshot()
        mapHost.activePresentation = .fullscreen
        mapExpansion = .expanding
    }

    private func mapLayerDidMount() {
        guard mapExpansion == .expanding else { return }
        // A pending fit waits for the new slot's first usable bounds. It is
        // instantaneous so there is no second camera flight after the fade.
        mapFitTick += 1
        withAnimation(MapExpansionState.animation(reduceMotion: reduceMotion)) {
            mapExpansion = .expanded
        }
    }

    private func collapseMap() {
        guard mapExpansion == .expanded else { return }
        withAnimation(MapExpansionState.animation(reduceMotion: reduceMotion),
                      completionCriteria: .logicallyComplete) {
            mapExpansion = .collapsing
        } completion: {
            guard mapExpansion == .collapsing else { return }
            mapHost.activePresentation = .hero
            mapExpansion = .collapsed
            mapFitTick += 1
            mapHost.clearSnapshot()
        }
    }

    /// The live map has stable fullscreen bounds throughout the fade. The
    /// hero snapshot remains underneath until the map returns to its slot.
    @ViewBuilder
    private func fullscreenMapLayer() -> some View {
        if mapExpansion.isPresented {
            fullscreenMapSheet()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .opacity(mapExpansion.isVisible ? 1 : 0)
                .onAppear { mapLayerDidMount() }
                .ignoresSafeArea()
                // Свайп от левого края не уводит с экрана, пока карта раскрыта:
                // слой живёт ровно столько, сколько раскрытие, и его уход
                // возвращает жест обратно.
                .background(MapPopGestureGate())
                // Глифы статус-бара над ночной картой у человека со СВЕТЛОЙ темой
                // оставались тёмными: перекрасить их можно только
                // `.preferredColorScheme`, а тот уходит до контроллера ВСЕГО
                // экрана и красит страницу под картой (с видимой вспышкой на
                // сворачивании). Прячем вместо того, чтобы красить, — тем же
                // способом, каким это давно делает просмотрщик снимков.
                .statusBarHidden(true)
                // Keep the hero and fullscreen in the same theme. A presentation-
                // wide preferredColorScheme would recolor the page beneath the
                // map and flash when collapsing it.
                .environment(\.colorScheme, scheme)
        }
    }

    /// Та же раскладка, что открывалась шторкой, — только теперь она слой
    /// внутри экрана поездки, а карта в ней общая с героем (`mapHost`).
    ///
    /// Replay lives HERE, not on a screen of its own: you open the map, press
    /// play, and watch the drive on the map you were already looking at.
    /// Timestamps decide whether it can — a preview route without per-point
    /// times gets the plain map. The route is drawn at full resolution; the
    /// REPLAY walks the downsampled series (`replayInput`, ≤300 points).
    private func fullscreenMapSheet() -> some View {
        FullscreenMapSheet(
            coordinates: cachedCoordinates,
            speeds: cachedSpeeds,
            routeBreaks: isOwn ? cachedRouteBreaks : (liveSocial?.previewBreaks ?? []),
            hiddenRuns: isOwn ? cachedHiddenRuns : [],
            hiddenLockPoints: isOwn ? cachedHiddenLocks : [],
            playbackBreaks: isOwn ? (trip?.recordingBreaks ?? []) : remotePlaybackBreaks,
            timestamps: replayInput.timestamps,
            replayCoordinates: replayInput.coords,
            replaySpeeds: replayInput.speeds,
            distanceMeters: trip?.distance ?? 0,
            isOwnTrip: isOwn,
            checkpointMarkers: checkpointMarkers,
            photoPins: photoPins,
            onPhotoTap: { openPhoto(id: $0) },
            onHiddenLockTap: isOwn ? { openHiddenEditor(at: $0) } : nil,
            // Отмечать можно только СВОЮ поездку и только когда есть трек:
            // «сколько до сюда» считается по нему, а у чужой поездки его нет.
            trackPoints: isOwn ? (trip?.trackPoints ?? []) : [],
            tripStartDate: trip?.startDate,
            onAddCheckpoint: checkpointAdder,
            showsFog: false,
            elevationStyle: .flat,
            treatAsPreview: isPreviewRoute,
            language: lang.language,
            carColorName: tripCarColorName,
            host: mapHost,
            fitTick: mapFitTick,
            animatesFit: false,
            mapIsInteractive: mapExpansion.isInteractive,
            chromeVisible: mapExpansion.showsChrome,
            onClose: { collapseMap() },
            onOpenPhoto: { openPhoto(id: $0) },
            windowSafeArea: mapWindowSafeArea,
            chromeDelay: MapExpansionState.chromeDelay(reduceMotion: reduceMotion),
            scopesColorScheme: false
        )
    }

    /// Date-region line + title, on the theme background below the map.
    ///
    /// Read-only. Editing used to be scattered across this screen — a pencil on
    /// the title, a chevron on the car chip, a tap on the privacy pill — each
    /// its own flow, none of them where you would look for "change this trip".
    /// «…» → «Редактировать» now holds all of it, and one door is better than
    /// four half-hidden ones.
    private func titleBlock(trip: Trip, c: AppTheme.Colors) -> some View {
        // A named trip and an unnamed one need different headers, or the same
        // date is printed three times in fifty points of screen — once in the
        // pixel line, once as the heading, once in the chip below it.
        //
        //   named    → «14 ИЮНЯ · КРАСНОДАР. КРАЙ» over «Дорога к морю»
        //   unnamed  → «14 ИЮНЯ» over «Краснодарский край»
        //
        // Either way every line carries something the others do not.
        // An auto-stamped date is not a name — see `Trip.hasDisplayableName`.
        // Treating it as one is what printed the same date three times; NOT
        // treating a deliberately typed one as a name is what swallowed it.
        let named = trip.hasDisplayableName
        let region = RegionDisplay.localized(trip.region, language: lang.language)
        let eyebrow = TripDetailFormat.posterDateLine(
            date: trip.startDate,
            region: named ? trip.region : nil,
            lang: lang.language
        )
        let heading: String = {
            if named { return trip.title ?? "" }
            if let region, !region.isEmpty { return region }
            return formattedDateFallback(trip.startDate)
        }()

        // 4, not 6: the pixel line is the title's eyebrow, not a line of its
        // own. The block reads as one heading only when the gap inside it is
        // smaller than the gap to the chips under it.
        return VStack(alignment: .leading, spacing: 4) {
            // The pixel face, as the canon sets it (117:1078). It is the app's
            // signature marker for "this is a trip", and it appears here and on
            // the feed card and nowhere else — rendered in the system font it
            // was just another grey caption.
            Text(eyebrow)
                .font(.custom("PressStart2P-Regular", size: 9))
                .foregroundStyle(c.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(heading)
                .accessibilityIdentifier("detail_title")
                .font(.interScaled(26, weight: .bold, relativeTo: .title))
                .tracking(-0.52)
                .foregroundStyle(c.text)
                // Grows with Dynamic Type and wraps, instead of shrinking back
                // to the size the person asked the system to enlarge.
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.7)
                .multilineTextAlignment(.leading)
        }
    }

    // MARK: - Info Panel

    @ViewBuilder
    private func infoPanel(trip: Trip, c: AppTheme.Colors) -> some View {
        // Single source of vertical rhythm (22pt per Figma detail-body gap)
        // so conditional sections (charts, badges, reactions) don't produce
        // uneven spacing when they appear/disappear.
        VStack(alignment: .leading, spacing: 22) {
            // Heading and chips are one block — they describe the same thing.
            // At the body's 22pt rhythm they read as two separate sections with
            // a hole between them.
            VStack(alignment: .leading, spacing: 10) {
                titleBlock(trip: trip, c: c)
                chipsRow(trip: trip, c: c)
                journeyLinkRow(trip: trip)
            }

            // Черновик спрашивает там, где на него смотрят (спека §3.3).
            // Удаление — тем же диалогом, что «Удалить поездку» в «…»: у
            // черновика нет копии на сервере, и `deleteTrip` стирает строку
            // сразу, без надгробия.
            if isOwn, trip.isDraft {
                DraftTripBanner(tripId: trip.id,
                                onDelete: { showDeleteConfirm = true },
                                onConfirmed: { dismiss() })
            }

            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader(text: AppStrings.detailsSection(lang.language))
                statsGrid(trip: trip, c: c)
                    .accessibilityIdentifier("detail_stats")
                // Строка «Как ехал» — только у СВОЕЙ поездки плагин-гибрида:
                // у машины на топливе и у электромобиля режим не читается
                // вовсе, а чужую поездку править нельзя (спека §3.4).
                energyModeRow(trip: trip, c: c)
            }

            // «Моменты» есть у каждой своей поездки, даже без отметок: старт и
            // финиш со временем и итогом уже рассказывают дорогу, а пустая
            // линия между ними сама зовёт поставить точку. Решение владельца
            // 8 сентября: «пусть просто старт-финиш будет, красиво и удобно».
            if isOwn {
                momentsSection(trip: trip)
            }

            if elevationSeries.count > 1 {
                VStack(alignment: .leading, spacing: 10) {
                    DetailSectionHeader(text: AppStrings.elevationProfile(lang.language))
                    ElevationChartCard(
                        series: elevationSeries,
                        language: lang.language,
                        summary: AppStrings.chartMaxElev(
                            lang.language,
                            max: Measure.elevation(
                                metres: cachedMaxAltitude, unit: distanceUnit,
                                lang: lang.language),
                            gain: Measure.elevation(
                                metres: cachedElevationGain, unit: distanceUnit,
                                lang: lang.language)
                        ),
                        leftLabel: trip.region ?? "",
                        rightLabel: Measure.distance(
                            metres: trip.distance, unit: distanceUnit,
                            lang: lang.language, style: .grouped)
                    )
                }
            }

            // График скорости — только у записанной поездки (0.8.0): у
            // вписанной рукой скорость постоянна по построению, и прямая
            // линия через весь экран утверждала бы про дорогу то, чего мы не
            // измеряли.
            if speedSeries.count > 1, trip.source == .recorded {
                VStack(alignment: .leading, spacing: 10) {
                    DetailSectionHeader(text: AppStrings.speedSection(lang.language))
                    SpeedChartCard(
                        series: speedSeries,
                        language: lang.language,
                        summary: AppStrings.chartMaxAvg(
                            lang.language,
                            max: Measure.speedValue(
                                ms: trip.maxSpeed, unit: distanceUnit, lang: lang.language),
                            avg: Measure.speedValue(
                                ms: trip.displayAverageSpeedMS(settings.avgSpeedMode),
                                unit: distanceUnit, lang: lang.language)
                        )
                    )
                }
            }

            // Только у записанной поездки: вписанная едет с постоянной
            // скоростью по построению, и «без движения 0 сек» у неё — не
            // измерение, а арифметика (`ManualTripBuilder`).
            if trip.source == .recorded, (cachedDrivingTime + cachedStoppedTime) > 0 {
                VStack(alignment: .leading, spacing: 10) {
                    DetailSectionHeader(text: AppStrings.movingAndStops(lang.language))
                    MovingStopsCard(
                        movingSeconds: cachedDrivingTime,
                        stoppedSeconds: cachedStoppedTime,
                        language: lang.language
                    )
                }
            }

            companionsSection(trip: trip)

            notesSection(trip: trip, c: c)

            if isOwn, !cachedHiddenRuns.isEmpty {
                Button { Haptics.tap(); showHiddenPartsEditor = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "eye.slash").foregroundStyle(AppTheme.accent)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(AppStrings.hiddenEditorTitle(lang.language)).font(.inter(15, weight: .bold)).foregroundStyle(c.text)
                            Text(hiddenPartsSummary(trip))
                                .font(.inter(12)).foregroundStyle(c.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(c.textTertiary)
                    }.padding(14).background(c.card, in: RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(PressableCardStyle())
                .accessibilityIdentifier("trip_hidden_parts_card")
            }

            photosSection(c)

            badgesSection(trip: trip, c: c)

            // Reactions:
            //   * Public → the «Реакции · N» card, for everyone. Reading them
            //     needs no account; the canon draws no signed-in precondition,
            //     and a signed-out visitor opening a public trip saw a screen
            //     with the discussion cut out of it.
            //   * Private + ours → the locked card that explains why.
            //   * Private + not ours → nothing; it is not our business.
            if !trip.isPrivate || isOwn {
                reactionsArea(trip: trip, c: c)
            }

            // «Комментарии» — the section is always here; what changes is
            // whether there is anything to comment on. A private trip used to
            // drop it silently, so the one place that could explain why there
            // is no discussion said nothing at all (canon 545:499
            // «КОММЕНТАРИИ · ПРИВАТНАЯ ПОЕЗДКА»).
            // «Опубликуйте, чтобы открыть обсуждение» belongs to a trip that
            // has never been published — there, it is simply true. On a trip
            // that WAS public it is a lie about its own history: the thread
            // exists, the owner can still read it, and hiding it behind that
            // card meant making a trip private silently took the conversation
            // away from the one person who was in it.
            // No locked card on an own trip, in any state. It was gated on
            // «is the trip on the server», which flips to false the moment a
            // private trip is taken off it — so the moment the discussion most
            // needed showing was exactly the moment this replaced it. On your
            // own trip the section itself is always the right answer: it shows
            // the thread, or the archived copy of it, or an honest empty line.
            TripCommentsSection(
                    tripId: trip.id,
                    isTripOwner: isOwn,
                    // The header states the server-known total; without it the
                    // section opened as «Комментарии · 0» over a list of
                    // comments.
                    initialCount: liveSocial?.commentCount ?? 0,
                    // Own public trips ARE reachable signed-out («keep
                    // public and sign out» / dead session) — without this
                    // the composer looks active but every send dies with
                    // USER_NOT_AUTH. Mirrors the social screen's gate.
                    onGuestInputTap: { signInPrompt = .comment },
                    // The line is «is this trip on the server», not «is it
                    // private». Comments, reactions and companions all live
                    // server-side, so the server holding the trip is exactly
                    // what makes writing possible — a private trip that is up
                    // there (Cloud Sync on) takes comments perfectly well, and
                    // a public one that has been taken down cannot.
                    isReadOnly: !trip.isOnServer,
                    onOpenProfile: { author in
                        Haptics.tap()
                        if let pushPath {
                            pushPath.wrappedValue.cappedAppend(.profile(author.id, author))
                        } else {
                            selectedReactorAuthor = author
                        }
                    },
                    onError: { msg in
                        toastItem = ToastItem(type: .error, message: msg)
                    },
                    highlightCommentId: highlightedCommentId,
                    refreshToken: refreshToken
                )
                .id(Self.commentsAnchor)

        }
        .padding(.horizontal, 16)
        .padding(.top, 22)
        // Enough to clear the home indicator and let the last card breathe.
        // It used to reserve 90pt for a tab bar this screen does not show.
        .padding(.bottom, safeAreaBottom + 20)
        .background(c.bg)
    }

    // MARK: - Journey link

    /// Строка «Часть путешествия», если поездка — плечо путешествия.
    ///
    /// Своя поездка спрашивает свои путешествия (`tripJourney`) и открывает
    /// то же, что «…» → «Открыть путешествие». Чужая берёт `journey` из ответа
    /// сервера — оно приходит, только когда путешествие автора публично, — и
    /// открывается в том же стеке, что и профиль автора. Без общего стека
    /// (ни один живой путь сейчас) строки у чужой поездки нет: нажатие,
    /// которое ничего не делает, хуже отсутствующего.
    @ViewBuilder
    private func journeyLinkRow(trip: Trip) -> some View {
        if isOwn, let journey = tripJourney {
            JourneyLinkRow(title: journey.title, startDate: journey.startDate, endDate: journey.endDate) {
                openedJourneyId = journey.id
            }
            .accessibilityIdentifier("detail_journey_row")
        } else if !isOwn, let journey = liveSocial?.journey, let pushPath {
            JourneyLinkRow(title: journey.title, startDate: journey.startDate, endDate: journey.endDate) {
                pushPath.wrappedValue.cappedAppend(.publicJourney(journey.id))
            }
            .accessibilityIdentifier("detail_journey_row")
        }
    }

    // MARK: - Chips row

    private func chipsRow(trip: Trip, c: AppTheme.Colors) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // Hours only. The day used to ride along here because the
                // poster line above scrolls away — but that line now sits
                // forty points up, in the same block, and printing «14 июня»
                // under «14 ИЮНЯ» was two thirds of why this block read as
                // noise.
                DetailChipSurface {
                    Text(timeRange(trip))
                        .monospacedDigit()
                }

                vehicleChip(trip: trip, c: c)

                // «Вписана рукой» (0.8.0). Стоит здесь, а не отдельной
                // строкой: это такой же факт о поездке, как час выезда и
                // машина, — и читается он вместе с ними.
                manualChip(trip: trip)

                // Privacy chip is per-trip and works independently of global
                // Cloud Sync (privacy-first model: publishing one trip should
                // NOT require turning on full-account mirror).
                if auth.isSignedIn, isOwn {
                    privacyChip(trip: trip, c: c)
                }
            }
        }
        .scrollClipDisabled()
    }


    /// Пометка «вписана рукой» у ручной поездки (0.8.0). У записанной её нет
    /// вовсе — «записана треком» это не факт, а умолчание.
    @ViewBuilder
    private func manualChip(trip: Trip) -> some View {
        if trip.source == .manual {
            DetailChipSurface {
                Label(AppStrings.manualTripBadge(lang.language), systemImage: "pencil.line")
            }
            .accessibilityIdentifier("trip_manual_chip")
        }
    }

    /// Цвет машины поездки для машинки на карте. `nil` — транспорта нет или
    /// у него эмодзи вне `VehicleAvatar.legacyColors`: цвета тогда нет.
    private var tripCarColorName: String? {
        guard let vehicle = tripVehicle else { return nil }
        return VehicleAvatar.drawnColor(of: vehicle.avatarEmoji)
    }

    private var tripVehicle: Vehicle? {
        if let vid = trip?.vehicleId {
            return settings.vehicles.first { $0.id == vid }
        }
        return nil
    }

    /// Tappable vehicle chip. Presents a picker of the garage vehicles plus
    /// a "no vehicle" clear option. Reassignment is metadata-only (see
    /// TripRepository.updateVehicle) — odometer/stats are not rebalanced,
    /// matching how title/notes edits behave.
    @ViewBuilder
    private func vehicleChip(trip: Trip, c: AppTheme.Colors) -> some View {
        if !isOwn {
            // Someone else's car is a name and an avatar the server rendered,
            // not a row in our garage — and it is not ours to reassign. Since
            // 0.9.0 it opens the car's own page, like ours does (owner,
            // 12 Oct 2026: «нажимать на чужую машину и переходить к ней»). It
            // needs the car's id, which older servers don't send, and a stack
            // to push onto; without either it stays a plain label — a chevron
            // on a chip that opens nothing would be a lie.
            if let v = liveSocial?.vehicle {
                if let vehicleId = v.id, let owner = liveSocial?.author, let pushPath {
                    Button {
                        Haptics.tap()
                        pushPath.wrappedValue.cappedAppend(
                            .publicVehicle(owner.id, vehicleId, owner.displayName))
                    } label: {
                        DetailChipSurface {
                            foreignVehicleLabel(v)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 9, weight: .semibold))
                                .opacity(0.5)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(AppStrings.garage(lang.language))
                    .accessibilityIdentifier("detail_foreign_vehicle")
                } else {
                    DetailChipSurface { foreignVehicleLabel(v) }
                }
            }
        } else {
            ownVehicleChip(trip: trip, c: c)
        }
    }

    /// The car's avatar and name, as the server sent them. A pixel avatar is
    /// an asset name, not a glyph — drawn as text it reads «pixel_car_white».
    @ViewBuilder
    private func foreignVehicleLabel(_ v: SocialFeedVehicle) -> some View {
        if let asset = v.avatarAssetName {
            Image(asset)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(width: 14, height: 14)
        } else {
            Text(v.avatarEmoji).font(.inter(12))
        }
        Text(v.name).lineLimit(1)
    }

    /// Какая это была машина — и вход в её паспорт (0.6.4).
    ///
    /// Переназначение по-прежнему живёт в форме редактирования, рядом с именем
    /// и заметкой: чип не должен молча менять машину. А вот ОТКРЫТЬ машину
    /// отсюда — ровно то, чего ждёшь: «а что ещё она видела».
    @ViewBuilder
    private func ownVehicleChip(trip: Trip, c: AppTheme.Colors) -> some View {
        if let v = tripVehicle {
            Button {
                Haptics.tap()
                openVehicleId = v.id
            } label: {
                DetailChipSurface {
                    Text(v.displayEmoji)
                        .font(.inter(12))
                    Text(v.name)
                        .lineLimit(1)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .opacity(0.5)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(AppStrings.garage(lang.language))
        } else {
            deadVehicleChip(trip: trip, c: c)
        }
    }

    /// Машина, которой больше нет, — открывать нечего.
    private func deadVehicleChip(trip: Trip, c: AppTheme.Colors) -> some View {
        DetailChipSurface {
            if trip.vehicleId != nil {
                // The trip names a vehicle the garage no longer holds. That is
                // not the same fact as «recorded without one», and saying so
                // keeps deleting transport honest: the trip survived, its car
                // did not.
                Image(systemName: "car.badge.xmark")
                    .font(.system(size: 11, weight: .medium))
                Text(AppStrings.vehicleDeletedNote(lang.language))
            } else {
                Image(systemName: "car")
                    .font(.system(size: 11, weight: .medium))
                Text(AppStrings.noVehicle(lang.language))
            }
        }
    }

    /// Who can see this trip. A state, not a switch: publishing and hiding both
    /// have consequences worth a confirmation, and they are one tap away in
    /// «…» and in the edit sheet. A chip that silently flipped either way was
    /// the most dangerous control on the screen and looked like a label.
    private func privacyChip(trip: Trip, c: AppTheme.Colors) -> some View {
        let visibility = trip.visibility
        return DetailChipSurface {
            Image(systemName: visibility.systemImage)
                .font(.system(size: 10, weight: .semibold))
            Text(AppStrings.visibilityTitle(visibility, lang.language))
        }
    }

    /// Writes back only what actually changed — each setter enqueues a sync
    /// operation, and saving three fields that nobody touched would push three
    /// updates for a sheet the user opened and closed.
    /// Returns false when the content filter rejected the name or the note, so
    /// the caller knows not to carry on to the access change.
    @discardableResult
    private func applyEdits(
        title: String, notes: String, vehicleId: UUID?, isTransfer: Bool, to t: Trip
    ) -> Bool {
        // The inline editors this sheet replaced ran everything through
        // `ContentFilter` first — a published trip's name and description are
        // shown to strangers. Saving straight from the sheet would have been a
        // way around a check the old path always made.
        if title != (t.title ?? ""), !title.isEmpty {
            if let err = ContentFilter.validate(title, field: .tripTitle, language: lang.language) {
                toastItem = ToastItem(type: .error, message: err)
                return false
            }
        }
        if notes != (t.tripDescription ?? "") {
            if let err = ContentFilter.validate(notes, field: .tripNote, language: lang.language) {
                toastItem = ToastItem(type: .error, message: err)
                return false
            }
        }
        if title != (t.title ?? ""), !title.isEmpty {
            mapVM.tripManager.updateTitle(for: tripId, title: title)
        }
        if notes != (t.tripDescription ?? "") {
            mapVM.tripManager.updateNotes(for: tripId, notes: notes)
        }
        if vehicleId != t.vehicleId {
            mapVM.tripManager.updateVehicle(for: tripId, vehicleId: vehicleId)
        }
        // Трансфер применяется ПОСЛЕ машины: он снимает её с поездки, и
        // обратный порядок вернул бы машину на место.
        if isTransfer != t.isTransfer {
            mapVM.tripManager.setTransfer(for: tripId, isTransfer: isTransfer)
        }
        // Same reason as in `applyPrivacyChange`: only a local trip has a row
        // to re-read. Editing is owner-only, so in practice this always finds
        // one — the fallback is there so it can never blank the screen.
        if let local = viewModel.tripDetail(id: tripId) {
            replaceTrip(with: local)
        } else {
            trip?.title = title.isEmpty ? trip?.title : title
            trip?.tripDescription = notes
            trip?.vehicleId = vehicleId
        }
        Haptics.success()
        return true
    }


    // MARK: - Companions («Попутчики»)

    /// Server-backed roster (Task 1's `CompanionsStore`). The section owns
    /// its own header, loading/error states and three-way own/read-only/
    /// hidden rendering — see `TripCompanionsSection`'s doc comment.
    /// Fix 2: whether it's worth even ASKING the server for this trip's
    /// companion roster — and when it isn't, which blocker to name. A
    /// `trip_companion` row can only ever exist for a trip that's actually
    /// on the server, so a trip that was never published (cloud sync starts
    /// OFF; new trips are created private, which is the app's DEFAULT
    /// state, not an edge case) categorically cannot have one, and every
    /// `/companions/*` call on it 404s with the same `TRIP_NOT_FOUND` a
    /// genuinely missing trip would. A non-owner never reaches this screen
    /// for a trip that isn't already server-side (it arrived via the feed,
    /// a share link, or a companion invite — all of which imply a server
    /// row), so only the own-trip path is gated.
    ///
    /// Signed-out wins over not-published when both are true: signing in is
    /// the first step either way, and it's the only one of the two the card
    /// can offer to do something about. Conflating them is what made a
    /// signed-out owner of an already-PUBLIC trip read "publish it first".
    private var companionsGate: CompanionsCardModel.Gate {
        guard isOwn else { return .allowed }
        guard auth.isSignedIn else { return .signedOut }
        if trip?.isOnServer ?? false { return .allowed }
        // Off the server does NOT mean nobody was in the car. Taking a trip
        // private removes it there, which clears this flag — and gating the
        // whole roster on it meant the people who rode with you vanished
        // behind «сначала опубликуйте» at exactly that moment. If the device
        // remembers a roster, it is shown; «publish first» is left for a trip
        // that genuinely never had one.
        return (trip?.companions.isEmpty ?? true) ? .notPublished : .allowed
    }

    private func companionsSection(trip: Trip) -> some View {
        TripCompanionsSection(
            tripId: trip.id,
            isOwn: isOwn,
            gate: companionsGate,
            // Task 7: whatever this trip's last successful `/companions/list`
            // cached locally (empty for a trip that never had one, or one
            // that isn't ours — see `TripCompanion`'s doc comment). Only
            // consulted when today's fetch fails and nothing survived in
            // memory either.
            cachedCompanions: trip.companions,
            isOnServer: trip.isOnServer,
            // An invite points at a trip on the server. Off the server there
            // is nothing to point at, which is exactly the screen this used to
            // produce: an empty picker over «не удалось загрузить». Privacy is
            // not the question — a private trip that is still up there can be
            // invited to.
            onInvite: trip.isOnServer ? openCompanionsPicker : nil,
            onOpenRoster: { showCompanionsRoster = true },
            // Signing in flips `companionsGate` to `.allowed`, which is the
            // section's `.task` identity — so the roster loads by itself as
            // soon as the sheet closes on a real session.
            onSignIn: { signInPrompt = .companions }
        )
    }

    /// Same navigation the reactor rows and the author pill on this screen
    /// already use: a shared `pushPath` when we're inside a
    /// `PreviewNavigator` stack, or the local `selectedReactorAuthor` +
    /// `TripDetailLocalReactorDestination` fallback otherwise.
    private func openProfile(_ author: SocialAuthor) {
        if let pushPath {
            pushPath.wrappedValue.cappedAppend(.profile(author.id, author))
        } else {
            selectedReactorAuthor = author
        }
    }

    /// Task 3: presents the companion candidate picker.
    private func openCompanionsPicker() {
        showCompanionsPicker = true
    }

    // MARK: - Description («Описание»)

    /// «Описание» — the text, and on our own trip an invitation to write one
    /// when there is none. Both open the same edit sheet as «…» →
    /// «Редактировать», so the description is never edited two different ways.
    @ViewBuilder
    private func notesSection(trip: Trip, c: AppTheme.Colors) -> some View {
        let notes = trip.tripDescription?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !notes.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader(text: AppStrings.descriptionSection(lang.language))
                DetailDescriptionCard(text: notes, showsEditHint: false)
            }
        } else if isOwn {
            // An empty section would just be a header over nothing; the prompt
            // is the only thing worth the space, and it is how an owner finds
            // out the field exists at all.
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader(text: AppStrings.descriptionSection(lang.language))
                Button {
                    Haptics.tap()
                    showEditSheet = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 15, weight: .semibold))
                        Text(AppStrings.addNotesCTA(lang.language))
                            .font(.inter(14, weight: .medium))
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(AppTheme.accent)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(
                                AppTheme.accent.opacity(0.35),
                                style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                            )
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("detail_add_description")
            }
        }
    }

    // MARK: - Reactions

    /// Composite reactions block that picks the right surface for the current
    /// trip state — breakdown when there are reactions, a publish nudge for
    /// private trips, or a quiet "no reactions yet" line for public trips.
    @ViewBuilder
    private func reactionsArea(trip: Trip, c: AppTheme.Colors) -> some View {
        if !reactionTallies.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader(text: AppStrings.reactionsTitleN(lang.language, totalReactions))
                reactionsCard(c)
            }
        } else if trip.isPrivate, !isOwn {
            // Someone else's private trip is none of our business. Our OWN
            // never gets the «опубликуйте, чтобы получить реакции» card any
            // more: it stood exactly where the reactions the trip already has
            // should have been, and on a trip taken back from the feed it read
            // as though the app had forgotten them.
            EmptyView()
        } else {
            // Public, zero reactions (canon: «РЕАКЦИИ · ПУСТО»): the section
            // keeps its header and its card, and the card says the quiet part.
            // A bare grey line under a heading read as a rendering failure —
            // the section looked like it had lost its content rather than like
            // it was waiting for someone to react.
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader(text: AppStrings.chipReactions(lang.language))
                // Left-aligned icon + line, the same rhythm as every other
                // empty card on this screen. It used to be a lone sentence
                // centred in an otherwise empty card, which reads as
                // something that failed to arrive rather than as a state.
                //
                // The button keeps its whole label: it is the card's one
                // action. When the line and the button do not fit side by
                // side (German, large text), the button moves under the line
                // instead of being cut to «Поставить…».
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        emptyReactionsLine(c)
                        Spacer(minLength: 8)
                        firstReactionButton
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        emptyReactionsLine(c)
                        firstReactionButton
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .surfaceCard(cornerRadius: 14)
            }
        }
    }

    private func emptyReactionsLine(_ c: AppTheme.Colors) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(c.cardAlt).frame(width: 36, height: 36)
                Image(systemName: "heart")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
            }
            Text(AppStrings.noReactionsYet(lang.language))
                .font(.inter(14.5))
                .foregroundStyle(c.textSecondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// Somebody has to be first, and on someone else's trip that is the whole
    /// point of the section. Without this the «+» only existed once a
    /// reaction was already there — you could join a crowd but never start
    /// one. Nothing on our own trip: we do not react to ourselves.
    @ViewBuilder
    private var firstReactionButton: some View {
        if !isOwn {
            Button {
                Haptics.tap()
                guard auth.isSignedIn else { signInPrompt = .react; return }
                showReactionPicker = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                    // The command, not a slogan: «Будьте первым, кто
                    // отреагирует» wrapped to three lines beside «Пока никто
                    // не отреагировал», which already says nobody has. Same
                    // words as the «+» in the reactions row.
                    Text(AppStrings.addReaction(lang.language))
                        .font(.inter(13, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize()
                }
                .foregroundStyle(AppTheme.accent)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(AppTheme.accent.opacity(0.12)))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("reaction_add_first")
        }
    }

    /// Leave, move or take back our reaction on someone else's trip.
    ///
    /// Goes through `SocialFeedStore` so the feed card behind us updates with
    /// the same optimistic bump — reacting here and finding the card unchanged
    /// when you go back would read as the tap not having worked.
    private func react(with emoji: String) {
        Haptics.tap()
        guard auth.isSignedIn else {
            signInPrompt = .react
            return
        }
        let tapped = ReactionEmoji.canonical(emoji)
        let previous = myReaction
        let wasMine = ReactionEmoji.canonical(previous ?? "") == tapped
        // Taking one back must name the emoji the server has, not the one we
        // draw for it.
        let payload = wasMine ? (previous ?? tapped) : tapped
        myReaction = wasMine ? nil : tapped
        Task {
            await socialFeed.toggleReaction(for: tripId, emoji: payload, currentReactionHint: previous)
            await loadReactions()
            // The reload is the source of truth; if it could not reach the
            // server, put the optimistic guess back rather than leaving the
            // chip lit for a reaction that never landed.
            if reactionsLoadFailed { myReaction = previous }
        }
    }

    /// Reaction tallies to draw: the server's list once it lands, and until
    /// then whatever the feed already knew. Without the fallback a stranger's
    /// trip with 23 reactions opened claiming «Пока никто не отреагировал»
    /// for as long as the request took.
    private var reactionTallies: [(emoji: String, count: Int)] {
        if !reactionEntries.isEmpty {
            return Self.tallies(
                Dictionary(grouping: reactionEntries, by: { ReactionEmoji.canonical($0.emoji) })
                    .mapValues(\.count)
            )
        }
        guard let breakdown = liveSocial?.reactionBreakdown, !breakdown.isEmpty else { return [] }
        return Self.tallies(
            Dictionary(grouping: breakdown, by: { ReactionEmoji.canonical($0.emoji) })
                .mapValues { $0.reduce(0) { $0 + $1.count } }
        )
    }

    /// Orders the reaction row: most-reacted first, and the emoji itself as
    /// the tiebreak.
    ///
    /// The tiebreak is not cosmetic. Sorting on the count alone leaves equally
    /// popular reactions in whatever order a `Dictionary` iterates in, which is
    /// no order at all — and the row is now redrawn from a re-read of the trip
    /// every time the screen is pulled down. Without a total order, refreshing
    /// a trip whose reactions are level shuffles them under the finger that
    /// pulled, which reads as the tally changing when nothing has.
    static func tallies(_ counts: [String: Int]) -> [(emoji: String, count: Int)] {
        counts
            .sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }
            .map { (emoji: $0.key, count: $0.value) }
    }

    private var totalReactions: Int {
        reactionEntries.isEmpty
            ? (liveSocial?.reactionCount ?? 0)
            : reactionEntries.count
    }

    /// Publishing needs an account. Every entry point goes through here so the
    /// gate cannot be forgotten on one of them — it already had been, twice.
    private func peekReactors(_ emoji: String) {
        didLongPressChip = true
        Haptics.action()
        reactorsPeek = ReactorsPeekTarget(emoji: emoji)
        // Self-clearing, so a long press with no tap after it cannot swallow
        // the next real tap.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 500_000_000)
            didLongPressChip = false
        }
    }

    /// Waits for the queue to actually carry the privacy change to the server,
    /// then re-reads the trip and everything hanging off it.
    ///
    /// Polled rather than pushed because the completion is not one event: the
    /// operation is enqueued, may wait for a drain, may retry, and the photo
    /// rescue can hold an unpublish for as long as the download takes. What
    /// this waits for is the OUTCOME — the local row's server bookkeeping
    /// matching the flip — which is exactly the condition every section here
    /// keys off. Bounded at ~20s: past that it is not "just about to happen"
    /// any more, and the pull-to-refresh is still there.
    private func watchPrivacyFlip(expectingOnServer expected: Bool) {
        Task { @MainActor in
            for _ in 0..<40 {
                try? await Task.sleep(for: .milliseconds(500))
                guard let fresh = viewModel.tripDetail(id: tripId) else { continue }
                guard fresh.isOnServer == expected else { continue }
                replaceTrip(with: fresh)
                await refreshDetail()
                return
            }
        }
    }

    private func requestPublish(excludeFromDiscovery: Bool = false) {
        guard auth.isSignedIn else {
            signInPrompt = .publish
            return
        }
        pendingPublishExcludeFromDiscovery = excludeFromDiscovery
        if HiddenEdgesQuestionPolicy.shouldAskBeforePublish(
            pending: UserDefaults.standard.bool(forKey: "privacy.edgeQuestionPendingOnPublish"),
            answered: UserDefaults.standard.bool(forKey: "privacy.edgeQuestionAnswered")) {
            showHiddenQuestionForPublish = true
            return
        }
        showPublishSheet = true
    }

    /// Taking a trip back out of the feed needs the same session publishing
    /// needed, for the same reason pointed the other way: the copy everyone
    /// else can see lives on the server, and a signed-out owner cannot reach
    /// it. Without this the flip was purely local — the trip vanished from
    /// this device's feed, came back on the next refresh, and stayed public to
    /// everyone else the whole time, which is the one thing «сделать
    /// приватной» must never do quietly. A trip that never reached the server
    /// has nothing to take back and is flipped on the spot.
    private func requestUnpublish() {
        guard auth.isSignedIn || !(trip?.isOnServer ?? false) else {
            signInPrompt = .publish
            return
        }
        unpublishMessageText = unpublishMessage(for: trip)
        unpublishConfirm = true
    }

    /// Базовое предупреждение плюс, если поездка — плечо ПУБЛИЧНОГО
    /// путешествия, вторым абзацем строка про него: скрыть поездку и не
    /// сказать, что путешествие после этого покажется без неё, значило бы
    /// удивить человека на другом экране. Приватное путешествие молчит —
    /// его и так никто, кроме владельца, не видит.
    private func unpublishMessage(for trip: Trip?) -> String {
        var message = AppStrings.tripDetailThisTripWill(lang.language)
        if let trip,
           let journey = JourneyManager.shared.journey(containing: trip.id),
           !journey.isPrivate {
            message += "\n\n" + JourneyFormat.journeyLegMessage(for: journey, lang: lang.language)
        }
        return message
    }

    /// The canon's locked-section card: a trip nobody else can see cannot
    /// collect reactions or comments, and the screen says so instead of
    /// dropping the section on the floor.
    private func lockedSocialCard(
        title: String,
        body: String,
        identifier: String,
        c: AppTheme.Colors
    ) -> some View {
        Button {
            Haptics.tap()
            requestPublish()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(AppTheme.accent.opacity(0.12))
                        .frame(width: 34, height: 34)
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.inter(14, weight: .bold))
                        .foregroundStyle(c.text)
                        .multilineTextAlignment(.leading)
                    Text(body)
                        .font(.inter(12.5))
                        .foregroundStyle(c.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(cornerRadius: 14)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    /// «Опубликуйте, чтобы получить реакции» (canon 545:499).
    ///
    /// The old copy spelled out the whole privacy scope here — «поездку увидят
    /// другие пользователи в общей ленте» — which is the sentence the publish
    /// confirmation exists to say, at the moment consent is actually given.
    /// Saying it twice made the card an argument rather than an offer.
    private func publishNudgeCard(trip: Trip, c: AppTheme.Colors) -> some View {
        lockedSocialCard(
            title: AppStrings.publishForReactionsTitle(lang.language),
            body: AppStrings.publishForReactionsBody(lang.language),
            identifier: "reactions_locked_card",
            c: c
        )
    }

    /// «Реакции · N» — one card: breakdown chips row, then reactor rows
    /// (avatar / name / LVL / their emoji / chevron → profile).
    private func reactionsCard(_ c: AppTheme.Colors) -> some View {
        let lng = lang.language
        // Group by CANONICAL key so legacy prod reactions (❤️ 🏎️ 🗺️) fold
        // into the drawn icon that replaced them instead of spawning a
        // twin chip next to it.
        let breakdown = reactionTallies
        return VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(breakdown, id: \.emoji) { emoji, count in
                        // On someone else's trip a chip is a control, not a
                        // tally: tapping the one you already left takes it
                        // back, tapping another moves your reaction to it.
                        // Ours stays a read-out — you cannot react to yourself.
                        if isOwn {
                            ReactionCountChip(emoji: emoji, count: count, style: .breakdown)
                                .contentShape(Capsule())
                                .onLongPressGesture { peekReactors(emoji) }
                        } else {
                            // Plain view + gestures rather than a `Button`: a
                            // Button wins the recognition race and the long
                            // press inside it never fires, which is why holding
                            // a chip here did nothing at all.
                            ReactionCountChip(
                                emoji: emoji,
                                count: count,
                                style: ReactionEmoji.canonical(myReaction ?? "") == emoji
                                    ? .mine
                                    : .unselected
                            )
                            .contentShape(Capsule())
                            .onTapGesture {
                                if didLongPressChip { didLongPressChip = false; return }
                                react(with: emoji)
                            }
                            .onLongPressGesture { peekReactors(emoji) }
                        }
                    }

                    // «+» — the way in for a reaction that is not on the card
                    // yet (canon 467:259). Without it the only reactions a
                    // viewer could leave were the ones somebody had already
                    // left, which is not a reaction picker, it is a poll.
                    if !isOwn {
                        Button {
                            Haptics.tap()
                            guard auth.isSignedIn else { signInPrompt = .react; return }
                            showReactionPicker = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(c.textSecondary)
                                .frame(width: 34, height: 28)
                                .background(Capsule().fill(c.cardAlt))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("reaction_add")
                        .accessibilityLabel(AppStrings.addReaction(lang.language))
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 13)
            }

            // Who reacted is the owner's view of their own trip; on someone
            // else's the canon card is the chips alone.
            if isOwn {
                ForEach(Array(reactionEntries.enumerated()), id: \.offset) { idx, entry in
                    Rectangle()
                        .fill(c.border)
                        .frame(height: 1)
                        .padding(.leading, idx == 0 ? 0 : 14)
                    reactionRow(entry, c: c, lng: lng)
                }
            }
        }
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(c.card)
                .shadow(color: scheme == .dark ? .clear : .black.opacity(0.03), radius: 2, y: 1)
        }
    }

    private func reactionRow(_ entry: SocialReactionEntry, c: AppTheme.Colors, lng: LanguageManager.Language) -> some View {
        Button {
            Haptics.tap()
            if let pushPath {
                pushPath.wrappedValue.cappedAppend(.profile(entry.user.id, entry.user))
            } else {
                selectedReactorAuthor = entry.user
            }
        } label: {
            HStack(spacing: 11) {
                Circle()
                    .fill(c.cardAlt)
                    .frame(width: 36, height: 36)
                    .overlay { Text(entry.user.avatarEmoji ?? "🚗").font(.inter(18)) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.user.displayName ?? (AppStrings.blockedListUser(lng)))
                        .font(.inter(14, weight: .semibold))
                        .foregroundStyle(c.text)
                        .lineLimit(1)
                    Text("LVL \(entry.user.profileLevel)")
                        .font(.inter(11, weight: .medium).monospacedDigit())
                        .foregroundStyle(c.textTertiary)
                }
                Spacer()
                ReactionIconView(emoji: entry.emoji, size: 18)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
            }
            .contentShape(Rectangle())
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
        }
        .buttonStyle(.plain)
    }

    private func loadReactions() async {
        // No auth gate: reactions on a public trip are public. And no PRIVACY
        // gate either — this used to refuse outright for a private trip, which
        // is why an own trip taken out of the feed showed no reactions at all
        // whatever the server held. Privacy governs what OTHERS may see and
        // what the owner may still DO; it was never supposed to govern what
        // the owner is allowed to look at on their own trip.
        guard let t = trip else { return }
        do {
            let res: SocialReactionsResponse = try await APIClient.shared.post(
                APIEndpoint.socialReactions, body: SocialUnreactRequest(tripId: t.id))
            await MainActor.run {
                reactionEntries = res.reactions
                reactionsLoadFailed = false
            }
            // Kept on the device on every successful read, not just once at
            // some special moment. Taking a trip private removes it from the
            // server, so afterwards there is nobody left to ask — the copy has
            // to already exist by then.
            DiscussionArchive.saveReactions(res.reactions, for: t.id)
        } catch {
            // The server cannot answer for a trip it no longer has. Fall back
            // to what was saved while it could.
            let archived = DiscussionArchive.loadReactions(for: t.id)
            await MainActor.run {
                if archived.isEmpty {
                    reactionsLoadFailed = true
                } else {
                    reactionEntries = archived
                    reactionsLoadFailed = false
                }
            }
        }
    }

    // MARK: - Publish flow

    /// Commit point of the publish sheet: optional description first (via
    /// the same validated notes path as the editor), then the visibility flip,
    /// then the SyncQueue watch that drives the «Публикуется…» toast.
    private func handlePublishConfirm(descriptionText: String, excludeFromDiscovery: Bool = false) {
        let trimmed = descriptionText.trimmingCharacters(in: .whitespacesAndNewlines)
        var descriptionRejected = false
        if trimmed != (trip?.tripDescription ?? "") {
            if trimmed.isEmpty {
                // The field is PREFILLED with the stored description, so an
                // emptied field is an explicit deletion — persist the clear
                // (same contract as commitNotesEdit), don't silently keep
                // the old text on the published trip.
                mapVM.tripManager.updateNotes(for: tripId, notes: "")
            } else if let err = ContentFilter.validate(trimmed, field: .tripNote, language: lang.language) {
                // Publish proceeds — only the invalid description is dropped.
                descriptionRejected = true
                toastItem = ToastItem(type: .error, message: err)
            } else {
                mapVM.tripManager.updateNotes(for: tripId, notes: trimmed)
            }
        }
        // The toast slot is single — a first-publish congratulation must not
        // replace the "your description was dropped" error.
        applyVisibilityChange(
            isPrivate: false,
            excludeFromDiscovery: excludeFromDiscovery,
            suppressSuccessToast: descriptionRejected
        )
        publishWatchActive = true
    }

    private func applyPrivacyChange(isPrivate newValue: Bool, suppressSuccessToast: Bool = false) {
        applyVisibilityChange(
            isPrivate: newValue,
            excludeFromDiscovery: trip?.excludeFromDiscovery ?? false,
            suppressSuccessToast: suppressSuccessToast
        )
    }

    /// Performs the actual visibility mutation + side effects. Extracted from
    /// the privacy chip, edit sheet and publish nudge so all paths share the
    /// same notification + first-publish toast behavior, and flipping
    /// `excludeFromDiscovery` on an already-public trip never triggers an
    /// unpublish or spurious first-publish toast.
    private func applyVisibilityChange(
        isPrivate newValue: Bool,
        excludeFromDiscovery: Bool,
        suppressSuccessToast: Bool = false
    ) {
        let lng = lang.language
        let wasPrivate = trip?.isPrivate ?? true
        mapVM.tripManager.updateVisibility(
            for: tripId,
            isPrivate: newValue,
            excludeFromDiscovery: excludeFromDiscovery
        )
        // Re-read from the database only if that is where this trip came from.
        // A trip opened from the feed has no local row, so the fetch returns
        // nil — and assigning that blanked the whole screen the moment its
        // privacy changed.
        if let local = viewModel.tripDetail(id: tripId) {
            replaceTrip(with: local)
        } else {
            self.trip?.isPrivate = newValue
            self.trip?.excludeFromDiscovery = excludeFromDiscovery
        }
        NotificationCenter.default.post(
            name: .tripPrivacyChanged,
            object: PrivacyChangePayload(
                tripId: tripId,
                isPrivate: newValue,
                excludeFromDiscovery: excludeFromDiscovery
            )
        )
        // The screen you are standing on catches up by itself when private↔public
        // flips (reactions/discussion/companions appear or hide). A public↔public
        // discovery toggle keeps the trip on the server.
        if wasPrivate != newValue {
            watchPrivacyFlip(expectingOnServer: newValue == false)
        }

        let wentPublic = wasPrivate && newValue == false
        let firstPublishKey = "com.triptrack.firstPublishToastShown"
        if wentPublic && !suppressSuccessToast && !UserDefaults.standard.bool(forKey: firstPublishKey) {
            UserDefaults.standard.set(true, forKey: firstPublishKey)
            toastItem = ToastItem(
                type: .success,
                message: AppStrings.tripDetailYourFirstPublic(lng))
        }
    }




    /// Body of the "Publish trip?" confirmation sheet. Extracted so the
    /// sheet closure stays type-checker friendly.
    private var publishConfirmMessage: String {
        let lng = lang.language
        let baseCopy = AppStrings.publishConfirmBody(lng)
        if settings.cloudSyncEnabled { return baseCopy }
        return baseCopy + "\n\n" + AppStrings.publishConfirmCloudOff(lng)
    }

    // MARK: - Stats grid («Детали»)

    /// Три плитки «Детали» — расстояние, средняя, максимум. Число и подпись
    /// стоят в разных `Text`, но собирает их одна функция: подпись склоняется
    /// по показанному числу, и разлучить их значит однажды сложить «5» с
    /// «мили».
    private func tripDistance(_ trip: Trip, _ l: LanguageManager.Language) -> Measure.Parts {
        Measure.distanceParts(
            metres: trip.distance, unit: distanceUnit, lang: l, style: .tenths)
    }

    private func tripAvgSpeed(_ trip: Trip, _ l: LanguageManager.Language) -> Measure.Parts {
        Measure.speedParts(
            ms: trip.displayAverageSpeedMS(settings.avgSpeedMode), unit: distanceUnit, lang: l)
    }

    private func tripMaxSpeed(_ trip: Trip, _ l: LanguageManager.Language) -> Measure.Parts {
        Measure.speedParts(ms: trip.maxSpeed, unit: distanceUnit, lang: l)
    }

    /// Набор высоты — «+640 м» / «+2 100 ft».
    ///
    /// Плюс приписан снаружи `Measure` нарочно: это не форматирование числа, а
    /// смысл соседней плитки. Набор всегда неотрицателен, и знак отличает
    /// «поднялся на столько» от «оказался на такой высоте» — второе стоит
    /// рядом и печатается тем же числом без знака.
    private func tripElevationGain(_ l: LanguageManager.Language) -> Measure.Parts {
        let p = Measure.elevationParts(
            metres: cachedElevationGain, unit: distanceUnit, lang: l)
        return Measure.Parts(value: "+" + p.value, unit: p.unit)
    }

    private func tripMaxAltitude(_ l: LanguageManager.Language) -> Measure.Parts {
        Measure.elevationParts(metres: cachedMaxAltitude, unit: distanceUnit, lang: l)
    }

    /// Строка «Как ехал» — ручная правка режима у СВОЕЙ поездки плагин-гибрида.
    ///
    /// Её не существует у машины на топливе и у электромобиля (там режим не
    /// читается вовсе) и у чужой поездки (править нечего). Вопроса после
    /// поездки нет нигде: он был бы платой вниманием за каждую поездку, а эта
    /// строка отвечает на тот же вопрос — но только когда человеку есть что
    /// поправить (решение владельца 25 сентября 2026, спека §1).
    @ViewBuilder
    private func energyModeRow(trip: Trip, c: AppTheme.Colors) -> some View {
        if isOwn, let vid = trip.vehicleId,
           let vehicle = settings.vehicles.first(where: { $0.id == vid }),
           vehicle.powertrain == .pluginHybrid {
            let l = lang.language
            VStack(alignment: .leading, spacing: 8) {
                // «50 км на батарее» — ответ на вопрос, который плитка
                // киловатт-часов не задаёт. Расстояние только через `Measure`
                // и подстановкой в строку, а не интерполяцией.
                if let e = energyEstimate, e.electricMetres > 0 {
                    Text(AppStrings.tripOnBattery(l, distance: Measure.distance(
                        metres: e.electricMetres, unit: distanceUnit, lang: l)))
                        .font(.inter(12))
                        .foregroundStyle(c.textTertiary)
                }
                HStack(spacing: 10) {
                    Text(AppStrings.tripEnergyModeTitle(l))
                        .font(.inter(13, weight: .medium))
                        .foregroundStyle(c.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 8)
                    energyModeSegments(trip: trip, c: c, l: l)
                }
            }
            .padding(.top, 2)
        }
    }

    /// Сегменты «Авто · Электро · Топливо».
    ///
    /// Свои, а не `Picker(.segmented)`: системный сегмент приносит свою
    /// типографику и свои серые — ровно то, за что в этом приложении не
    /// ставят системные модалки (CLAUDE.md, «Dialogs»).
    private func energyModeSegments(
        trip: Trip, c: AppTheme.Colors, l: LanguageManager.Language
    ) -> some View {
        HStack(spacing: 2) {
            ForEach(TripEnergyMode.allCases, id: \.self) { mode in
                let selected = energyMode == mode
                Button {
                    guard !selected else { return }
                    Haptics.tap()
                    setEnergyMode(mode, for: trip)
                } label: {
                    Text(energyModeLabel(mode, l))
                        .font(.inter(12, weight: selected ? .semibold : .medium))
                        .foregroundStyle(selected ? .white : c.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(
                            Capsule().fill(selected ? AppTheme.accent : Color.clear))
                        // Clear capsule: without a shape only the word took
                        // the tap (the feed switcher's bug, 0.8.9).
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("trip_energy_mode_\(mode.rawValue)")
                // Выбор обязан быть СКАЗАН, а не только показан цветом: без
                // этого VoiceOver читает три одинаковые кнопки подряд, и какая
                // из них сейчас стоит — неизвестно. Тем же признаком выбор
                // виден UI-тесту (`isSelected`), то есть проверяется числом, а
                // не глазами на кадре.
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
        .padding(2)
        .background(c.cardAlt, in: Capsule())
        .animation(.easeInOut(duration: 0.18), value: energyMode)
        // Имя — на МАРКЕРЕ 1×1, а не на контейнере: `accessibilityIdentifier`
        // на контейнере SwiftUI раздаёт ВСЕМ детям, и три кнопки режима
        // теряют свои имена (та же ловушка, что у листа дома в 0.8.2).
        .overlay(alignment: .topLeading) {
            Color.clear.frame(width: 1, height: 1)
                .accessibilityIdentifier("trip_energy_current_\(energyMode.rawValue)")
        }
    }

    /// Имена режимов — СВОИ, короткие.
    ///
    /// Раньше два из трёх брались у `Powertrain`, но там теперь стоит вопрос
    /// «на чём ездит машина» и ответы вроде «Бензин или дизель» — в сегмент
    /// шириной в треть строки такое не влезает. Разные вопросы — разные слова.
    private func energyModeLabel(_ mode: TripEnergyMode, _ l: LanguageManager.Language) -> String {
        switch mode {
        case .auto:     return AppStrings.energyModeAuto(l)
        case .electric: return AppStrings.energyModeElectric(l)
        case .fuel:     return AppStrings.energyModeFuel(l)
        }
    }

    /// Правка режима — правка поездки: она уезжает в очередь синка, а плитки
    /// пересчитываются сразу. Соседи того же дня тоже меняются (их остаток
    /// запаса стал другим), поэтому пересчёт идёт через `reloadEnergy()`, а не
    /// правкой одного числа.
    private func setEnergyMode(_ mode: TripEnergyMode, for trip: Trip) {
        energyMode = mode
        mapVM.tripManager.setEnergyMode(mode, forTrip: trip.id)
        reloadEnergy()
    }

    private func statsGrid(trip: Trip, c: AppTheme.Colors) -> some View {
        let l = lang.language
        return LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ], spacing: 10) {
            DetailStatCard(
                value: tripDistance(trip, l).value,
                unit: tripDistance(trip, l).unit,
                label: AppStrings.distance(l),
                color: c.distance
            )
            // Цвет — у трёх главных величин и только у них, как на финише:
            // дистанция зелёная, средняя синяя, максимум красный. Время —
            // чернилами («time is neutral dark, not accent», Figma 147:1190),
            // и вторичное тоже: синее «В движении» читалось скоростью, а
            // зелёный набор высоты — дистанцией.
            DetailStatCard(
                segments: TripDetailFormat.durationSegments(trip.duration, lang: l),
                label: AppStrings.duration(l),
                color: c.text
            )
            // Movement split surfaces "actually driving" vs "stationary
            // with engine on" — the only honest answer to the recurring
            // "why does my fuel feel off in traffic?" question. Hidden
            // when the trip has no usable track-point data.
            if trip.source == .recorded, (cachedDrivingTime + cachedStoppedTime) > 0 {
                DetailStatCard(
                    segments: TripDetailFormat.durationSegments(cachedDrivingTime, lang: l),
                    label: AppStrings.statMoving(l),
                    color: c.text
                )
                DetailStatCard(
                    segments: TripDetailFormat.durationSegments(cachedStoppedTime, lang: l),
                    label: AppStrings.statStops(l),
                    color: c.text
                )
            }
            DetailStatCard(
                value: tripAvgSpeed(trip, l).value,
                unit: tripAvgSpeed(trip, l).unit,
                label: AppStrings.statAvg(l),
                color: AppTheme.blue
            )
            // «Макс.» у вписанной рукой поездки равен средней — плитка рядом
            // со средней печатала бы то же число дважды. Её нет вовсе, а не
            // «есть с прочерком»: прочерк это обещание измерения, которого
            // не было.
            if trip.source == .recorded {
                DetailStatCard(
                    value: tripMaxSpeed(trip, l).value,
                    unit: tripMaxSpeed(trip, l).unit,
                    label: AppStrings.statMax(l),
                    color: AppTheme.red
                )
            }
            if hasElevation {
                DetailStatCard(
                    value: tripElevationGain(l).value,
                    unit: tripElevationGain(l).unit,
                    label: AppStrings.elevationGain(l),
                    color: c.text
                )
                DetailStatCard(
                    value: tripMaxAltitude(l).value,
                    unit: tripMaxAltitude(l).unit,
                    label: AppStrings.maxAltitude(l),
                    color: c.text
                )
            }

            // Энергия поездки (0.8.3): киловатт-часы, литры и деньги.
            // Плитка части есть, только если у части есть километры И у машины
            // задан её расход — «не задано» не печатается как «0».
            if let energy = tripEnergyInfo(trip) {
                if let electricity = energy.electricity {
                    DetailStatCard(
                        value: TripDetailFormat.fuelVolume(electricity.kWh, lang: l),
                        unit: AppStrings.unitKWhShort(l),
                        label: AppStrings.statElectricity(l),
                        color: AppTheme.teal
                    )
                }
                if let fuel = energy.fuel {
                    DetailStatCard(
                        // Canon writes «23.4 л» and «1 310 ₽». The «~» we used to
                        // prefix said "estimated", which every number on this
                        // screen is — and it made the tile read like a warning.
                        value: TripDetailFormat.fuelVolume(fuel.volume, lang: l),
                        unit: fuel.volUnit,
                        label: AppStrings.statFuel(l),
                        color: AppTheme.yellow
                    )
                }
                if let cost = energy.cost {
                    DetailStatCard(
                        value: TripDetailFormat.money(cost.amount),
                        unit: energy.currency,
                        label: cost.label,
                        color: AppTheme.accent
                    )
                }
            }
        }
    }

    /// Что показать в плитках энергии.
    ///
    /// Раскладку считает `EnergyEstimate` и держит `energyEstimate`, которую
    /// заполняет `reloadEnergy()` — В БАЗУ ЗА ДНЁМ ХОДИТ ОНА, а не `body`:
    /// поездкам того же дня нужен запрос, а `body` перерисовывается на каждый
    /// кадр. Здесь остаётся только выбор единиц и подписей.
    private func tripEnergyInfo(_ trip: Trip) -> TripEnergyTiles? {
        guard let vid = trip.vehicleId,
              let v = settings.vehicles.first(where: { $0.id == vid }),
              let e = energyEstimate else { return nil }

        // Литры или галлоны спрашивается у МАШИНЫ ТОЙ ПОЕЗДКИ, а не у
        // настройки аккаунта. Настройка одна, машин в гараже несколько — и до
        // 0.6.7 поездка на тойоте печаталась в галлонах просто потому, что в
        // гараже стояла американка. Диалект выводится из приборки: мильная
        // панель — галлоны, метрическая — литры.
        let dialect = v.consumptionUnit(app: distanceUnit)
        let currency = trip.fuelCurrency ?? FuelCurrency.current

        var fuel: TripEnergyTiles.Fuel?
        if e.litres > 0 {
            let volShort = dialect.volumeUnit == .gallons
                ? AppStrings.unitGallonsShort(lang.language)
                : AppStrings.unitLitresShort(lang.language)
            // Константа галлона живёт в `ConsumptionUnit` и больше нигде:
            // здесь стояла её ЧЕТВЁРТАЯ копия, записанная с обрезанной пятой
            // цифрой — 3.78541 против точных 3.785411784.
            let volume = dialect.volumeUnit == .gallons
                ? e.litres / ConsumptionUnit.litresPerGallon
                : e.litres
            fuel = .init(volume: volume, volUnit: volShort)
        }

        let electricity: TripEnergyTiles.Electricity? = e.kWh > 0 ? .init(kWh: e.kWh) : nil

        // Подпись стоимости говорит, У ЧЕГО она, когда цена есть только у
        // одной половины: «Стоимость» рядом с одними литрами из двух частей
        // поездки — это обещание полной суммы, которой у нас нет.
        var cost: TripEnergyTiles.Cost?
        if let total = e.totalCost {
            let label: String
            switch (e.electricCost, e.fuelCost) {
            case (.some, .some): label = AppStrings.statCost(lang.language)
            case (.some, .none): label = AppStrings.statCostElectricity(lang.language)
            case (.none, .some): label = AppStrings.statCostFuel(lang.language)
            case (.none, .none): label = AppStrings.statCost(lang.language)
            }
            cost = .init(amount: total, label: label)
        }

        guard fuel != nil || electricity != nil || cost != nil else { return nil }
        return TripEnergyTiles(electricity: electricity, fuel: fuel,
                               cost: cost, currency: currency)
    }

    // MARK: - Badges Section («Достижения поездки»)

    @ViewBuilder
    private func badgesSection(trip: Trip, c: AppTheme.Colors) -> some View {
        if !trip.earnedBadgeIds.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                DetailSectionHeader(text: AppStrings.tripAchievements(lang.language))
                TripAchievementsGrid(
                    badges: trip.earnedBadges,
                    language: lang.language,
                    onTap: { badge in selectedDetailBadge = badge }
                )
            }
        }
    }

    // MARK: - Photos Section

    /// Task 6: whether THIS device — a companion, not the owner — may add a
    /// photo to this trip. `false` for a stranger, a still-pending or
    /// declined invite, or while signed out; `true` only once the roster
    /// carries our own account id with `.accepted`. See
    /// `CompanionPhotoUploadModel.canAddPhoto`'s own doc comment.
    private var canAddCompanionPhoto: Bool {
        CompanionPhotoUploadModel.canAddPhoto(
            isOwn: isOwn,
            companions: companionsStore.companionsByTrip[tripId] ?? [],
            viewerAccountId: TokenStore.shared.accountId
        )
    }

    /// Лента «Моменты». Вынесена из тела: `TripDetailView.body` стоит у
    /// предела вывода типов, и каждый новый вызов с замыканиями режется сюда.
    private func momentsSection(trip: Trip) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            DetailSectionHeader(text: AppStrings.tripMomentsTitle(lang.language))
            TripMomentsTimeline(
                moments: tripMoments,
                startDate: trip.startDate,
                endDate: trip.endDate,
                totalElapsed: trip.duration,
                totalMetres: trip.distance,
                language: lang.language,
                highlightedId: highlightedMomentId,
                onSelectCheckpoint: isOwn ? { selectedCheckpoint = $0 } : nil,
                onNamePlace: isOwn ? { markPlace(fromPhoto: $0.id) } : nil,
                onOpenPhoto: { openPhoto(id: $0) },
                placeChips: placeChips,
                onOpenPlace: isOwn ? { openPlace($0) } : nil,
                segments: trip.segments,
                segmentHistory: segmentHistory,
                onSelectSegment: isOwn ? { selectedSegment = $0 } : nil
            )
        }
    }

    @ViewBuilder
    private func photosSection(_ c: AppTheme.Colors) -> some View {
        if !isOwn {
            // Someone else's photos: served from R2. Nothing here to delete
            // even for a companion — only Task 6's add control, gated by
            // `canAddCompanionPhoto`.
            if !remotePhotos.isEmpty || canAddCompanionPhoto {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        DetailSectionHeader(text: remotePhotos.isEmpty
                            ? AppStrings.photos(lang.language)
                            : "\(AppStrings.photos(lang.language)) · \(remotePhotos.count)")
                        if canAddCompanionPhoto {
                            Spacer()
                            companionAddPhotoButton
                        }
                    }
                    if !remotePhotos.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Array(remotePhotos.enumerated()), id: \.element.id) { index, photo in
                                    RemoteThumbnailView(
                                        urlString: photo.thumbnailUrl,
                                        fallbackURLString: photo.originalUrl
                                    )
                                    .frame(width: 74, height: 74)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        withAnimation(.easeInOut(duration: 0.2)) {
                                            selectedPhotoIndex = index
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        } else {
            ownPhotosSection(c)
        }
    }

    /// Task 6: the companion's add-photo control — same glyph/identifier as
    /// the owner's (`ownPhotosSection`'s), swapped for a spinner and
    /// disabled while `companionPhotoUpload.isUploading`, so the upload's
    /// progress is visible right where the tap happened.
    private var companionAddPhotoButton: some View {
        Button {
            Haptics.tap()
            showPhotoPicker = true
        } label: {
            if companionPhotoUpload.isUploading {
                ProgressView()
                    .scaleEffect(0.8)
                    .frame(width: 20, height: 20)
            } else {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(AppTheme.accent)
            }
        }
        // Same 44 pt target as the owner's «+».
        .frame(width: 44, height: 44)
        .contentShape(Rectangle())
        .padding(.trailing, -12)
        .padding(.vertical, -12)
        .disabled(companionPhotoUpload.isUploading)
        .accessibilityIdentifier("detail_add_photo")
        .accessibilityLabel(AppStrings.addPhotos(lang.language))
    }

    /// Fix 1: local `trip.photos` UNIONED with the server roster
    /// (`remotePhotos`, loaded on the owner path too — see `.task(id:
    /// tripId)`) by photo id — see `OwnTripPhotosModel` for why this is the
    /// only way a companion's upload ever becomes visible to the owner.
    /// The file-system probe is passed in because a local row can name a JPEG
    /// this device never had (sync pull writes photo rows but downloads no
    /// bytes; a backup restore leaves `TripPhotos/` behind) — see
    /// `OwnTripPhotosModel.merge`. `PhotoStorageService.localFileExists`
    /// caches, so asking once per body pass is a dictionary hit.
    private var ownPhotoItems: [OwnTripPhotosModel.Item] {
        let tripPhotos = trip?.photos ?? []
        let merged = OwnTripPhotosModel.merge(
            local: tripPhotos,
            remote: remotePhotos,
            localFileExists: { PhotoStorageService.localFileExists(filename: $0) }
        )
        // Hidden, never deleted. A row whose picture is gone from both the
        // device and the server is not something to show — it counted in
        // «Фото · N» and drew a broken tile — but it is also not something to
        // quietly erase: the server can destroy its own copy without asking
        // (taking a trip private does exactly that), and a row is the last
        // record that the photo was ever there. Hiding is reversible; deleting
        // is not, and this is not the code that gets to decide.
        let available = canJudgeMissingPhotos
            ? merged.filter { if case .missing = $0.source { return false } else { return true } }
            : merged
        guard filmingMode.isActive, let trip else { return available }
        let resolution = HiddenPartsResolver.resolve(
            points: trip.trackPoints, recordingBreaks: trip.recordingBreaks,
            startMetres: trip.hiddenParts?.startMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            endMetres: trip.hiddenParts?.endMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            sections: trip.hiddenParts?.sections ?? [], zone: HomeSettings.load().activeZone)
        let hiddenIds = Set(tripPhotos.filter {
            HiddenPartsResolver.photoIsHidden(capturedAt: $0.capturedAt,
                coordinate: $0.exifCoordinate, resolution: resolution,
                points: trip.trackPoints, zone: HomeSettings.load().activeZone)
        }.map(\.id))
        let knownPhotoIds = Set(tripPhotos.map(\.id))
        return available.filter { item in
            guard !hiddenIds.contains(item.id) else { return false }
            if case .remote = item.source { return knownPhotoIds.contains(item.id) }
            return true
        }
    }

    /// Whether "the server does not have this picture" is something this
    /// screen actually KNOWS, rather than something it merely failed to find
    /// out. Only then may a row with no local file be treated as a photo that
    /// no longer exists anywhere.
    ///
    /// Two cases qualify: a trip that was never on the server (there is no
    /// remote copy by definition), and a signed-in owner whose photo roster
    /// came back cleanly. A failed roster request, or no session to make one
    /// with, means silence — and silence is not an answer.
    private var canJudgeMissingPhotos: Bool {
        guard isOwn else { return false }
        if !(trip?.isOnServer ?? false) { return true }
        return auth.isSignedIn && !photosLoadFailed
    }

    private func ownPhotosSection(_ c: AppTheme.Colors) -> some View {
        let items = ownPhotoItems
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                DetailSectionHeader(text: !items.isEmpty
                    ? "\(AppStrings.photos(lang.language)) · \(items.count)"
                    : AppStrings.photos(lang.language))
                Spacer()
                Button { showPhotoPicker = true } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(AppTheme.accent)
                        // The glyph stays 20 pt; the target is 44 (it was
                        // 23 × 23 — half a finger). The negative trailing
                        // padding keeps the glyph on the card's right edge.
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .padding(.trailing, -12)
                .padding(.vertical, -12)
                .accessibilityIdentifier("detail_add_photo")
                .accessibilityLabel(AppStrings.addPhotos(lang.language))
            }

            if !items.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                            ownPhotoThumbnail(item, c)
                                .frame(width: 74, height: 74)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                // No "+N" badge. It was written for a strip
                                // that stopped at four tiles; this strip
                                // scrolls and draws every photo, so the
                                // badge blacked out the fourth picture to
                                // announce photos that were already on
                                // screen beside it — five photos rendered as
                                // four plus a «+2» over the fourth. The
                                // header («Фото · 5») is where the count
                                // belongs.
                                .onTapGesture {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        selectedPhotoIndex = index
                                    }
                                }
                                // Delete on a long press, not on a badge over
                                // every thumbnail. The canon strip is bare
                                // pictures (465:145-148), and a row of little
                                // ✕ marks turned a memory into an inbox.
                                // Works for a remote-only (companion's) photo
                                // too — see `deleteOwnPhoto`.
                                .onLongPressGesture {
                                    Haptics.action()
                                    photoToDelete = item
                                }
                        }
                    }
                }
            } else {
                // A button, not `.onTapGesture`: the tap has to answer under
                // the finger (press feedback), and VoiceOver has to call it a
                // button.
                Button {
                    Haptics.tap()
                    showPhotoPicker = true
                } label: {
                    HStack {
                        Spacer()
                        VStack(spacing: 4) {
                            Image(systemName: "camera")
                                .font(.system(size: 24))
                                .foregroundStyle(c.textTertiary)
                            Text(AppStrings.addPhotos(lang.language))
                                .font(.inter(12))
                                .foregroundStyle(c.textTertiary)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 20)
                    .surfaceCard(cornerRadius: 12)
                    .contentShape(RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(PressableCardStyle())
                .accessibilityIdentifier("detail_add_photo_card")
            }
        }
    }

    /// One tile of the owner's merged strip — a local file for anything
    /// this device has on disk, a presigned R2 URL for a remote-only
    /// (companion's) photo, and a stated blank for a row whose picture is
    /// nowhere. The blank is deliberate: dropping the item instead would
    /// quietly shrink the strip and the «Фото · N» header, so a photo the
    /// user remembers taking would look like one they never took. A tile
    /// that admits it is empty is the only version they can act on — tap it
    /// and the viewer offers the bin (`onDelete`), which is the ONLY way one
    /// of these rows is ever removed. Nothing here deletes on its own.
    @ViewBuilder
    private func ownPhotoThumbnail(_ item: OwnTripPhotosModel.Item, _ c: AppTheme.Colors) -> some View {
        switch item.source {
        case .local(let filename):
            AsyncThumbnailView(filename: filename)
        case .remote(let thumbnailURL, let originalURL):
            RemoteThumbnailView(urlString: thumbnailURL, fallbackURLString: originalURL)
        case .missing:
            // Same glyph the full-screen viewer already shows for a page it
            // could not load (`PhotoFullScreenView`), so the tile and what
            // it opens into say the same thing.
            Rectangle()
                .fill(c.cardAlt)
                .overlay {
                    Image(systemName: "photo.badge.exclamationmark")
                        .font(.system(size: 20))
                        .foregroundStyle(c.textTertiary)
                }
        }
    }

    /// Fix 1: routes the delete through whichever mechanism the photo
    /// actually has a home in. A local item keeps the existing CoreData
    /// path (`TripManager.deletePhoto`, which also enqueues the server-side
    /// delete once synced). A remote-only item — a companion's upload,
    /// which never gets a local row by design — has nothing local to
    /// remove, so it goes straight through `/photos/delete`; the server
    /// authorises this because the caller owns the TRIP, not because they
    /// own the photo (`PhotosService.assertCanDelete`).
    ///
    /// The branch is chosen by whether a local ROW exists, not by which
    /// picture the tile happened to draw. Since a row whose file is gone can
    /// now render from its server twin (`OwnTripPhotosModel.merge`), keying
    /// off `.remote` would have sent that one down the server-only path and
    /// left the local row behind — to reappear as a missing tile on the next
    /// reload. `.missing` lands here too: the row IS local, only its file is
    /// gone, and removing a path with nothing behind it is a no-op followed
    /// by the row delete we want. Only ever called from the long-press
    /// confirmation or the viewer's bin — nothing deletes on its own.
    private func deleteOwnPhoto(_ item: OwnTripPhotosModel.Item) {
        let hasLocalRow = trip?.photos.contains { $0.id == item.id } ?? false
        if hasLocalRow {
            mapVM.tripManager.deletePhoto(id: item.id, from: tripId)
            trip?.photos.removeAll { $0.id == item.id }
            remotePhotos.removeAll { $0.id == item.id }
            toastItem = ToastItem(type: .success, message: AppStrings.photoDeleted(lang.language))
        } else {
            // Optimistic: drop it from the strip immediately, restore (via a
            // fresh reload) if the server call fails.
            let previous = remotePhotos
            remotePhotos.removeAll { $0.id == item.id }
            Task { await deleteRemoteOwnPhoto(item.id, previous: previous) }
        }
    }

    private func deleteRemoteOwnPhoto(_ photoId: UUID, previous: [SocialTripPhoto]) async {
        struct DeleteReq: Encodable { let photoId: UUID }
        do {
            let _: EmptyResponse = try await APIClient.shared.post(
                APIEndpoint.photoDelete, body: DeleteReq(photoId: photoId))
            toastItem = ToastItem(type: .success, message: AppStrings.photoDeleted(lang.language))
        } catch {
            remotePhotos = previous
            toastItem = ToastItem(type: .error, message: AppStrings.companionPhotoDeleteFailed(lang.language))
        }
    }

    // MARK: - Helpers

    private static let dateTimeFormatters = LocalizedDateFormatter.patterns("d MMM, HH:mm")

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static let dayMonthFormatters = LocalizedDateFormatter.patterns("d MMMM")

    private func formattedDateFallback(_ date: Date) -> String {
        return Self.dateTimeFormatters[lang.language]?.string(from: date) ?? ""
    }

    /// «12:31 – 13:18», and «22:00 – 15 июня, 05:00» when the drive crosses
    /// midnight — the heading above already states the day it STARTED, so a
    /// bare «22:00 – 05:00» under it reads as seventeen hours run backwards.
    private func timeRange(_ trip: Trip) -> String {
        let start = Self.timeFormatter.string(from: trip.startDate)
        guard let end = trip.endDate else { return start }
        let endTime = Self.timeFormatter.string(from: end)
        guard !Calendar.current.isDate(trip.startDate, inSameDayAs: end) else {
            return "\(start) – \(endTime)"
        }
        let day = Self.dayMonthFormatters[lang.language]?.string(from: end) ?? ""
        return "\(start) – \(day), \(endTime)"
    }

    private var safeAreaTop: CGFloat { UIApplication.tt_safeAreaInsets?.top ?? 59 }

    private var safeAreaBottom: CGFloat { UIApplication.tt_safeAreaInsets?.bottom ?? 34 }
}

// MARK: - Disable ScrollView Bounce

/// Gates the local-state reactor `.navigationDestination` so SwiftUI only
/// sees it in contexts where we don't have a shared `pushPath` (i.e. the
/// legacy path — which no live flow hits today). When a parent provides a
/// `pushPath`, attaching this modifier would register a second destination
/// on the same NavigationStack and re-expose the depth-4 flash bug.
private struct TripDetailLocalReactorDestination: ViewModifier {
    @Binding var selectedReactorAuthor: SocialAuthor?
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.navigationDestination(isPresented: Binding(
                get: { selectedReactorAuthor != nil },
                set: { if !$0 { selectedReactorAuthor = nil } }
            )) {
                if let author = selectedReactorAuthor {
                    PublicProfileView(accountId: author.id, preloaded: author)
                }
            }
        } else {
            content
        }
    }
}

/// «Открыть путешествие» пушит `JourneyDetailView` в тот же стек.
///
/// Своим типом, а не строкой в `body`: у этого экрана вывод типов уже упирался
/// в таймаут, и всё, что можно вынести за его пределы, туда и выносится.
///
/// Гейт ограничивает невидимый navigation anchor, а не структуру содержимого.
/// `isOwn` определяется при загрузке: у чужой поездки меняется с true на false.
/// Условный wrapper оставлял две живые копии героя с одной MKMapView — они
/// либо бесконечно отбирали карту друг у друга, либо одна оставалась пустой.
/// Стабильный background сохраняет один экран и право владельца открывать
/// путешествие, в том числе у собственной поездки, пришедшей из ленты.
/// Для чужой поездки destination по-прежнему не регистрируется: лишние
/// вложенные destination раньше ломали глубокие цепочки профилей.
private struct TripDetailJourneyDestination: ViewModifier {
    @Binding var journeyId: UUID?
    let lang: LanguageManager
    let enabled: Bool

    func body(content: Content) -> some View {
        content.background {
            if enabled {
                Color.clear
                    .frame(width: 0, height: 0)
                    .navigationDestination(item: $journeyId) { id in
                        JourneyDetailView(journeyId: id)
                            .environmentObject(lang)
                    }
            }
        }
    }
}


/// Identifiable wrapper so the reactors peek can be presented with
/// `.sheet(item:)` off a plain emoji string.
private struct ReactorsPeekTarget: Identifiable {
    let emoji: String
    var id: String { emoji }
}
