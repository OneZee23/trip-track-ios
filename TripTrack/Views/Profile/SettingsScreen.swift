import SwiftUI

/// «Настройки» — обычный экран стека «Я», как гараж и черновики (0.9.6).
///
/// До 0.9.6 это был лист поверх «Я», и каждый экран внутри открывался ещё
/// одним листом поверх него; строки были на шаг мельче, чем на «Я» (плитка
/// 30 pt, 14.5 и 11 против 16 и 13), у каждой стояла цветная плитка, а группы
/// шли через 4 pt без заголовков. Владелец 17 ноября 2026: «выглядят как будто
/// выбиваются из общего удобного дизайна». Выбран вариант B из эскизов
/// (`~/Desktop/TripTrack/Reviews/2026-11-17-settings/`): экран пушится в
/// `mePath`, таб-бар на месте, строки и группы — `SettingsRows.swift`, плиток
/// нет. Выбор языка и темы и чаевые остались листами: это выбор значения и
/// покупка, а не экраны.
///
/// Групп четыре, и они названы, как «Черновики» на «Я»:
/// 1. «Аккаунт» — приватность, уведомления, аккаунт и синхронизация. У гостя
///    без заголовка: одна строка «Приватность» (согласие на статистику
///    использования живёт там и обязано быть доступно без аккаунта).
/// 2. «Админ» — только у аккаунта с `is_admin` (0.7.0).
/// 3. «Приложение» — язык, тема, единицы и формат.
/// 4. «Связь с автором» — письмо, канал, логи, чаевые. Логи здесь, потому что
///    файл логов — вложение к письму строкой выше, а не инструмент.
///
/// Строки, которые открывают свой экран, отдают нажатие замыканием `onOpen`,
/// а пушит хозяин стека (`ProfileView`): `NavigationLink(value:)` в
/// типизированном `mePath` мёртв — то же устройство, что у клубов.
struct SettingsScreen: View {
    enum Destination: Hashable {
        case privacy
        case accountSync
        case appPreferences
        case logs
        case adminPanel
    }

    /// Флаги уведомлений с сервера. Принадлежат `ProfileView` и приходят сюда
    /// и в «Приватность» одним экземпляром: «Уведомления» здесь и «Добавление
    /// в попутчики» там — два вида на ОДИН серверный пакет, и два загрузчика
    /// писали бы все пять флагов поверх друг друга.
    @ObservedObject var notifications: NotificationSwitches
    var onOpen: (Destination) -> Void

