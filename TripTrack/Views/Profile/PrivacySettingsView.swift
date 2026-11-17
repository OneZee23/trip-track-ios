import SwiftUI

/// «Приватность» — who can see you, one level down from Настройки.
///
/// The three switches used to be the first thing the settings sheet showed:
/// «Публичный профиль», «Поездки на глобальной карте» and «Добавление в
/// попутчики», each with a «?» bubble, stacked above everything a person opens
/// Настройки for. They are decided once and then left alone for months, and
/// three switches in a row read as a form to fill in rather than as an answer
/// to a question. Re-homed behind one row, the way «Единицы и формат» was.
///
/// The subtitle replaces the «?»: with the whole screen to itself each switch
/// can simply say what it does, instead of hiding it behind a bubble that has
/// to be tapped, read, and dismissed. `settingsHint*` copy stays in AppStrings
/// — CloudSyncView still draws its own copy of the profile toggle.
///
/// Presented as a sheet FROM the settings sheet, exactly like
/// `AppPreferencesView` — see that file for why a push is not an option here.
struct PrivacySettingsView: View {
    /// Owned by `ProfileSettingsSheet` and passed in: the companion switch and
    /// the «Уведомления» master are two views onto ONE server payload, and two
    /// loaders would each write all five flags over each other's changes.
    @ObservedObject var notifications: NotificationSwitches

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.dismiss) private var dismiss

    @ObservedObject private var settings = SettingsManager.shared
    @ObservedObject private var auth = AuthService.shared
    @ObservedObject private var plus = PlusAccess.shared
    @ObservedObject private var usage = ProductAnalytics.shared

    /// Optimistic value for «Публичный профиль» while the server write is in
    /// flight; nil = mirror `auth.isPublicProfile`.
    @State private var publicProfileDraft: Bool?
    /// True while /auth/me is in flight — the row draws inert rather than
    /// absent for that moment. See the F2 note on the row itself.
    @State private var visibilityDrafts: [ProfileVisibilityBlock: Bool] = [:]
    @State private var visibilityGenerations: [ProfileVisibilityBlock: Int] = [:]
    @State private var probing = false
    @State private var privacySettings = PrivacySettings.load()
    @State private var showEdgePicker = false
    @State private var showHomeSettings = false

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let l = lang.language

        VStack(spacing: 0) {
            navRow(l)

            ScrollView {
                // 12 между карточками: с `spacing: 0` карточка «Режим съёмки»
                // упиралась в «Публичный профиль», а подпись — в карточку
                // «Помогать улучшать».
                VStack(spacing: 12) {
                    localPrivacyCard(c, l)
                    if auth.isSignedIn {
                        VStack(spacing: 0) {
                            card(c, l)
                            footnote(c, l)
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Toggle(AppStrings.usageTitle(l), isOn: Binding(
                            get: { usage.enabled },
                            set: { enabled in
                                usage.setEnabled(enabled, hadTrips: enabled &&
                                    CoreDataTripRepository(persistenceController: .shared).fetchTripCount() > 0)
                            }
                        ))
                        .font(.inter(14.5, weight: .semibold))
                        .tint(AppTheme.accent)
                        .accessibilityIdentifier("settings_usage_analytics")
                        Text(AppStrings.usageDetail(l))
                            .font(.inter(12))
                            .foregroundStyle(c.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .surfaceCard(cornerRadius: 16)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .background(c.bg)
        // Полная высота сразу. Экран давно не «три переключателя»: места, начало
        // и конец, режим съёмки, публичный профиль и счётчики в половину не
        // помещаются, а с iOS 26 половинный лист висит над нижним краем, и
        // сквозь зазор читалась подпись OpenStreetMap из «Настроек».
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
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
            // The one caller of /auth/me on this path. Before this screen
            // existed the switch was drawn only if some OTHER screen had
            // already asked (F2), so it materialised in the settings card on
            // the way back from «Аккаунт и синхронизация».
            guard auth.isSignedIn else { return }
            probing = true
            await auth.refreshMe()
            probing = false
        }
    }

    // MARK: - Chrome

    private func navRow(_ l: LanguageManager.Language) -> some View {
        HStack(alignment: .center) {
            Text(AppStrings.privacyTitle(l))
                .font(.inter(22, weight: .bold))
                .foregroundStyle(AppTheme.colors(for: scheme).text)
                .lineLimit(1)

            Spacer(minLength: 8)

            Button {
                Haptics.tap()
                dismiss()
            } label: {
                SheetCloseCircle()
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppStrings.closeSheet(l))
            .accessibilityIdentifier("privacy_close")
        }
        .padding(.horizontal, 18)
        // The grabber UIKit draws over the sheet's top edge lands on the first
        // ~10pt, so the row starts below it.
        .padding(.top, 18)
        .padding(.bottom, 12)
    }

    // MARK: - Card

    private func localPrivacyCard(_ c: AppTheme.Colors, _ l: LanguageManager.Language) -> some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                ProfileSectionLabel(text: AppStrings.privacyPlacesSection(l))
                Button {
                    Haptics.tap()
                    showHomeSettings = true
                } label: {
                    HStack {
                        Text(AppStrings.homeSheetTitle(l)).font(.inter(14, weight: .semibold)).foregroundStyle(c.text)
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundStyle(c.textTertiary)
                    }.contentShape(Rectangle())
                }
                .buttonStyle(PressableCardStyle())
                .accessibilityIdentifier("privacy_home_row")
                rowDivider(c)
                Button {
                    Haptics.tap()
                    showEdgePicker = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(AppStrings.privacyEdgesTitle(l))
                                .font(.inter(14, weight: .semibold))
                                .foregroundStyle(c.text)
                            Text(edgeValue(l))
                                .font(.inter(12))
                                .foregroundStyle(c.textSecondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(c.textTertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableCardStyle())
                .accessibilityIdentifier("privacy_trip_edges")
                Text(AppStrings.hiddenPrivacyIntro(l))
                    .font(.inter(11.5))
                    .foregroundStyle(c.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)

            rowDivider(c)

            VStack(alignment: .leading, spacing: 0) {
                ProfileSectionLabel(text: AppStrings.filmingTitle(l))
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 8)
                PrivacyToggleRow(
                    icon: "record.circle",
                    tint: AppTheme.red,
                    title: AppStrings.filmingTitle(l),
                    subtitle: AppStrings.filmingSubtitle(l),
                    isOn: Binding(
                        get: { privacySettings.filmingManual },
                        set: { value in privacySettings.filmingManual = value; privacySettings.save() }
                    )
                )
                .accessibilityIdentifier("privacy_filming_manual")
                rowDivider(c)
                PrivacyToggleRow(
                    icon: "dot.radiowaves.left.and.right",
                    tint: AppTheme.blue,
                    title: AppStrings.filmingAutoTitle(l),
                    subtitle: AppStrings.filmingAutoSubtitle(l),
                    isOn: Binding(
                        get: { privacySettings.filmingAuto },
                        set: { value in privacySettings.filmingAuto = value; privacySettings.save() }
                    )
                )
                .accessibilityIdentifier("privacy_filming_auto")
                Text(AppStrings.hiddenPrivacyModeFootnote(l))
                    .font(.inter(11.5))
                    .foregroundStyle(c.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 14)
            }
        }
        .surfaceCard(cornerRadius: 16)
    }

    private func edgeValue(_ l: LanguageManager.Language) -> String {
        // «Не скрывать» сохраняется нулём (вопрос, онбординг и этот же экран
        // пишут 0), и «0 м» здесь читалось бы как настройка, а не её отсутствие.
        guard let metres = privacySettings.edgeMetres, metres > 0 else { return AppStrings.privacyEdgeNever(l) }
        return Measure.radius(metres: Double(metres), unit: distanceUnit, lang: l)
    }

    private func card(_ c: AppTheme.Colors, _ l: LanguageManager.Language) -> some View {
        VStack(spacing: 0) {
            // F2 gating, same as CloudSyncView's copy of this toggle: OPERABLE
            // only after a successful /auth/me. An old server silently drops
            // unknown profile-update fields, so an ungated switch would
            // fake-succeed on the one thing nobody may be wrong about.
            //
            // The row's PRESENCE keys off being signed in, not off the answer.
            // It used to key off `isPublicProfile != nil || probing`, which
            // holds while the request is in flight and stops holding the
            // moment it fails — so on a bad connection the switch appeared,
            // sat there for a second, and vanished under the user's finger.
            // A row that disappears reads as a bug in the app, not as a
            // failed request; inert-with-a-reason is the honest version.
            if auth.isSignedIn {
                PrivacyToggleRow(
                    icon: "globe",
                    tint: AppTheme.accent,
                    title: AppStrings.publicProfileTitle(l),
                    subtitle: AppStrings.privacyPublicProfileSub(l),
                    isOn: publicProfileBinding,
                    isEnabled: auth.isPublicProfile != nil
                )
                .accessibilityIdentifier("settings_public_profile")

                // Inert and unexplained is the other half of the old bug: the
                // switch looked broken rather than unanswered. Only shown once
                // the request has actually come back empty-handed.
                if auth.isPublicProfile == nil && !probing {
                    Text(AppStrings.privacyProfileUnavailable(l))
                        .font(.inter(12))
                        .foregroundStyle(c.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                }

                rowDivider(c)
            }

            // Directly under the profile switch, and never anywhere else: two
            // promises about who can see you are only readable next to each
            // other. This one is the narrower of the two — public trips only,
            // route ends trimmed — which is exactly what its subtitle says.
            PrivacyToggleRow(
                icon: "map.fill",
                tint: AppTheme.blue,
                title: AppStrings.settingsPublicProfile(l),
                subtitle: AppStrings.publishOnGlobeSubtitle(l),
                isOn: Binding(
                    get: { settings.showOnPublicMap },
                    set: { setShowOnPublicMap($0) }
                )
            )
            .accessibilityIdentifier("settings_public_map")

            rowDivider(c)

            // Кто что видит внутри ОТКРЫТОГО профиля (0.6.3). Стоят под
            // «Публичным профилем» намеренно: тот решает, виден ли профиль
            // вообще, эти — что именно в нём видно, и порядок читается как
            // сужение, а не как второй независимый список.
            if auth.isSignedIn {
                // Заголовок и вступление: четыре тумблера, приехавшие без
                // объяснения в общий список приватности, читаются как ещё
                // четыре независимых переключателя, а не как одна ось «что
                // видно внутри открытого профиля».
                VStack(alignment: .leading, spacing: 4) {
                    ProfileSectionLabel(text: AppStrings.visibilityTitle(l))
                    Text(AppStrings.visibilityIntro(l))
                        .font(.inter(11.5))
                        .foregroundStyle(c.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)

                ForEach(ProfileVisibilityBlock.allCases, id: \.self) { block in
                    PrivacyToggleRow(
                        icon: Self.icon(for: block),
                        tint: Self.tint(for: block),
                        title: Self.title(for: block, l),
                        subtitle: Self.subtitle(for: block, l),
                        isOn: visibilityBinding(block),
                        isEnabled: auth.visibility != nil
                    )
                    .accessibilityIdentifier("settings_visibility_\(String(describing: block))")

                    rowDivider(c)
                }

                if auth.visibility == nil {
                    // Инертный переключатель без причины читается как баг в
                    // приложении, а не как незавершённый деплой.
                    Text(AppStrings.visibilityUnavailable(l))
                        .font(.inter(12))
                        .foregroundStyle(c.textTertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                }

                Text(AppStrings.visibilityFootnote(l))
                    .font(.inter(11))
                    .foregroundStyle(c.textTertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)

                rowDivider(c)

                // Единственный способ проверить тумблеры — посмотреть
                // результат. Экран превью уже существует (он же чужой профиль
                // с isOwnProfile), и с 0.6.3 он честно скрывает выключенные
                // блоки, так что это действительно проверка, а не витрина.
                Button {
                    dismiss()
                    NotificationCenter.default.post(
                        name: .openOwnProfilePreview, object: nil)
                } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(AppStrings.visibilityPreviewLink(l))
                                .font(.inter(13.5, weight: .semibold))
                                .foregroundStyle(AppTheme.accent)
                            Text(AppStrings.visibilityPreviewSub(l))
                                .font(.inter(11.5))
                                .foregroundStyle(c.textTertiary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(AppTheme.accent)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings_visibility_preview")

                rowDivider(c)
            }

            // Значок «Плюс» у имени. Показывается ТОЛЬКО подписчику, и это
            // не гейт из осторожности: без подписки значок не рисуется
            // нигде, и тумблер не менял бы ничего — а переключатель, который
            // ничего не делает, хуже отсутствующего (то же правило, по
            // которому кнопка «Отрезок до…» не показывается на потолке).
            // Витрина без платного не показывает его тем более.
            if PlusGate.allows(.avatarFrame, isPlus: plus.isPlus,
                               storefrontHidesPlus: plus.storefrontHidesPlus) == .open {
                PrivacyToggleRow(
                    icon: "plus.diamond.fill",
                    tint: AppTheme.accent,
                    title: AppStrings.privacyPlusBadgeTitle(l),
                    subtitle: AppStrings.privacyPlusBadgeSub(l),
                    isOn: Binding(
                        get: { settings.showPlusBadge },
                        set: { settings.setShowPlusBadge($0) }
                    )
                )
                .accessibilityIdentifier("settings_plus_badge")

                rowDivider(c)
            }

            PrivacyToggleRow(
                icon: "person.2.fill",
                tint: AppTheme.purple,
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
        .surfaceCard(cornerRadius: 16)
    }

    private func rowDivider(_ c: AppTheme.Colors) -> some View {
        Rectangle()
            .fill(c.borderBright)
            // Indented to the label, not to the card edge: a full-bleed rule
            // between rows that each carry an icon disc cuts the discs into a
            // column of their own.
            .frame(height: 1)
            .padding(.leading, 56)
    }

    private func footnote(_ c: AppTheme.Colors, _ l: LanguageManager.Language) -> some View {
        Text(AppStrings.privacyFootnote(l))
            .font(.inter(11.5))
            .foregroundStyle(c.textTertiary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 10)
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

    private static func icon(for block: ProfileVisibilityBlock) -> String {
        switch block {
        case .counters: return "number"
        case .stats: return "chart.bar.fill"
        case .map: return "map.fill"
        case .achievements: return "rosette"
        }
    }

    private static func tint(for block: ProfileVisibilityBlock) -> Color {
        switch block {
        case .counters: return AppTheme.blue
        case .stats: return AppTheme.accent
        case .map: return AppTheme.green
        case .achievements: return AppTheme.yellow
        }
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

// MARK: - Row

/// Icon disc, title, one line of what the switch does, switch. The settings
/// sheet's `SettingsToggleRow` has a «?» bubble instead of the subtitle and an
/// accent disc for every row; here each row gets its own tint, because three
/// identical orange discs in a card of three rows is a pattern, not a list.
private struct PrivacyToggleRow: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String
    let isOn: Binding<Bool>
    /// False while the server value is still loading — the switch renders
    /// dimmed rather than inviting a tap that would save a guess.
    var isEnabled: Bool = true

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let c = AppTheme.colors(for: scheme)

        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(tint.opacity(0.12))
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(tint)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.inter(14.5, weight: .semibold))
                    .foregroundStyle(c.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text(subtitle)
                    .font(.inter(11.5))
                    .foregroundStyle(c.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }

            Spacer(minLength: 8)

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(AppTheme.accent)
                // Canon's switch is 46×28 — the system's 51×31 at 0.9.
                // `scaleEffect` is a geometry effect and does not shrink
                // layout, so the frame states the drawn size and the 44pt
                // target is grown with padding and pulled back out again.
                .scaleEffect(0.9)
                .frame(width: 46, height: 28)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
                .padding(.vertical, -8)
                .disabled(!isEnabled)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .opacity(isEnabled ? 1 : 0.55)
        .animation(.easeOut(duration: 0.2), value: isEnabled)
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
