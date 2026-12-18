import SwiftUI

extension Notification.Name {
    static let switchToFeedTab = Notification.Name("switchToFeedTab")
    static let feedScrollToTop = Notification.Name("feedScrollToTop")
    static let switchToTrackingTab = Notification.Name("switchToTrackingTab")
    static let openTripDetail = Notification.Name("openTripDetail")
    static let navigateToTrip = Notification.Name("navigateToTrip")
    /// A profile link was opened from outside the app —
    /// `https://trip-track.app/u/<id>` (universal link) or its
    /// `triptrack://profile/<id>` twin. Object is the account `UUID`.
    /// ContentView switches to the feed tab and re-posts `.navigateToProfile`
    /// once that tab's stack exists, the same two-phase handoff `.openTripDetail`
    /// uses.
    static let openUserProfile = Notification.Name("openUserProfile")
    /// «Посмотреть, как видят другие» из настроек видимости (0.6.3).
    ///
    /// Превью живёт в стеке таба «Я», а настройки — в листе внутри листа.
    /// Через канал, а не прямой навигацией: второй `PublicProfileView`,
    /// открытый поверх настроек, был бы вторым экраном той же личности с
    /// собственным загрузчиком.
    static let openOwnProfilePreview = Notification.Name("openOwnProfilePreview")
    static let openPrivacySettings = Notification.Name("openPrivacySettings")
    static let navigateToProfile = Notification.Name("navigateToProfile")
    static let dismissTripSummary = Notification.Name("dismissTripSummary")
    static let tripDeleted = Notification.Name("tripDeleted")
    static let tripRecordingEnded = Notification.Name("tripRecordingEnded")
    /// Поездку вписали рукой (0.8.0, «Плюс»): `TripManager.createManualTrip`.
    /// Object — `UUID` поездки.
    ///
    /// Отдельно от `.tripRecordingEnded` нарочно. У того на хвосте висят дела
    /// ФИНИША — `ContentView` переключает вкладку на карточку итогов, а
    /// `MyMapViewModel` ждёт следом ещё двух уведомлений одним пакетом, — и
    /// ничего из этого к вписанной рукой поездке не относится. Слушают его те
    /// же, кому есть что перечитать: лента и «Мои».
    static let manualTripCreated = Notification.Name("manualTripCreated")
    static let territoryRebuilt = Notification.Name("territoryRebuilt")
    static let syncPullCompleted = Notification.Name("syncPullCompleted")
    /// Открытое на карте изменилось (0.7.0): финиш поездки, фоновая сборка
    /// после обновления, стирание данных. Слушает «Атлас».
    static let revealedLayerChanged = Notification.Name("revealedLayerChanged")
    /// Найденное изменилось (0.7.0): финиш поездки поставил печати, стирание
    /// данных их снесло. Слушает «Атлас».
    static let discoveriesChanged = Notification.Name("discoveriesChanged")
    /// Места или проезды изменились (0.6.8): вкладка «Места» и чип у отметки
    /// перечитывают историю.
    static let placesChanged = Notification.Name("placesChanged")
    /// Открыть место из чужого стека (чип у отметки живёт в экране поездки,
    /// а тот — в ленте или профиле): двухфазно, как `.openTripDetail`.
    static let openPlace = Notification.Name("openPlace")
    static let navigateToPlace = Notification.Name("navigateToPlace")
    /// Открыть находку с экрана итогов (0.7.0): блок «Открыто» живёт в листе
    /// финиша, а печать — во вкладке «Атлас». Тот же двухфазный переход, что у
    /// `.openPlace`. Object — `Discovery.id`.
    static let openDiscovery = Notification.Name("openDiscovery")
    static let navigateToDiscovery = Notification.Name("navigateToDiscovery")
    /// Открыть чужое путешествие из чужого стека (тот же двухфазный переход,
    /// что у `.openTripDetail`/`.openPlace`) — deep link `triptrack://journey/<uuid>`
    /// и push-уведомления шлют сюда. Object — `UUID` путешествия.
    static let openJourneyDetail = Notification.Name("openJourneyDetail")
    static let navigateToJourney = Notification.Name("navigateToJourney")
    static let tripPrivacyChanged = Notification.Name("tripPrivacyChanged")
    /// Скрытые участки поездки сохранены. Object — `UUID` поездки. «Атлас» держит
    /// сводки поездок в кэше, и без этого сигнала проявление и ролик брали бы
    /// скрытое из прежней копии (ревью 0.9.6).
    static let tripHiddenPartsChanged = Notification.Name("tripHiddenPartsChanged")
    /// Photo added or removed from a trip. Feed listens so the card's photo
    /// indicator refreshes without forcing a pull-to-refresh.
    static let tripPhotosChanged = Notification.Name("tripPhotosChanged")
    /// Server returned `USER_BANNED` on any authenticated endpoint. AuthService
    /// observes this and triggers `signOut()` — local data stays intact so the
    /// user can still view (read-only) what they already have on device.
    static let userBanned = Notification.Name("userBanned")
    /// AutoTrip recovery rewound the active trip's start to a real motion
    /// onset N minutes ago. MapViewModel observes so its `recordingStartDate`
    /// + duration timer match. Object is the new `Date`.
    static let tripStartDateBackdated = Notification.Name("tripStartDateBackdated")
    /// Location authorization flipped. Object is `Bool` — true when denied or
    /// restricted. Posted by RealGPSProvider; MapViewModel mirrors it into
    /// `locationDenied` for the Record screen.
    static let locationAuthDenied = Notification.Name("locationAuthDenied")
    /// Open the Garage: switches to the Я tab (ContentView) where ProfileView
    /// presents the Garage sheet. Posted by VehiclePickerSheet's footer.
    static let openGarage = Notification.Name("openGarage")
    /// Second phase of `.openGarage`, re-posted by ContentView after the tab
    /// switch so a freshly-mounted ProfileView actually receives it.
    static let openGarageReady = Notification.Name("openGarageReady")
}

