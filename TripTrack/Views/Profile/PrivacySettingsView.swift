import SwiftUI

/// «Приватность» — кто вас видит, экраном ниже «Настроек».
///
/// С 0.9.6 — обычная страница стека «Я» (`MeDest.settingsPage(.privacy)`), а
/// не лист поверх листа «Настроек», и собрана теми же группами и строками,
/// что сами «Настройки» (`SettingsRows.swift`): заголовок над карточкой,
/// название 16, подпись 13, системный переключатель, плиток со значками нет.
/// Решение владельца 17 ноября 2026, вариант B эскизов.
///
/// Тумблеры видимости когда-то стояли первыми в самих настройках и читались
/// анкетой; здесь у каждого есть место сказать подписью, что он делает, вместо
/// «?»-пузыря.
struct PrivacySettingsView: View {
    /// Принадлежит `ProfileView` и приходит сюда тем же экземпляром, что в
    /// «Настройки»: «Добавление в попутчики» здесь и «Уведомления» там — два
    /// вида на ОДИН серверный пакет, и два загрузчика писали бы все пять
    /// флагов поверх друг друга.
    @ObservedObject var notifications: NotificationSwitches

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit

    @ObservedObject private var settings = SettingsManager.shared
    @ObservedObject private var auth = AuthService.shared
    @ObservedObject private var plus = PlusAccess.shared
    @ObservedObject private var usage = ProductAnalytics.shared
    @ObservedObject private var home = HomeManager.shared

