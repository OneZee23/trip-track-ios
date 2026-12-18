import SwiftUI

// Секции «Гараж · PRO · Достижения · Клубы» на «Я» — отдельными типами, а не
// функциями `ProfileView` с `some View`.
//
// Причина — вылет, а не вкус (17 ноября 2026). Тип раздела собирался из
// цепочки непрозрачных типов (`garageSection` → `garageVehiclesCard` →
// `garageVehicleRow` …), и в отладочной сборке из Xcode 27.2 на iOS 27 разбор
// этой цепочки в рантайме (`__swift_instantiateConcreteTypeFromMangledNameV2`)
// переполнял стек главного потока: «Я» закрывало приложение сразу. Номинальный
// тип рвёт цепочку: его тело разбирается отдельно и неглубоко. Новую секцию
// на «Я» заводи так же, отдельной структурой.

/// Строка-раскрывашка «Гараж · PRO · Достижения · Клубы».
struct ProfileSectionsToggle: View {
    let title: String
    @Binding var isExpanded: Bool

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let c = AppTheme.colors(for: scheme)
        Button {
            Haptics.tap()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                isExpanded.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                Text(title)
                    .font(.interScaled(14, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(c.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down")
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(c.textSecondary)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .background(c.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableCardStyle())
        .padding(.horizontal, 16)
        .accessibilityIdentifier("profile_sections_toggle")
        .accessibilityValue(isExpanded
            ? AppStrings.historySectionsExpanded(lang.language)
            : AppStrings.historySectionsCollapsed(lang.language))
    }
}

/// Раздел «Гараж» на «Я».
struct ProfileGarageSection: View {
    let onOpenGarage: () -> Void

    @EnvironmentObject private var lang: LanguageManager
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit
    @ObservedObject private var settings = SettingsManager.shared

    var body: some View {
        section(AppTheme.colors(for: scheme))
    }

    /// The Гараж used to be a row at the foot of the settings sheet — behind a
    /// gear, under a card of switches, four scrolls down. It is not a setting:
    /// it is a place with things in it that people open for pleasure, and it
    /// belongs on the screen about them.
    ///
    /// The section shows what the garage HAS (so the row is worth a look even
    /// when nobody taps it) and every tap lands on `GarageView` — the list,
    /// from the top. Deep-linking straight into one vehicle would need a new
    /// parameter on a screen this view does not own, and a push fired on a
    /// sheet's first frame is the kind of thing that lands on an empty stack.
    @ViewBuilder
    private func section(_ c: AppTheme.Colors) -> some View {
        let l = lang.language

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                ProfileSectionLabel(text: AppStrings.garage(l))

                Spacer(minLength: 8)

                Button {
                    Haptics.tap()
                    onOpenGarage()
                } label: {
                    HStack(spacing: 5) {
                        // NOT «3 машины»: the app has no countable noun for
                        // transport (its own cap reads «5 единиц транспорта»),
                        // and pluralising it would lie about a moped.
                        Text(AppStrings.garageAllVehicles(l))
                            .font(.inter(13, weight: .semibold))

                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(c.textSecondary)
                    // The text is ~16pt tall; the target has to be 44. Grown
                    // with a frame and pulled back out of layout by the same
                    // amount, so the header keeps canon's 4/8 rhythm.
                    .frame(height: 44)
                    .contentShape(Rectangle())
                    .padding(.vertical, -14)
                }
                .buttonStyle(.plain)
                // Kept verbatim from the settings row this replaces — the row
                // moved, so its identifier moved with it.
                .accessibilityIdentifier("settings_garage")
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 8)

            Group {
                if settings.recordableVehicles.isEmpty {
                    garageEmptyCard(c, l)
                } else {
                    garageVehiclesCard(c, l)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.bottom, 12)
    }

    /// ONE row: the vehicle currently selected as the main one.
    ///
    /// It listed all of them at first — five is the app's cap, so the card
    /// «could never run long» — but five rows is ~330pt of transport standing
    /// between the profile and История, which is the section people actually
    /// come back for. The rest are one tap away behind «Весь транспорт ›», and
    /// the header is where that promise belongs.
    @ViewBuilder
    private func garageVehiclesCard(_ c: AppTheme.Colors, _ l: LanguageManager.Language) -> some View {
        // No explicit selection (a garage filled before the picker existed, or
        // a deleted main) falls back to the first vehicle — the same fallback
        // the rest of the app reads `selectedVehicleId` with, so the ✓ here
        // can't disagree with the one inside the Гараж.
        if let main = settings.vehicles.first(where: { $0.id == settings.selectedVehicleId })
            ?? settings.recordableVehicles.first {
            garageVehicleRow(main, isMain: true, c: c, l: l)
                .surfaceCard(cornerRadius: 16)
                .accessibilityIdentifier("profile_garage_card")
        }
    }

    private func garageVehicleRow(
        _ vehicle: Vehicle,
        isMain: Bool,
        c: AppTheme.Colors,
        l: LanguageManager.Language
    ) -> some View {
        Button {
            Haptics.tap()
            onOpenGarage()
        } label: {
            HStack(spacing: 12) {
                // Силуэт, а не фотография. Фотография здесь пробовалась и
                // дважды ломала строку: снимок в маленькой плитке не имеет
                // своего размера и растягивал её до настоящих пропорций кадра.
                // Превью — это упоминание машины, а не показ; фотографии живут
                // в самом гараже, куда эта строка и ведёт.
                VehicleSpritePlate(
                    assetName: vehicle.avatarImageName,
                    fallbackEmoji: vehicle.isPixelAvatar ? nil : vehicle.avatarEmoji,
                    plateSize: 44,
                    uniformHeight: true,
                    cornerRadius: 10
                )

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(vehicle.name.isEmpty ? AppStrings.unnamedVehicle(l) : vehicle.name)
                            .font(.inter(14.5, weight: .bold))
                            .foregroundStyle(c.text)
                            .lineLimit(1)
                            .truncationMode(.tail)

                        // The owner's only cue that others cannot see this one
                        // — same lock the Гараж card wears, same reason.
                        if !vehicle.visibleToOthers {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(c.textTertiary)
                                .accessibilityLabel(AppStrings.vehicleHiddenFromOthers(l))
                        }

                        if isMain {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(AppTheme.accent)
                                .accessibilityLabel(AppStrings.vehicleMainLabel(l))
                        }
                    }

                    // Единица приборки ЭТОЙ машины — как на карточке гаража и
                    // в пикере: один одометр, один ответ во всех четырёх
                    // местах, где он показан.
                    Text(Measure.odometer(km: vehicle.displayOdometerKm,
                                          unit: vehicle.dashboardUnit(app: distanceUnit),
                                          lang: l))
                        .font(.inter(11.5, weight: .medium))
                        .foregroundStyle(c.textTertiary)
                        .lineLimit(1)
                }

                Spacer(minLength: 8)

                VehicleLevelPill(level: vehicle.level, size: 9)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Nothing in the garage yet: one row that says what a vehicle is FOR here
    /// (it levels up with you), because «Гараж пуст» on its own is a dead end.
    private func garageEmptyCard(_ c: AppTheme.Colors, _ l: LanguageManager.Language) -> some View {
        Button {
            Haptics.tap()
            onOpenGarage()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(AppTheme.accentBg)
                        .frame(width: 44, height: 44)
                    Image(systemName: "car.2.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(AppTheme.accent)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(AppStrings.garageEmptyTitle(l))
                        .font(.inter(14.5, weight: .bold))
                        .foregroundStyle(c.text)
                        .lineLimit(1)
                    Text(AppStrings.garageEmptyBody(l))
                        .font(.inter(11.5))
                        .foregroundStyle(c.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(c.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .surfaceCard(cornerRadius: 16)
        .accessibilityIdentifier("profile_garage_empty")
    }
}

/// Раздел «Подписка» — под гаражом, над клубами.
///
/// Строка ПРОПАДАЕТ целиком на витрине, которая платного не продаёт
/// (`ProStatus.hiddenStorefront` → `showsRow == false`), а не
/// показывается серой: спека §1 требует, чтобы платного не было ВИДНО, а
/// не только чтобы оно не покупалось. Уже купивший видит строку и там —
/// статус разбирает право ПЕРВЫМ, как `PlusGate`.
///
/// Чаевые сюда БОЛЬШЕ НЕ ВХОДЯТ: с 0.8.4 они одной приглушённой строкой
/// в самом низу «Я». Соседство с тарифом намекало, что за них что-то
/// открывается, — а за ними не открывается ничего, и это единственное,
/// что они обещают.
struct ProfilePlusSection: View {
    let status: ProStatus
    @Binding var showPaywall: Bool
    @Binding var showProManage: Bool
    @Binding var afterProManage: ProManageSheet.Destination?
    let onProManageDismissed: () -> Void

    @EnvironmentObject private var lang: LanguageManager

    var body: some View {
        // ОДИН ответ на «видно ли платное» — статус, а не второй гейт рядом.
        // Дата окончания берётся `displayExpiry`: при `.expired` Apple живую
        // уже не отдаёт, и показывать надо запомненную.
        VStack(alignment: .leading, spacing: 10) {
            if status.showsRow {
                // Заголовок раздела появился в 0.8.4 вместе со статусами: до
                // этого строка висела без имени, а теперь их в разделе две —
                // подписка и чаевые, и это разные сделки.
                ProfileSectionLabel(text: AppStrings.meProSection(lang.language))
                PlusRow(status: status,
                        onOpenPaywall: { showPaywall = true },
                        onOpenManage: { showProManage = true })
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        // Оба листа висят ЗДЕСЬ, а не в цепочке `stage`: `ProfileView.body`
        // уже один раз упёрся в предел вывода типов SwiftUI на ОДНОМ
        // добавленном модификаторе (см. «Ловушки» в CLAUDE.md), и запас на
        // этом файле тратить незачем. Это презентации, а не накладки, —
        // правило «диалог вешать в корне экрана» их не касается.
        .sheet(isPresented: $showPaywall) {
            PlusPaywallSheet().environmentObject(lang)
        }
        .sheet(isPresented: $showProManage, onDismiss: onProManageDismissed) {
            ProManageSheet(status: status) { afterProManage = $0 }
                .environmentObject(lang)
        }
    }
}

/// Раздел «Клубы» на «Я».
struct ProfileClubsSection: View {
    let onOpenClubs: () -> Void

    @EnvironmentObject private var lang: LanguageManager

    /// «Клубы — скоро» (0.6.8): под гаражом, над историей — там же, где и
    /// гараж, и по той же причине: под бесконечным списком никто не скроллит.
    /// Свой заголовок — решение владельца после QA: без него строка читалась
    /// второй карточкой раздела «Гараж».
    var body: some View {
        let l = lang.language
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                ProfileSectionLabel(text: AppStrings.clubsTitle(l))
                Spacer(minLength: 8)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 8)

            ProfileClubsRow { onOpenClubs() }
                .padding(.horizontal, 16)
        }
        .padding(.bottom, 12)
    }
}