/// Payload for `.tripPrivacyChanged` — lets the feed optimistically remove/add the
/// affected card instead of waiting for the server round-trip.
struct PrivacyChangePayload {
    let tripId: UUID
    let isPrivate: Bool
    var excludeFromDiscovery: Bool? = nil
}

/// Preference carrying whether the currently-presented leaf view wants the
/// bottom CustomTabBar hidden (trip-detail screens want the bigger canvas).
/// Using a PreferenceKey keeps tab-bar control local to the view hierarchy
/// instead of threading bindings through every intermediate container.
struct HideTabBarPreferenceKey: PreferenceKey {
    static var defaultValue: Bool = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        // Any descendant requesting "hide" wins — detail screens want it gone.
        value = value || nextValue()
    }
}

extension View {
    /// Signal to the root container that this view (and while it's on-screen)
    /// prefers the CustomTabBar to be hidden. Use with `.onPreferenceChange`
    /// on the container or let `ContentView` handle it via its existing wiring.
    func hideAppTabBar(_ hide: Bool = true) -> some View {
        preference(key: HideTabBarPreferenceKey.self, value: hide)
    }
}

struct ContentView: View {
    @StateObject private var mapVM = MapViewModel()
    @State private var showHiddenEdgesQuestion = false
    @State private var didCheckHiddenQuestion = false
    /// Selected tab is `@AppStorage`-backed so onboarding can hand the
    /// user directly into the Record tab — landing on the empty feed
    /// after a fresh install gives no obvious next step, whereas Record
    /// shows the slide-to-start affordance.
    @AppStorage(AppTab.storageKey) private var selectedTab: AppTab = .home
    @State private var hideTabBar = false
    @Environment(\.colorScheme) private var systemScheme
    @EnvironmentObject private var lang: LanguageManager