    /// Optimistic value for «Публичный профиль» while the server write is in
    /// flight; nil = mirror `auth.isPublicProfile`.
    @State private var publicProfileDraft: Bool?
    @State private var visibilityDrafts: [ProfileVisibilityBlock: Bool] = [:]
    @State private var visibilityGenerations: [ProfileVisibilityBlock: Int] = [:]
    /// True while /auth/me is in flight — the row draws inert rather than
    /// absent for that moment.
    @State private var probing = false
    @State private var privacySettings = PrivacySettings.load()
    @State private var showEdgePicker = false
    @State private var showHomeSettings = false

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let l = lang.language

        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                placesGroup(l)
                filmingGroup(l)
                if auth.isSignedIn {
                    audienceGroup(l)
                    visibilityGroup(l)
                }
                usageGroup(l)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, CustomTabBar.clearanceAboveSafeArea)
        }
        .scrollIndicators(.hidden)
        .background(c.bg)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) {
            CustomNavBar(title: AppStrings.privacyTitle(l))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("privacy_screen")
        .sheet(isPresented: $showEdgePicker) {
            SettingsOptionPicker(
                title: AppStrings.privacyEdgesTitle(l),
                options: PrivacyEdgeOption.allCases,
                selection: PrivacyEdgeOption(edgeMetres: privacySettings.edgeMetres),
                footnote: AppStrings.privacyEdgeFootnote(l),
                badge: { $0.badge(unit: distanceUnit, language: l) },
                label: { $0.label(l) },
                onSelect: { option in
                    privacySettings.edgeMetres = option.metres
                    privacySettings.save()
                },
                accessibilityPrefix: "privacy_edges"
            )
        }
        .sheet(isPresented: $showHomeSettings) {
            HomeSheet().environmentObject(lang)
        }
        .task {
            // The one caller of /auth/me on this path: the profile switch is
            // drawn only after a real answer (F2).
            guard auth.isSignedIn else { return }
            probing = true
            await auth.refreshMe()
            probing = false
        }
        // Флаги грузят и «Настройки», но сюда приходят и мимо них: разовая
        // карточка кладёт в путь оба экрана сразу, и «Настройки» под этим
        // экраном не появляются, пока к ним не вернулись. Без своей загрузки
        // «Добавление в попутчики» оставалось бы серым. `load()` повторно
        // сервер не спрашивает.
        .task(id: auth.isSignedIn) {
            guard auth.isSignedIn else { notifications.forgetAccount(); return }
            await notifications.load()
        }
    }

    // MARK: - Места, которые не видны другим

    private func placesGroup(_ l: LanguageManager.Language) -> some View {
        SettingsGroup(
            title: AppStrings.privacyPlacesSection(l),
            footnote: AppStrings.hiddenPrivacyIntro(l)
        ) {
            // Дом открывает свой лист с картой — это переход, поэтому стрелка.
            // Справа — радиус, только пока зона действительно режет треки.
            SettingsRow(
                title: AppStrings.homeSheetTitle(l),
                action: { showHomeSettings = true }
            ) {
                HStack(spacing: 6) {
                    if let zone = home.settings.activeZone {
                        SettingsValueText(
                            text: Measure.radius(metres: zone.radius, unit: distanceUnit, lang: l))
                    }
                    SettingsRowChevron()
                }
            }
            .accessibilityIdentifier("privacy_home_row")

            SettingsRowDivider()

            // Выбор значения из списка — значение без стрелки, как язык и тема.
            SettingsRow(
                title: AppStrings.privacyEdgesTitle(l),
                action: { showEdgePicker = true }
            ) {
                SettingsValueText(text: edgeValue(l))
            }
            .accessibilityIdentifier("privacy_trip_edges")
        }
    }

    private func edgeValue(_ l: LanguageManager.Language) -> String {
        // «Не скрывать» сохраняется нулём (вопрос, онбординг и этот же экран
        // пишут 0), и «0 м» здесь читалось бы как настройка, а не её отсутствие.
        guard let metres = privacySettings.edgeMetres, metres > 0 else { return AppStrings.privacyEdgeNever(l) }
        return Measure.radius(metres: Double(metres), unit: distanceUnit, lang: l)
    }

    // MARK: - Режим съёмки

    /// Без заголовка: первая строка и есть «Режим съёмки», и заголовок над ней
    /// повторил бы те же два слова.
    private func filmingGroup(_ l: LanguageManager.Language) -> some View {
        SettingsGroup(footnote: AppStrings.hiddenPrivacyModeFootnote(l)) {
            switchRow(
                title: AppStrings.filmingTitle(l),
                subtitle: AppStrings.filmingSubtitle(l),
                isOn: Binding(
                    get: { privacySettings.filmingManual },
                    set: { value in privacySettings.filmingManual = value; privacySettings.save() }
                )
            )
            .accessibilityIdentifier("privacy_filming_manual")

            SettingsRowDivider()

            switchRow(
                title: AppStrings.filmingAutoTitle(l),
                subtitle: AppStrings.filmingAutoSubtitle(l),
                isOn: Binding(
                    get: { privacySettings.filmingAuto },
                    set: { value in privacySettings.filmingAuto = value; privacySettings.save() }
                )
            )
            .accessibilityIdentifier("privacy_filming_auto")
        }
    }

    // MARK: - Кто вас видит

    /// Три обещания о том, кто вас видит и находит, — рядом, потому что
    /// читаются только вместе: открыт ли профиль, видны ли поездки на общей
    /// карте и можно ли добавить вас в попутчики.
    private func audienceGroup(_ l: LanguageManager.Language) -> some View {
        // F2: переключатель профиля РАБОТАЕТ только после удачного /auth/me —
        // старый сервер молча отбрасывает незнакомые поля, и неогороженный
        // тумблер изображал бы успех там, где ошибаться нельзя. Строка при этом
        // ЕСТЬ всегда: исчезающий под пальцем переключатель читается багом, а
        // неактивный с причиной — честно.
        let profileUnavailable = auth.isPublicProfile == nil && !probing
        return SettingsGroup(
            title: AppStrings.privacyRowSub(l).sentenceCased(l),
            footnote: AppStrings.privacyFootnote(l)
        ) {
            switchRow(
                title: AppStrings.publicProfileTitle(l),
                subtitle: profileUnavailable
                    ? AppStrings.privacyProfileUnavailable(l)
                    : AppStrings.privacyPublicProfileSub(l),
                isOn: publicProfileBinding,
                isEnabled: auth.isPublicProfile != nil
            )
            .accessibilityIdentifier("settings_public_profile")

            SettingsRowDivider()

            // Сразу под профилем: из двух обещаний это более узкое — только
            // публичные поездки, концы обрезаны, — что и говорит подпись.
            switchRow(
                title: AppStrings.settingsPublicProfile(l),
                subtitle: AppStrings.publishOnGlobeSubtitle(l),
                isOn: Binding(
                    get: { settings.showOnPublicMap },
                    set: { setShowOnPublicMap($0) }
                )
            )
            .accessibilityIdentifier("settings_public_map")

            SettingsRowDivider()

            switchRow(
                title: AppStrings.settingsCompanionAdds(l),
                subtitle: AppStrings.privacyCompanionSub(l),
                isOn: Binding(
                    get: { notifications.companions },
                    set: { notifications.setCompanions($0) }
                ),
                isEnabled: notifications.isLoaded
            )
            .accessibilityIdentifier("settings_companion_adds")
        }
    }

    // MARK: - Что видно в профиле (0.6.3)

    /// Что именно видно внутри ОТКРЫТОГО профиля. Под «Кто вас видит»
    /// намеренно: та группа решает, виден ли профиль вообще, эта — что в нём
    /// видно, и порядок читается как сужение.
    private func visibilityGroup(_ l: LanguageManager.Language) -> some View {
        // Инертный переключатель без причины читается как баг в приложении, а
        // не как незавершённый деплой: причина встаёт первой строкой подписи.
        let footnote = auth.visibility == nil
            ? AppStrings.visibilityUnavailable(l) + "\n\n" + AppStrings.visibilityFootnote(l)
            : AppStrings.visibilityFootnote(l)
        return SettingsGroup(
            title: AppStrings.visibilityTitle(l),
            intro: AppStrings.visibilityIntro(l),
            footnote: footnote
        ) {
            ForEach(ProfileVisibilityBlock.allCases, id: \.self) { block in
                if block != ProfileVisibilityBlock.allCases.first {
                    SettingsRowDivider()
                }
                switchRow(
                    title: Self.title(for: block, l),
                    subtitle: Self.subtitle(for: block, l),
                    isOn: visibilityBinding(block),
                    isEnabled: auth.visibility != nil
                )
                .accessibilityIdentifier("settings_visibility_\(String(describing: block))")
            }

            // Значок PRO у имени. Только подписчику, и это не осторожность: без
            // подписки значок не рисуется нигде, и тумблер не менял бы ничего.
            // Витрина без платного не показывает его тем более.
            if PlusGate.allows(.avatarFrame, isPlus: plus.isPlus,
                               storefrontHidesPlus: plus.storefrontHidesPlus) == .open {
                SettingsRowDivider()

                switchRow(
                    title: AppStrings.privacyPlusBadgeTitle(l),
                    subtitle: AppStrings.privacyPlusBadgeSub(l),
                    isOn: Binding(
                        get: { settings.showPlusBadge },
                        set: { settings.setShowPlusBadge($0) }
                    )
                )
                .accessibilityIdentifier("settings_plus_badge")
            }

            SettingsRowDivider()

            // Единственный способ проверить тумблеры — посмотреть результат.
            // Превью ложится поверх этого экрана в том же стеке, и «назад»
            // возвращает сюда, к тумблерам.
            SettingsRow(
                title: AppStrings.visibilityPreviewLink(l),
                subtitle: AppStrings.visibilityPreviewSub(l),
                titleColor: AppTheme.accent,
                action: {
                    NotificationCenter.default.post(name: .openOwnProfilePreview, object: nil)
                }
            ) {
                SettingsRowChevron()
            }
            .accessibilityIdentifier("settings_visibility_preview")
        }
    }

    // MARK: - Статистика использования

    /// Локальное согласие: у гостя тоже, без аккаунта и без Cloud Sync.
    private func usageGroup(_ l: LanguageManager.Language) -> some View {
        SettingsGroup {
            switchRow(
                title: AppStrings.usageTitle(l),
                subtitle: AppStrings.usageDetail(l),
                isOn: Binding(
                    get: { usage.enabled },
                    set: { enabled in
                        usage.setEnabled(enabled, hadTrips: enabled &&
                            CoreDataTripRepository(persistenceController: .shared).fetchTripCount() > 0)
                    }
                )
            )
            .accessibilityIdentifier("settings_usage_analytics")
        }
    }

    // MARK: - Строка с переключателем

    private func switchRow(
        title: String,
        subtitle: String,
        isOn: Binding<Bool>,
        isEnabled: Bool = true
    ) -> some View {
        SettingsRow(
            title: title,
            subtitle: subtitle,
            isEnabled: isEnabled,
            stacksTrailingAtAccessibilitySize: false
        ) {
            SettingsSwitch(title: title, isOn: isOn, isEnabled: isEnabled)
        }
    }

    // MARK: - Writes

    /// Optimistic toggle with revert: flips immediately, sends the
    /// isPublic-only payload, snaps back (+ error haptic) on failure. Same
    /// contract as CloudSyncView's binding — both are views onto one server
    /// field, so they read the same `auth.isPublicProfile` and can't drift.
    private var publicProfileBinding: Binding<Bool> {
        Binding(
            get: { publicProfileDraft ?? auth.isPublicProfile ?? true },
            set: { newValue in
                publicProfileDraft = newValue
                Task {
                    let ok = await auth.setPublicProfile(newValue)
                    if !ok { Haptics.error() }
                    // Success → auth.isPublicProfile == newValue already;
                    // failure → dropping the draft reverts the toggle.
                    publicProfileDraft = nil
                }
            }
        )
    }

    // MARK: - Видимость блоков (0.6.3)

    /// Оптимистичный тумблер с откатом: сервер — источник истины, но ждать
    /// круговой ответ, чтобы переключатель сдвинулся, читается как залипание.
    private func visibilityBinding(_ block: ProfileVisibilityBlock) -> Binding<Bool> {
        Binding(
            get: { visibilityDrafts[block] ?? auth.visibility?.value(block) ?? true },
            set: { newValue in
                visibilityDrafts[block] = newValue
                // Поколение на блок: медленный ПРЕДЫДУЩИЙ запрос, вернувшись
                // после нового переключения, снимал бы чужой драфт — и тумблер
                // отскакивал бы к устаревшему значению под пальцем.
                visibilityGenerations[block, default: 0] += 1
                let generation = visibilityGenerations[block]
                Task {
                    let ok = await auth.setVisibility(block, newValue)
                    if !ok { Haptics.error() }
                    guard visibilityGenerations[block] == generation else { return }
                    visibilityDrafts[block] = nil
                }
            }
        )
    }

    private static func title(
        for block: ProfileVisibilityBlock, _ l: LanguageManager.Language
    ) -> String {
        switch block {
        case .counters: return AppStrings.visibilityCounters(l)
        case .stats: return AppStrings.visibilityStats(l)
        case .map: return AppStrings.visibilityMap(l)
        case .achievements: return AppStrings.visibilityAchievements(l)
        }
    }

    private static func subtitle(
        for block: ProfileVisibilityBlock, _ l: LanguageManager.Language
    ) -> String {
        switch block {
        case .counters: return AppStrings.visibilityCountersSub(l)
        case .stats: return AppStrings.visibilityStatsSub(l)
        case .map: return AppStrings.visibilityMapSub(l)
        case .achievements: return AppStrings.visibilityAchievementsSub(l)
        }
    }

    /// Mutate-then-sync with a guard on unchanged values so redundant server
    /// syncs never fire.
    private func setShowOnPublicMap(_ value: Bool) {
        guard settings.showOnPublicMap != value else { return }
        settings.showOnPublicMap = value
        Task { await auth.syncProfileToServer(refreshFeedAfter: false) }
    }
}

private enum PrivacyEdgeOption: CaseIterable, Hashable {
    case none
    case twoHundred
    case fiveHundred
    case oneThousand

    init(edgeMetres: Int?) {
        switch edgeMetres {
        case 200: self = .twoHundred
        case 500: self = .fiveHundred
        case 1000: self = .oneThousand
        default: self = .none
        }
    }

    var metres: Int { self == .none ? 0 : self == .twoHundred ? 200 : self == .fiveHundred ? 500 : 1000 }
    func badge(unit: DistanceUnit, language: LanguageManager.Language) -> String {
        metres == 0 ? "—" : Measure.radius(metres: Double(metres), unit: unit, lang: language)
    }

    func label(_ language: LanguageManager.Language) -> String {
        switch self {
        case .none: AppStrings.privacyEdgeNever(language)
        case .twoHundred: AppStrings.privacyEdge200(language)
        case .fiveHundred: AppStrings.privacyEdge500(language)
        case .oneThousand: AppStrings.privacyEdge1000(language)
        }
    }
}
