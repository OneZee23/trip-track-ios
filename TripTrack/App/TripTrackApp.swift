import SwiftUI
import CoreText

@main
struct TripTrackApp: App {
    /// Stored-property default initializers on a struct with a custom
    /// `init()` all run BEFORE that `init()`'s body — in source declaration
    /// order (verified empirically: Swift does not defer them to the body).
    /// `StartupTrace`'s `t0` is set lazily on the FIRST `mark` call, so
    /// putting that call here, ahead of `persistenceController`, is what
    /// pulls `loadPersistentStores` (+ lightweight migration) into the trace
    /// instead of hiding it before t0 existed.
    private let startupMarkBegin: Void = StartupTrace.mark("app init begin")
    let persistenceController = PersistenceController.shared
    /// Right after the store attaches — see `startupMarkBegin` above. Must
    /// stay directly below `persistenceController` so nothing else (e.g.
    /// `storeHealth`'s default, which also touches `PersistenceController
    /// .shared`) races it into being the first access.
    private let startupMarkStoreOpened: Void = StartupTrace.mark("store opened")
    @StateObject private var themeManager = ThemeManager()
    @StateObject private var languageManager = LanguageManager()
    /// Выбранная единица расстояния. Живёт рядом с языком и по той же причине:
    /// это выбор, который меняет КАЖДЫЙ экран, а не состояние одного из них.
    ///
    /// Синглтон, а не свежий объект: ту же единицу читают сервисы вне SwiftUI
    /// (`DistanceUnit.current`), и второе зеркало разошлось бы с первым.
    @StateObject private var unitsManager = UnitsManager.shared
    /// Gates the whole window. See `StoreHealth` — the app must not draw a
    /// library it could not open.
    @StateObject private var storeHealth = StoreHealth.shared
    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding = false
    /// AppDelegate adapter — only purpose is receiving APNs device-token
    /// callbacks, which SwiftUI's `App` doesn't expose directly.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // "app init begin" now fires from `startupMarkBegin` above, before
        // any stored-property default initializer runs — see its doc comment.
        // Bundled fonts are registered at runtime instead of via Info.plist
        // UIAppFonts — Info.plist is skip-worktree-protected local config in
        // this repo, so the registration must live in code. PressStart2P =
        // pixel brand font; Handjet Black = LVL tag (Components spec);
        // Inter (5 weights) = the design's actual typeface (see AppFont).
        for font in ["PressStart2P-Regular", "Handjet-Black", "Inter-Regular",
                     "Inter-Medium", "Inter-SemiBold", "Inter-Bold", "Inter-ExtraBold"] {
            if let fontURL = Bundle.main.url(forResource: font, withExtension: "ttf") {
                CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, nil)
            }
        }
        // Translate the pre-0.6.0 Int tab selection into the new AppTab key
        // BEFORE any view reads @AppStorage(AppTab.storageKey).
        AppTab.migrateLegacySelectedTabIfNeeded()
        #if DEBUG
        // Simulator-only: `-seed-map-demo` fills an empty store with drives so
        // «Моя карта» has regions, clusters and cards to show. Compiled out of
        // release builds; does nothing unless the argument is passed.
        if DebugMapSeed.isRequested {
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
            UserDefaults.standard.set(AppTab.maps.rawValue, forKey: AppTab.storageKey)
            DebugMapSeed.run(territory: TerritoryManager())
        }
        if DebugHiddenPartsSeed.isRequested {
            if !DebugMapSeed.isRequested {
                UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
                DebugMapSeed.run(territory: TerritoryManager())
            }
            DebugHiddenPartsSeed.seed()
        }
        if let path = DebugGPXTripSeed.requestedPath {
            Task { @MainActor in await DebugGPXTripSeed.run(path: path) }
        }
        // `-seed-hang-stress`: задача H — библиотека в масштабе Sentry-тегов
        // (400 поездок × 2000 точек) с латчами миграций, сброшенными как
        // после обновления из стора. Замерять после этого — время до
        // «ContentView ready» и лог `StartupTrace`.
        if DebugMapSeed.isHangStressRequested {
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
            UserDefaults.standard.set(AppTab.maps.rawValue, forKey: AppTab.storageKey)
            DebugMapSeed.runHangStressIfNeeded()
        }
        #endif
        #if DEBUG && targetEnvironment(simulator)
        // Reset the persisted value once, rather than pinning AppStorage to
        // false through NSArgumentDomain. The latter can hide a completed
        // onboarding when a UI test repeats the flow in the same container.
        if ProcessInfo.processInfo.arguments.contains("-ui-test-onboarding") {
            UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
        }
        let launchArguments = ProcessInfo.processInfo.arguments
        if launchArguments.contains("-ui-testing"), !launchArguments.contains("-open-hidden-question") {
            UserDefaults.standard.set(true, forKey: "privacy.edgeQuestionAnswered")
        }
        if DebugGarageSeed.isRequested { DebugGarageSeed.run() }
        if DebugProfileCardSeed.isRequested {
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
            UserDefaults.standard.set(AppTab.profile.rawValue, forKey: AppTab.storageKey)
            DebugProfileCardSeed.clearCoverIfAsked()
            Task { await DebugProfileCardSeed.run() }
        }
        if DebugForeignTripFixture.isRequested {
            UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
            UserDefaults.standard.set(AppTab.home.rawValue, forKey: AppTab.storageKey)
            UserDefaults.standard.set(false, forKey: "feedSegmentFollowingV2")
        }
        #endif
        // Crash reporting MUST start first — otherwise any panic in the
        // services below would crash silently. No-op when SENTRY_DSN
        // is empty (dev / simulator).
        SentryService.start()
        // Persisted cold-launch counter feeds the rating-prompt eligibility
        // check ("only ask after a real engaged session, not on day 1").
        RatingPromptService.recordLaunch()
        // The services below write to CoreData on the way up — auto-trip
        // recovery, the sync queue, and (through SyncCoordinator →
        // recoverPendingEntities → SettingsManager) the settings row itself.
        // Starting them against a store that failed to open is precisely what
        // recreated a real user's settings row and left his level reading
        // zero, so they wait until the store is actually attached.
        // `StoreRecoveryView` drives the retry that releases them.
        if StoreHealth.shared.isOpen {
            AppBootstrap.startServicesOnce()
            // Шейдеры тумана — в фоне, до первого открытия «Атласа»
            // (Sentry APPLE-IOS-11, см. `FogPipelineCache`).
            FogPipelineCache.prewarm()
            StartupTrace.mark("app init done (services started)")
        } else {
            StartupTrace.mark("app init done — STORE NOT OPEN, services held")
        }
    }

    var body: some Scene {
        WindowGroup {
            if !storeHealth.isOpen {
                // Deliberately the FIRST branch: onboarding, the feed and every
                // screen behind them read CoreData, and an empty-looking app is
                // the bug this release exists to remove. The screen depends on
                // ThemeManager, LanguageManager, AppStrings and AppTheme only —
                // all UserDefaults-backed — so it cannot itself touch the store.
                StoreRecoveryView()
                    .environmentObject(themeManager)
                    .environmentObject(languageManager)
                    .environment(\.locale, languageManager.language.locale)
                    .environment(\.distanceUnit, unitsManager.distance)
                    .onAppear { themeManager.applyToWindows() }
            } else if hasCompletedOnboarding {
                ContentView()
                    // Тап мимо поля прячет клавиатуру везде, включая листы
                    // этого окна: одно правило вместо девяти точечных.
                    .dismissesKeyboardOnTapAnywhere()
                    .onAppear { ProductAnalytics.shared.flush() }
                    .onReceive(CacheManager.shared.networkRestored) { _ in
                        ProductAnalytics.shared.flush()
                    }
                    .environment(\.managedObjectContext, persistenceController.container.viewContext)
                    .environmentObject(themeManager)
                    .environmentObject(languageManager)
                    // SwiftUI reads `.textCase(.uppercase)`, date pickers and
                    // every system formatter off the environment locale. It
                    // defaults to the DEVICE language, which is not what the
                    // user picked in «Язык» — and on Turkish the difference is
                    // visible: `.uppercase` on the device locale turns «i»
                    // into «I» instead of «İ».
                    .environment(\.locale, languageManager.language.locale)
                    // Единица расстояния — из окружения, ровно как язык. Экран
                    // без явного инжекта (лист, всплывший поверх) прочитает её
                    // из умолчания ключа, то есть из `UserDefaults`: покажет
                    // ПРАВИЛЬНОЕ, просто не перерисуется на смене.
                    .environment(\.distanceUnit, unitsManager.distance)
                    // The theme is painted onto the WINDOW, not handed down as
                    // `preferredColorScheme` — see `ThemeManager.paint` for why
                    // the environment could not carry it. `init` runs before
                    // there is a window, so the saved mode lands here.
                    .onAppear { themeManager.applyToWindows() }
                    .onOpenURL { url in
                        handleDeepLink(url)
                    }
                    .task {
                        // Каталог секретов (0.7.0) — публичный список хешей,
                        // без аккаунта и без Cloud Sync. Спрашивается не чаще
                        // раза в сутки и ВНЕ главного актёра: на старте здесь
                        // рисуется первый экран, а разбор ответа и запись кэша
                        // на диск — работа, которой там не место.
                        // Находки отложены до после 1.0.0
                        // (`DiscoveriesAvailability`) — скрытой фиче сеть не
                        // положена.
                        if DiscoveriesAvailability.isActive {
                            Task.detached(priority: .utility) {
                                await CachedSecretCatalog.shared.refreshIfNeeded()
                            }
                        }
                        // Keep the on-device journal alive across relaunches:
                        // the system store only holds THIS process, so sweep
                        // it into our own files now and every couple of
                        // minutes while the app is in front. The background
                        // sweep below is the one that catches a kill.
                        await LogArchive.shared.startPeriodicSweep()
                        AuthService.shared.checkAuthStatus()
                        AuthService.shared.reviveSessionIfPossible()
                        // Replay APNs registration each cold launch — iOS rotates
                        // device tokens on rare occasions, and the only way to
                        // catch that is to ask for a fresh one. Idempotent;
                        // `PushNotificationManager` skips the server roundtrip
                        // if the token hasn't actually changed.
                        if NotificationManager.shared.isAuthorized {
                            PushNotificationManager.shared.registerForRemoteNotifications()
                            if AuthService.shared.isSignedIn {
                                await PushNotificationManager.shared.syncTokenToServer()
                            }
                        }
                    }
            } else {
                OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
                    .environmentObject(themeManager)
                    .environmentObject(languageManager)
                    .environment(\.locale, languageManager.language.locale)
                    .environment(\.distanceUnit, unitsManager.distance)
                    .onAppear { themeManager.applyToWindows() }
            }
        }
        // Going to the background is the last thing that happens before most
        // process deaths — sweep the system log into our own files there, or a
        // relaunch loses everything that was said since the last periodic one.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                ProductAnalytics.shared.flush()
                AuthService.shared.reviveSessionIfPossible()
                // Удалённая конфигурация (0.9.0) — на каждом возврате, но не
                // чаще `RemoteConfigStore.refreshInterval`; вне главного
                // актёра, как каталог секретов.
                Task.detached(priority: .utility) {
                    await RemoteConfigStore.shared.refreshIfNeeded()
                    await RemoteCatalogs.refreshIfNeeded()
                }
            }
            guard phase != .active else { return }
            Task { await LogArchive.shared.sweep() }
        }
    }

    private func handleDeepLink(_ url: URL) {
        // Universal links arrive here too (`.onOpenURL` delivers both). The
        // web page at `trip-track.app/u/<id>` is what a phone WITHOUT the app
        // gets; with the app installed iOS hands us the URL directly and the
        // browser never opens.
        if url.scheme == "https" || url.scheme == "http" {
            handleWebLink(url)
            return
        }
        guard url.scheme == "triptrack" else { return }

        switch url.host {
        // `triptrack://profile/<uuid>` — what the web landing page's «Открыть
        // в приложении» button fires, and the fallback on a device where
        // universal links aren't associated yet.
        case "profile", "u":
            let idString = url.pathComponents.dropFirst().first ?? ""
            if let id = UUID(uuidString: idString) {
                NotificationCenter.default.post(name: .openUserProfile, object: id)
            }
        case "recording":
            NotificationCenter.default.post(name: .switchToTrackingTab, object: nil)
        case "journey":
            // triptrack://journey/{uuid} — чужое публичное путешествие.
            let journeyIdString = url.pathComponents.dropFirst().first ?? ""
            if let journeyId = UUID(uuidString: journeyIdString) {
                NotificationCenter.default.post(name: .openJourneyDetail, object: journeyId)
            }
        case "trip":
            // Dismiss the finished Live Activity since user tapped through
            LiveActivityManager.shared.endActivity()
            // Dismiss any summary/celebration screens that might be showing
            NotificationCenter.default.post(name: .dismissTripSummary, object: nil)
            // Extract trip ID from path: triptrack://trip/{uuid}
            let tripIdString = url.pathComponents.dropFirst().first ?? ""
            if let tripId = UUID(uuidString: tripIdString) {
                // Small delay to let dismissals complete
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    NotificationCenter.default.post(name: .openTripDetail, object: tripId)
                }
            }
        default:
            break
        }
    }

    /// `https://trip-track.app/u/<uuid>` → that person's profile.
    ///
    /// Only our own host, and only the paths we publish in the
    /// apple-app-site-association file: anything else the system hands us
    /// (or a crafted link) falls through and does nothing, rather than
    /// steering the app off an arbitrary URL.
    private func handleWebLink(_ url: URL) {
        let host = url.host?.lowercased()
        guard host == "trip-track.app" || host == "www.trip-track.app" else { return }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard parts.count >= 2 else { return }
        switch parts[0] {
        case "u":
            if let id = UUID(uuidString: parts[1]) {
                NotificationCenter.default.post(name: .openUserProfile, object: id)
            }
        default:
            break
        }
    }
}