    var body: some View {
        let c = AppTheme.colors(for: systemScheme)
        return ZStack(alignment: .bottom) {
            // Paint the theme background across the entire window, including
            // below the bottom safe area. Previously the feed's own black bg
            // only extended to the safe-area edge, so the strip around the
            // home indicator fell through to the system window color and
            // read as an out-of-place slab on devices with a chin (iPhone
            // 12, etc.). Painting bg here keeps the screen visually whole.
            c.bg.ignoresSafeArea()

            switch selectedTab {
            case .home:
                FeedView(tripManager: mapVM.tripManager, selectedTab: $selectedTab)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .maps:
                MyMapView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .record:
                TrackingView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .environment(\.colorScheme, mapVM.isDarkMap ? .dark : systemScheme)
                    // Схема выше подсунута под ночную карту, а глифы
                    // статус-бара живут по окну — дымке нужен второй ответ.
                    .environment(\.windowColorScheme, systemScheme)
            case .places:
                PlacesView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    // Клавиатура поиска НЕ двигает вкладку, и снять это можно
                    // только ЗДЕСЬ: панель «Мест» стоит смещением от края
                    // экрана, а безопасную зону под клавиатуру SwiftUI
                    // добавляет контейнеру вкладки — панель уезжала вверх на
                    // сотню точек, и поле поиска ложилось на часы. Внутри
                    // самой вкладки это снять нельзя: там уже сдвинутый
                    // контейнер (проверено тремя попытками и кадром).
                    .ignoresSafeArea(.keyboard, edges: .bottom)
            case .profile:
                ProfileView(hostedInTab: true)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            // Custom glass tab bar — hidden on Record tab, and also while any
            // descendant trip-detail view declared `.hideAppTabBar()`.
            if selectedTab != .record && !hideTabBar {
                CustomTabBar(selectedTab: $selectedTab)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .onPreferenceChange(HideTabBarPreferenceKey.self) { newValue in
            // No-op when the value didn't actually change — without this
            // guard, the preference write fires every body pass even when
            // the descendant's reported value is identical, producing the
            // 3× `AttributeGraph: cycle detected` at cold launch (one per
            // nested view boundary: ContentView → NavStack → FeedView).
            guard newValue != hideTabBar else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                hideTabBar = newValue
            }
        }
        .ignoresSafeArea(.keyboard)
        .ignoresSafeArea(edges: .bottom)
        .background(WindowLayoutReader().allowsHitTesting(false))
        .environmentObject(mapVM)
        // Force-quit recovery prompt — presented from the root so it fires on
        // launch regardless of the active tab (Figma 505:119).
        .sheet(isPresented: $mapVM.showRecoveryPrompt) {
            RecoveryPromptSheet()
                .environmentObject(mapVM)
                .environmentObject(lang)
        }
        .sheet(isPresented: $showHiddenEdgesQuestion, onDismiss: {
            if !UserDefaults.standard.bool(forKey: "privacy.edgeQuestionAnswered") {
                UserDefaults.standard.set(true, forKey: "privacy.edgeQuestionPendingOnPublish")
            }
        }) {
            HiddenEdgesQuestionSheet(onboarding: false) { metres in
                var settings = PrivacySettings.load()
                settings.edgeMetres = metres
                settings.save()
                UserDefaults.standard.set(true, forKey: "privacy.edgeQuestionAnswered")
                UserDefaults.standard.set(false, forKey: "privacy.edgeQuestionPendingOnPublish")
                showHiddenEdgesQuestion = false
            }
            .environmentObject(lang)
        }
        // Trip summary — root-level for the same reason: «Завершить и
        // сохранить» in the recovery prompt finishes a trip from ANY tab;
        // TrackingView only exists while .record is selected.
        //
        // KNOWN LIMITATION: if an auto-stop completes while a per-tab sheet
        // (garage, settings, discover…) is open, UIKit defers this
        // presentation until that sheet closes — the summary appears late
        // but is never lost (`item:` keeps it pending). A presentation
        // queue would remove the delay; not worth the machinery.
        .sheet(item: $mapVM.lastCompletedTrip) { trip in
            TripCompleteSummaryView(
                trip: trip,
                completionData: mapVM.lastCompletionData,
                onDone: { dismissSummary() }
            )
            .environmentObject(lang)
            .environmentObject(mapVM)
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
            .interactiveDismissDisabled()
        }
        .task {
            try? await Task.sleep(for: .milliseconds(900))
            presentHiddenQuestionIfIdle()
        }
        #if DEBUG
        .task {
            let arguments = ProcessInfo.processInfo.arguments
            // Any test or demo launch counts as answered: the question is a sheet over the whole app,
            // and seventy existing UI tests stopped at it (5 Nov 2026). `-open-hidden-question` asks for it.
            let launchedByATest = arguments.contains("-ui-testing") || arguments.contains("-hasCompletedOnboarding")
                || arguments.contains { $0.hasPrefix("-seed-") || $0.hasPrefix("-debug-") }
            if launchedByATest, !arguments.contains("-open-hidden-question") {
                UserDefaults.standard.set(true, forKey: "privacy.edgeQuestionAnswered")
            }
            if arguments.contains("-open-hidden-question") {
                showHiddenEdgesQuestion = true
                return
            }
            if arguments.contains("-open-privacy-settings")
                || arguments.contains("-debug-rewind-2026")
                || arguments.contains("-debug-winter-theme") {
                selectedTab = .profile
                return
            }
            if arguments.contains("-open-hidden-editor") || arguments.contains("-open-publish-sheet") || arguments.contains("-open-trip-map") {
                try? await Task.sleep(for: .milliseconds(700))
                let storedId = UserDefaults.standard.string(forKey: "debug.hiddenParts.tripId").flatMap(UUID.init(uuidString:))
                let repository = CoreDataTripRepository(persistenceController: .shared)
                let seededTrip: Trip? = storedId.flatMap { repository.fetchTripDetail(id: $0) }
                let trip = seededTrip ?? repository.fetchTrips(limit: 50, offset: 0).first
                if arguments.contains("-debug-publish-home-hint"), let trip,
                   let endpoint = trip.trackPoints.last?.coordinate {
                    var parts = trip.hiddenParts ?? TripHiddenParts()
                    parts.endMetres = 0
                    repository.updateHiddenParts(for: trip.id, parts: parts)
                    var home = HomeSettings.load()
                    home.latitude = endpoint.latitude
                    home.longitude = endpoint.longitude
                    home.save()
                }
                if let trip { NotificationCenter.default.post(name: .openTripDetail, object: trip.id) }
            }
        }
        #endif
        .fullScreenCover(isPresented: $mapVM.showBadgeCelebration) {
            BadgeCelebrationView(
                badges: mapVM.pendingBadges,
                onDismiss: {
                    mapVM.pendingBadges = []
                    mapVM.showBadgeCelebration = false
                    // Show trip summary after celebration (if there's a pending trip)
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(300))
                        mapVM.showPendingSummary()
                    }
                }
            )
            .environmentObject(lang)
        }
        .onReceive(NotificationCenter.default.publisher(for: .switchToFeedTab)) { _ in
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedTab = .home
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .switchToTrackingTab)) { _ in
            selectedTab = .record
        }
        .onReceive(NotificationCenter.default.publisher(for: .tripRecordingEnded)) { note in
            // The drive is over — the record screen has nothing left to say,
            // and what you want next is the trip you just made. Only from the
            // record tab: an auto-stop or a recovery finish can end a trip
            // while you are reading something else, and yanking the tab out
            // from under that would be worse than staying put.
            //
            // And only when there IS a trip. A junk-filtered one is deleted on
            // the spot, so this threw the user onto Я with nothing to look at
            // and no word about where their recording went — the record screen
            // says that itself, and it can only say it if we leave them on it.
            guard (note.object as? Bool) != true else { return }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(900))
                presentHiddenQuestionIfIdle()
            }
            guard selectedTab == .record else { return }
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedTab = .profile
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openGarage)) { _ in
            // Two-phase: switch the tab, then re-post once ProfileView has
            // mounted its listener — a one-shot notification consumed before
            // the view exists would be lost (same pattern as .openTripDetail).
            selectedTab = .profile
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                NotificationCenter.default.post(name: .openGarageReady, object: nil)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openTripDetail)) { notification in
            // Either a bare trip id (push handlers) or a TripDeepLink that
            // also says where inside the trip to land (inbox comment rows).
            let link: TripDeepLink? = (notification.object as? TripDeepLink)
                ?? (notification.object as? UUID).map { TripDeepLink(tripId: $0) }
            if let link {
                // Switch to feed tab and navigate to trip detail.
                //
                // KNOWN LIMITATION (also for .openGarageReady above): the
                // 300ms one-shot handoff assumes the target tab root mounts
                // its .onReceive within the window. On a contended cold
                // start (deep link + large-library migration holding the
                // main actor) the post can fire before the listener exists
                // and the navigation is dropped — the app still lands on
                // the right tab. A store-and-consume pending slot would
                // close this; deferred as a rare cold-start-only miss.
                selectedTab = .home
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(300))
                    NotificationCenter.default.post(name: .navigateToTrip, object: link)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openUserProfile)) { notification in
            // Same two-phase handoff as `.openTripDetail`: switch tabs first,
            // then re-post once the feed's stack has mounted its listener.
            guard let id = notification.object as? UUID else { return }
            selectedTab = .home
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                NotificationCenter.default.post(name: .navigateToProfile, object: id)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openJourneyDetail)) { notification in
            // Тот же двухфазный переход, что у `.openUserProfile`: сначала
            // вкладка, потом повтор — уже для смонтированного стека Ленты.
            guard let id = notification.object as? UUID else { return }
            selectedTab = .home
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                NotificationCenter.default.post(name: .navigateToJourney, object: id)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openPlace)) { notification in
            // Чип у отметки живёт в экране поездки — в ленте или профиле; место
            // же живёт во вкладке «Места». Тот же двухфазный переход, что у
            // `.openTripDetail`: сначала вкладка, потом повтор для её стека.
            guard let id = notification.object as? UUID else { return }
            selectedTab = .places
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                NotificationCenter.default.post(name: .navigateToPlace, object: id)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .openDiscovery)) { notification in
            // Блок «Открыто» живёт в листе финиша, печать — на «Атласе». Тот же
            // двухфазный переход, что у `.openPlace`: сначала вкладка, потом
            // повтор — уже для смонтированной карты.
            //
            // Лист финиша закрывает САМ блок (он сначала сохраняет описание и
            // публикацию — `commitEdits`), а эта строка — страховка на случай
            // второго отправителя: карта под непрозрачным листом не видна, и
            // переход выглядел бы как ничего не произошло.
            guard let id = notification.object as? UUID else { return }
            mapVM.lastCompletedTrip = nil
            selectedTab = .maps
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                NotificationCenter.default.post(name: .navigateToDiscovery, object: id)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .dismissTripSummary)) { _ in
            // Dismiss any showing summary/celebration when deep-linking to trip detail
            mapVM.lastCompletedTrip = nil
            mapVM.showBadgeCelebration = false
            mapVM.pendingBadges = []
        }
        .onAppear {
            StartupTrace.mark("ContentView ready (tab=\(selectedTab.rawValue))")
            // Clean up demo trip for users who onboarded before 0.1.1
            mapVM.tripManager.deleteDemoTripIfNeeded()
            // Configure auto-trip detection
            AutoTripService.shared.configure(mapViewModel: mapVM)
            AutoTripService.shared.startIfNeeded()
            #if DEBUG
            mapVM.debugShowSummaryForLastTrip()
            #endif
        }
    }

    private func presentHiddenQuestionIfIdle() {
        guard !didCheckHiddenQuestion else { return }
        guard HiddenEdgesQuestionPolicy.shouldAskOnOpen(
            answered: UserDefaults.standard.bool(forKey: "privacy.edgeQuestionAnswered"),
            recording: mapVM.isRecording,
            anotherSheetOpen: mapVM.showRecoveryPrompt || mapVM.lastCompletedTrip != nil
        ) else { return }
        didCheckHiddenQuestion = true
        showHiddenEdgesQuestion = true
    }

    private func dismissSummary() {
        mapVM.lastCompletedTrip = nil
        // Post-completion is the right emotional moment to ask for a
        // rating — the user just finished a trip, sees their stats,
        // and dismisses with a sense of accomplishment. Delay so the
        // sheet dismiss animation lands before the system prompt
        // pops up (otherwise they overlap on iOS 17+). All guards
        // (trip count, launch count, cooldown) live inside the
        // service — this call is a fire-and-forget hint.
        let tripCount = mapVM.tripManager.fetchTripCount()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            RatingPromptService.requestReviewIfReady(tripCount: tripCount)
        }
    }
}

#Preview {
    ContentView()
}
