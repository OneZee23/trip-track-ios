import SwiftUI

/// «Единицы и формат» — the once-per-install half of the settings sheet, one
/// level down.
///
/// «Единицы» and «Средняя скорость» are both set once and then never touched
/// again, and while they sat in the root card they cost two of the six rows a
/// user reads every time they open Настройки. They are not deleted and not
/// merged into someone else's picker — they are re-homed behind one row that
/// says what is inside it and shows the current unit on its right edge, so the
/// answer to «в чём считает?» is still readable without opening anything.
///
/// Built for more than the two rows it has: date format and 12/24h land here
/// when they exist, which is why this is a screen with a card rather than a
/// third picker sheet.
///
/// С 0.9.6 — страница стека «Я» (`MeDest.settingsPage(.appPreferences)`), как
/// сами «Настройки», и собрана их строками (`SettingsRows.swift`): без плиток,
/// название 16, значение справа.
struct AppPreferencesView: View {
    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme

    @ObservedObject private var settings = SettingsManager.shared

    /// Не `@Environment`, а сам писатель: этот экран и есть тот, кто меняет
    /// единицу, а лист поверх листа своего окружения не наследует — строка
    /// показала бы прежнюю единицу до закрытия экрана.
    @ObservedObject private var units = UnitsManager.shared
    @ObservedObject private var plus = PlusAccess.shared

    @State private var showUnitsPicker = false
    @State private var showAvgSpeedPicker = false
    /// Открытая витрина оформления. С 0.8.4 цвет линии выбирают в ней, а не
    /// в домашнем пикере со списком: у витрины есть превью на СВОЁМ маршруте,
    /// и премиальный цвет в ней примеряется, а не запирается.
    @State private var showcase: ProShowcaseKind?
    /// Выбор живёт в `UserDefaults`, а не в `SettingsManager`: он локальный и
    /// не синкается вовсе (спека §2). Зеркалится в `@State`, чтобы строка и
    /// пикер перерисовывались сразу после выбора.
    @State private var routeLine: RouteLineStyle = RouteLineStyle.stored

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        let l = lang.language