    @EnvironmentObject private var lang: LanguageManager
    @EnvironmentObject private var themeManager: ThemeManager
    @EnvironmentObject private var mapVM: MapViewModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dismiss) private var dismiss

    @ObservedObject private var settings = SettingsManager.shared
    @ObservedObject private var auth = AuthService.shared
    /// Живой маркер у «Аккаунт и синхронизация» — см. `SyncState`.
    @ObservedObject private var syncQueue = SyncQueue.shared
    /// Не `@Environment`, а сам писатель: единицу меняют на экране ниже, и
    /// строка обязана показать новую сразу по возвращении.
    @ObservedObject private var units = UnitsManager.shared
    /// Ради одной строки — «Сказать спасибо»: её видно везде, кроме витрины,
    /// которая платного не продаёт.
    @ObservedObject private var plusStore = PlusStore.shared
    @ObservedObject private var plusAccess = PlusAccess.shared
    /// Дом входит в подпись строки «Приватность».
    @ObservedObject private var home = HomeManager.shared
    /// Сводка приватности говорит, что скрыто ПО ФАКТУ: режим съёмки бывает
    /// включён и сам, на время записи экрана, а `privacy.filmingManual` знает
    /// только про тумблер (ревью 0.9.6).
    @ObservedObject private var filmingMode = FilmingModeManager.shared

    /// Копия локальной приватности ради подписи строки «Приватность».
    /// Перечитывается по уведомлениям `PrivacySettings.save()` и на каждом
    /// появлении: экран ниже пишет в `UserDefaults`, а не в эту копию.
    @State private var privacy = PrivacySettings.load()
    @State private var showLanguagePicker = false
    @State private var showThemePicker = false
    /// Настоящий лист чаевых. Имя своё, потому что `showTipJar` рядом — это
    /// DEBUG-проба StoreKit (`TipJarDebugView`), совсем другой экран.
    @State private var showTips = false
    #if DEBUG
    @State private var showTipJar = false
    #endif

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let l = lang.language

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                accountGroup(l)
                if notifications.isAdmin {
                    adminGroup(l)
                }
                appGroup(l)
                authorGroup(l)
                #if DEBUG
                devGroup()
                #endif
                footer(c, l)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, CustomTabBar.clearanceAboveSafeArea)
        }
        .scrollIndicators(.hidden)
        .background(c.bg)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) {
            CustomNavBar(title: AppStrings.settingsTitle(l))
        }
        // Рисует открытый «?»-пузырь поверх всех карточек экрана: пузырь,
        // нарисованный внутри строки, закрывали бы группы ниже. См.
        // `SettingsHintButton`.
        .settingsHintLayer()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("settings_screen")
        // По сессии: у гостя нет серверных флагов, а вход, случившийся при
        // открытом экране, не должен оставить появившийся переключатель
        // в состоянии загрузки.
        .task(id: auth.isSignedIn) {
            guard auth.isSignedIn else { notifications.forgetAccount(); return }
            await notifications.load()
        }
        .onAppear { privacy = PrivacySettings.load() }
        .onReceive(NotificationCenter.default.publisher(for: .privacyEdgeChanged)) { _ in
            privacy = PrivacySettings.load()
        }
        .onReceive(NotificationCenter.default.publisher(for: .filmingSettingsChanged)) { _ in
            privacy = PrivacySettings.load()
        }
        .sheet(isPresented: $showLanguagePicker) {
            languagePicker(l)
        }
        .sheet(isPresented: $showThemePicker) {
            themePicker(l)
        }
        .sheet(isPresented: $showTips) {
            TipJarSheet().environmentObject(lang)
        }
        #if DEBUG
        .sheet(isPresented: $showTipJar) {
            TipJarDebugView()
        }
        #endif
    }

    // MARK: - Аккаунт

    /// Кто вас видит, что вам приходит и где живёт сам аккаунт — одна группа,
    /// потому что это один предмет.
    @ViewBuilder
    private func accountGroup(_ l: LanguageManager.Language) -> some View {
        if auth.isSignedIn {
            SettingsGroup(title: AppStrings.sectionAccountLabel(l)) {
                privacyRow(l)

                SettingsRowDivider()

                SettingsRow(
                    title: AppStrings.settingsNotifications(l),
                    hint: AppStrings.settingsHintNotifications(l),
                    isEnabled: notifications.isLoaded,
                    stacksTrailingAtAccessibilitySize: false
                ) {
                    SettingsSwitch(
                        title: AppStrings.settingsNotifications(l),
                        isOn: Binding(
                            get: { notifications.master },
                            set: { notifications.setMaster($0) }
                        ),
                        isEnabled: notifications.isLoaded
                    )
                }
                .accessibilityIdentifier("settings_notifications")

                SettingsRowDivider()

                // Строка несёт состояние того, что открывает: «выключена» /
                // «синхронизировано» / «3 в очереди», вживую.
                SettingsRow(
                    title: AppStrings.settingsAccountSync(l),
                    action: { onOpen(.accountSync) }
                ) {
                    HStack(spacing: 8) {
                        SyncStatusMarker(state: syncState, language: l)
                        SettingsRowChevron()
                    }
                }
                .accessibilityIdentifier("settings_account_sync")
            }
            .animation(.easeInOut(duration: 0.2), value: syncState)
        } else {
            // Согласие на статистику использования локальное и обязано быть
            // доступно без аккаунта и без Cloud Sync.
            SettingsGroup {
                privacyRow(l)
            }
        }
    }

    private func privacyRow(_ l: LanguageManager.Language) -> some View {
        SettingsRow(
            title: AppStrings.privacyTitle(l),
            subtitle: privacySummary(l),
            action: { onOpen(.privacy) }
        ) {
            SettingsRowChevron()
        }
        .accessibilityIdentifier("settings_privacy")
    }

    /// Что сейчас скрыто, а не что можно настроить: «Дом скрыт · Начало и
    /// конец скрыты». Пусто — прежнее «Кто вас видит». Публичность профиля
    /// известна только после `/auth/me`; пока ответа нет, о ней молчим, а не
    /// угадываем.
    private func privacySummary(_ l: LanguageManager.Language) -> String {
        var parts: [String] = []
        if filmingMode.isActive {
            parts.append(AppStrings.privacySummaryFilming(l))
        }
        if home.settings.activeZone != nil {
            parts.append(AppStrings.privacySummaryHome(l))
        }
        if let metres = privacy.edgeMetres, metres > 0 {
            parts.append(AppStrings.privacySummaryEdges(l))
        }
        if auth.isSignedIn, auth.isPublicProfile == false {
            parts.append(AppStrings.privacySummaryProfileClosed(l))
        }
        return parts.isEmpty
            ? AppStrings.privacyRowSub(l).sentenceCased(l)
            : parts.joined(separator: " · ")
    }

    private var syncState: SyncState {
        .current(
            enabled: settings.cloudSyncEnabled,
            isSyncing: syncQueue.isSyncing,
            pending: syncQueue.pendingCount,
            batchProcessed: syncQueue.batchProcessed,
            batchTotal: syncQueue.batchTotal
        )
    }

    // MARK: - Админ

    /// Видна ровно одному человеку — тому, кому флаг `is_admin` поставили
    /// руками в базе. Своя группа, а не строка в «Аккаунте»: «Аккаунт» — про
    /// ТВОЙ аккаунт, а регистрация чужого человека к нему не относится.
    private func adminGroup(_ l: LanguageManager.Language) -> some View {
        SettingsGroup(title: AppStrings.adminSectionTitle(l)) {
            // Вход в админку (0.9.0): права всё равно решает сервер на каждом
            // запросе — строка здесь вход, а не защита.
            SettingsRow(
                title: AppStrings.adminPanelTitle(l),
                subtitle: AppStrings.adminPanelSubtitle(l).sentenceCased(l),
                action: { onOpen(.adminPanel) }
            ) {
                SettingsRowChevron()
            }
            .accessibilityIdentifier("settings_admin_panel")

            SettingsRowDivider()

            SettingsRow(
                title: AppStrings.adminNotifyNewUsers(l),
                hint: AppStrings.adminHintNewUsers(l),
                isEnabled: notifications.isLoaded,
                stacksTrailingAtAccessibilitySize: false
            ) {
                SettingsSwitch(
                    title: AppStrings.adminNotifyNewUsers(l),
                    isOn: Binding(
                        get: { notifications.newAccounts },
                        set: { notifications.setNewAccounts($0) }
                    ),
                    isEnabled: notifications.isLoaded
                )
            }
            .accessibilityIdentifier("settings_admin_new_accounts")
        }
    }

    // MARK: - Приложение

    /// Слова, потом вид, потом числа. Гостю тоже: здесь ничего не требует
    /// сессии.
    private func appGroup(_ l: LanguageManager.Language) -> some View {
        SettingsGroup(title: AppStrings.settingsGroupApp(l)) {
            SettingsRow(
                title: AppStrings.lang(l),
                action: { showLanguagePicker = true }
            ) {
                SettingsValueText(text: l.endonym)
            }
            .accessibilityIdentifier("settings_language")

            SettingsRowDivider()

            SettingsRow(
                title: AppStrings.theme(l),
                action: { showThemePicker = true }
            ) {
                SettingsValueText(text: themeLabel(themeManager.mode, l))
            }
            .accessibilityIdentifier("settings_theme")

            SettingsRowDivider()

            // «Единицы» и «Средняя скорость» — экраном ниже. Текущая единица
            // всё равно напечатана справа, так что ответ на «в чём считает?»
            // читается без перехода.
            SettingsRow(
                title: AppStrings.settingsAppPrefs(l),
                action: { onOpen(.appPreferences) }
            ) {
                HStack(spacing: 6) {
                    SettingsValueText(text: unitRowValue(l))
                    SettingsRowChevron()
                }
            }
            .accessibilityIdentifier("settings_app_prefs")
        }
    }

    /// «км» / «мили» справа в строке «Единицы и формат» — короткая подпись
    /// ТЕКУЩЕЙ единицы. Форму выбирает `unitDistanceShort` по числу 100:
    /// у мили в русском она зависит от числа, а строка числа не показывает.
    private func unitRowValue(_ l: LanguageManager.Language) -> String {
        AppStrings.unitDistanceShort(l, unit: units.distance, value: 100, fractionDigits: 0)
    }

    private func themeLabel(_ mode: ThemeManager.Mode, _ l: LanguageManager.Language) -> String {
        switch mode {
        case .system: return AppStrings.themeSystem(l)
        case .dark: return AppStrings.dark(l)
        case .light: return AppStrings.light(l)
        }
    }

    private func themeBadge(_ mode: ThemeManager.Mode) -> String {
        switch mode {
        case .system: return "gearshape.fill"
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        }
    }

    // MARK: - Пикеры (Figma 1685:119 / 176 / 233)

    private func languagePicker(_ l: LanguageManager.Language) -> some View {
        // RU первым, как рисует канон, потом EN и остальные —
        // `Language.displayOrder`, а не `allCases`: тот в порядке объявления и
        // начинал бы с английского на русском телефоне.
        SettingsOptionPicker(
            title: AppStrings.lang(l),
            options: LanguageManager.Language.displayOrder,
            selection: l,
            footnote: AppStrings.languagePickerFootnote(l),
            badge: { $0.badge },
            // Эндонимы: каждый язык называет себя на себе. Не перевод.
            label: { $0.endonym },
            onSelect: { lang.language = $0 },
            accessibilityPrefix: "settings_language"
        )
    }

    private func themePicker(_ l: LanguageManager.Language) -> some View {
        SettingsOptionPicker(
            title: AppStrings.theme(l),
            options: [ThemeManager.Mode.system, .light, .dark],
            selection: themeManager.mode,
            footnote: AppStrings.themePickerFootnote(l),
            badge: { themeBadge($0) },
            badgeIsSymbol: true,
            label: { themeLabel($0, l) },
            onSelect: { themeManager.mode = $0 },
            accessibilityPrefix: "settings_theme"
        )
    }

    // MARK: - Связь с автором

    /// Логи здесь, а не среди инструментов: файл логов — вложение к письму
    /// строкой выше. «Сказать спасибо» — здесь же (решение владельца 30 сен
    /// 2026): группа отвечает на «кто это сделал и как с ним связаться», и
    /// благодарность — часть того же разговора.
    private func authorGroup(_ l: LanguageManager.Language) -> some View {
        SettingsGroup(title: AppStrings.settingsGroupAuthor(l)) {
            SettingsRow(
                title: AppStrings.writeAuthor(l),
                subtitle: AppStrings.settingsWriteToAuthorSub(l).sentenceCased(l),
                action: { openURL("mailto:\(Self.authorEmail)") }
            ) {
                SettingsRowChevron()
            }
            .accessibilityIdentifier("settings_write_author")

            SettingsRowDivider()

            SettingsRow(
                title: AppStrings.telegramChannel(l),
                subtitle: AppStrings.settingsTelegramSub(l).sentenceCased(l),
                action: { openURL(Self.telegramChannelURL) }
            ) {
                SettingsRowChevron()
            }
            .accessibilityIdentifier("settings_telegram")

            SettingsRowDivider()

            SettingsRow(
                title: AppStrings.settingsSendLogs(l),
                subtitle: AppStrings.settingsSendLogsSub(l).sentenceCased(l),
                action: { onOpen(.logs) }
            ) {
                SettingsRowChevron()
            }
            .accessibilityIdentifier("settings_send_logs")

            // Прячет строку только витрина, которая платного не продаёт: там
            // платёж физически не пройдёт. Подписчику видна — чаевые и
            // подписка разные сделки (решение владельца, спека §11).
            if TipEntry.isVisible(status: proStatus) {
                SettingsRowDivider()

                SettingsRow(
                    title: AppStrings.tipsEntry(l),
                    subtitle: AppStrings.settingsTipsSub(l).sentenceCased(l),
                    action: { showTips = true }
                ) {
                    SettingsRowChevron()
                }
                .accessibilityIdentifier("settings_support")
            }
        }
    }

    /// Статус подписки — ОДИН ответ на «видно ли платное», тот же, что у «Я».
    private var proStatus: ProStatus {
        ProStatus.resolve(
            state: plusStore.state,
            expires: plusStore.displayExpiry,
            isPending: plusStore.awaitingApproval,
            storefrontHidesPlus: plusAccess.storefrontHidesPlus
        )
    }

    /// Единственный адрес, который приложение публикует (политика
    /// приватности и условия). Его же берёт карточка «Атлас в бете» — один
    /// ящик на всё приложение.
    static let authorEmail = "privacy@trip-track.app"
    private static let telegramChannelURL = "https://t.me/onezee_co"

    // MARK: - Подвал

    private func footer(_ c: AppTheme.Colors, _ l: LanguageManager.Language) -> some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let footerLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(spacing: 16))
        let versionLayout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(spacing: 6))
        return VStack(spacing: 10) {
            versionLayout {
                Text("TRIP TRACK")
                    .font(.custom("PressStart2P-Regular", size: 8))
                    .foregroundStyle(AppTheme.accent)
                Text("· v\(version) · OneZee")
                    .font(.interScaled(12))
                    .foregroundStyle(c.textSecondary)
            }

            footerLayout {
                Button {
                    Haptics.tap()
                    UIApplication.shared.open(AppConfig.privacyPolicyURL(l))
                } label: {
                    Text(AppStrings.privacyPolicy(l))
                        .font(.interScaled(11, weight: .medium))
                        .foregroundStyle(c.textSecondary)
                        .underline()
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        // Кнопка ловит нажатие по форме подписи, а не по рамке:
                        // `.frame(minHeight: 44)` в дереве доступности мерился 13 pt.
                        .tapTarget()
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings_privacy_policy")

                Button {
                    Haptics.tap()
                    UIApplication.shared.open(AppConfig.termsURL(l))
                } label: {
                    Text(AppStrings.termsOfService(l))
                        .font(.interScaled(11, weight: .medium))
                        .foregroundStyle(c.textSecondary)
                        .underline()
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .tapTarget()
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings_terms")
            }

            // Атрибуция OpenStreetMap — обязательство ODbL: имена объектов в
            // загадках «Атласа» выведены из OSM, и лицензия требует назвать
            // источник и дать ссылку на неё.
            Button {
                Haptics.tap()
                UIApplication.shared.open(AppConfig.osmCopyrightURL)
            } label: {
                Text(AppStrings.osmAttribution(l))
                    .font(.interScaled(11))
                    .foregroundStyle(c.textSecondary)
                    .underline()
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .tapTarget()
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings_osm_attribution")

            // Natural Earth — общественное достояние: ни ссылки, ни текста
            // лицензия не требует, поэтому строка, а не кнопка. Рядом с OSM,
            // потому что вопрос у человека один («откуда это»), а источника два.
            Text(AppStrings.naturalEarthAttribution(l))
                .font(.interScaled(11))
                .foregroundStyle(c.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("settings_ne_attribution")
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    #if DEBUG
    // MARK: - Dev (только отладочная сборка)

    /// Повторить первые экраны, не удаляя приложение, и открыть экран финиша
    /// без поездки. В Release этой группы нет вовсе.
    private func devGroup() -> some View {
        SettingsGroup(title: "DEV · только debug-сборка") {
            SettingsRow(
                title: "Пройти онбординг заново",
                action: { restartOnboarding() }
            ) {
                SettingsRowChevron()
            }

            SettingsRowDivider()

            // Экран финиша иначе достижим только поездкой, пережившей фильтр
            // мусора, то есть каждая его правка — это поездка на улицу.
            SettingsRow(
                title: "Экран финиша (отладка)",
                action: { showDebugFinishScreen() }
            ) {
                SettingsRowChevron()
            }

            SettingsRowDivider()

            // Проба денежного тракта: отвечает на «проходит ли покупка и что
            // отдаёт Apple», а не на «можно ли принимать донаты».
            SettingsRow(
                title: "Проба доната (StoreKit)",
                action: { showTipJar = true }
            ) {
                SettingsRowChevron()
            }
        }
    }

    private func showDebugFinishScreen() {
        Haptics.action()
        dismiss()
        // Итоги показывает корень приложения; сначала уходим к «Я».
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            mapVM.debugShowLastTripSummary()
        }
    }

    private func restartOnboarding() {
        Haptics.action()
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 350_000_000)
            UserDefaults.standard.set(false, forKey: "hasCompletedOnboarding")
        }
    }
    #endif

    // MARK: - Handlers

    private func openURL(_ string: String) {
        if let u = URL(string: string) {
            UIApplication.shared.open(u)
        }
    }
}