        ScrollView {
            card(l)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, CustomTabBar.clearanceAboveSafeArea)
        }
        .scrollIndicators(.hidden)
        .background(c.bg)
        .toolbar(.hidden, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) {
            CustomNavBar(title: AppStrings.settingsAppPrefs(l))
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("app_prefs_screen")
        .sheet(isPresented: $showUnitsPicker) {
            unitsPicker(l)
        }
        .sheet(isPresented: $showAvgSpeedPicker) {
            avgSpeedPicker(l)
        }
        .proShowcase($showcase)
        .task {
            // Зеркало «Плюс активен» для тех, кто спрашивает цвет линии вне
            // главного актёра (жилка «Атласа», рендерер маршрута). Пишется
            // отсюда и с карт — см. `RouteLineStyle.plusMirrorKey`.
            RouteLineStyle.rememberPlus(plus.isPlus)
            routeLine = RouteLineStyle.stored
        }
    }

    // MARK: - Card

    /// «км» / «миль» справа в строке — короткая подпись ТЕКУЩЕЙ единицы.
    private func unitRowValue(_ l: LanguageManager.Language) -> String {
        AppStrings.unitDistanceShort(l, unit: units.distance, value: 100, fractionDigits: 0)
    }

    /// Подпись под карточкой — та же, что закрывает `SettingsOptionPicker`:
    /// строка и лист, который она открывает, говорят одним голосом.
    private func card(_ l: LanguageManager.Language) -> some View {
        SettingsGroup(footnote: AppStrings.appPrefsFootnote(l)) {
            SettingsRow(
                title: AppStrings.settingsUnits(l),
                action: { showUnitsPicker = true }
            ) {
                SettingsValueText(text: unitRowValue(l))
            }
            .accessibilityIdentifier("settings_units")

            SettingsRowDivider()

            SettingsRow(
                title: AppStrings.settingsAvgSpeed(l),
                action: { showAvgSpeedPicker = true }
            ) {
                SettingsValueText(text: settings.avgSpeedMode == .overall
                                  ? AppStrings.avgSpeedOverall(l)
                                  : AppStrings.avgSpeedMoving(l))
            }
            .accessibilityIdentifier("settings_avg_speed")

            // Цвет линии маршрута — косметика PRO. В витрине без платного
            // строки нет вовсе (`PlusGate` → `.hidden`).
            if routeLineAccess != .hidden {
                SettingsRowDivider()

                // Строка ведёт в ВИТРИНУ при любом состоянии подписки
                // (принцип 0.8.4 §1.4: «витрины не выбрасывают на пейвол»):
                // премиальный цвет сначала примеряется на своём маршруте, и
                // только кнопка внизу витрины предлагает купить.
                SettingsRow(
                    title: AppStrings.settingsRouteLine(l),
                    action: { showcase = .routeLine }
                ) {
                    HStack(spacing: 6) {
                        if routeLineAccess == .locked {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(AppTheme.colors(for: scheme).textTertiary)
                                .accessibilityHidden(true)
                        }
                        SettingsValueText(text: routeLineRowValue(l))
                    }
                }
                .accessibilityIdentifier("settings_route_line")
            }
        }
    }

    // MARK: - Pickers (Figma 1685:119)

    private func unitsPicker(_ l: LanguageManager.Language) -> some View {
        SettingsOptionPicker(
            title: AppStrings.settingsUnits(l),
            options: DistanceUnit.allCases,
            selection: units.distance,
            footnote: AppStrings.unitsPickerFootnote(l),
            // The SYMBOL, not the word: the row's value answers «миль» in RU,
            // and four glyphs do not fit a 32pt badge. The row's own value
            // below still uses the localized word, as canon draws it.
            badge: { AppStrings.unitDistanceBadge(l, unit: $0) },
            label: { $0.labelFull(l) },
            // Через `SettingsManager`, а не голым присваиванием `@AppStorage`:
            // выбор обязан доехать до `UserSettingsEntity`, иначе он не уедет с
            // телефона (та же ошибка, что была у `selectedVehicleId`).
            onSelect: { settings.setDistanceUnit($0) },
            accessibilityPrefix: "settings_units"
        )
    }

    // MARK: - Линия маршрута (0.8.0)

    private var routeLineAccess: PlusAccessLevel {
        PlusGate.allows(.routeLineStyle,
                        isPlus: plus.isPlus, storefrontHidesPlus: plus.storefrontHidesPlus)
    }

    /// Что РИСУЕТСЯ сейчас, а не что выбрано: без подписки строка обязана
    /// говорить «градиент скорости», потому что именно он и на карте.
    private func routeLineRowValue(_ l: LanguageManager.Language) -> String {
        let effective = routeLine.effective(isPlus: plus.isPlus)
        return effective == .speed ? AppStrings.routeLineSpeedGradient(l) : effective.displayName
    }


    /// Canon draws no picker for this row because canon draws no row — the
    /// setting is ours (see the card of this screen). It gets the same sheet as
    /// the three that are drawn, because it is the same KIND of thing: a choice
    /// between named alternatives, not a question with an answer and a cancel.
    /// It spent a while as a confirm dialog, which put an orange «Overall»
    /// button and a «Cancel» under a title — a modal asking permission to
    /// change a preference.
    private func avgSpeedPicker(_ l: LanguageManager.Language) -> some View {
        SettingsOptionPicker(
            title: AppStrings.avgSpeedModeTitle(l),
            options: [AvgSpeedMode.overall, .moving],
            selection: settings.avgSpeedMode,
            footnote: AppStrings.avgSpeedPickerFootnote(l),
            // What each one MEASURES: a clock over the whole trip, a car only
            // while it moved.
            badge: { $0 == .overall ? "clock.fill" : "car.fill" },
            badgeIsSymbol: true,
            label: { $0 == .overall ? AppStrings.avgSpeedOverall(l) : AppStrings.avgSpeedMoving(l) },
            onSelect: { settings.avgSpeedMode = $0 },
            accessibilityPrefix: "settings_avg_speed"
        )
    }
}
