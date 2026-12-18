import SwiftUI
import MapKit
import OSLog

private let journeyDetailLog = Logger(subsystem: "com.triptrack", category: "journey")

/// Экран путешествия: карта всех плеч, итог четырьмя числами, лента по дням.
///
/// Живёт по `id`, а не по значению `Journey`: правка дат из листа меняет запись
/// в базе, и экран, державший копию, показывал бы прежнее окно с прежними
/// плечами. Пропало путешествие (удалили здесь же или синком) — экран
/// закрывается сам: пустая шапка без единого способа уйти уже была в гараже.
///
/// Тело разрезано на методы с первой строки, а не когда компилятор начнёт
/// падать по таймауту: `TripDetailView` этот предел уже нашёл.
struct JourneyDetailView: View {
    @ObservedObject private var filmingMode = FilmingModeManager.shared
    /// Своё путешествие живёт по `id` (см. заголовок файла). Чужое (S6)
    /// приезжает ЦЕЛИКОМ в `social` — второго запроса «дай мне путешествие
    /// такого-то по id» на клиенте нет, DTO с шапкой и плечами уже несёт всё,
    /// что нужно экрану.
    private let ownJourneyId: UUID?
    private let social: SocialJourneyResponse?
    /// Путь навигации чужого профиля — только для режима `social`: тап по
    /// автору и по плечу толкает в него, как у `TripDetailView`. У своего
    /// путешествия своя навигация (`openTripId`), и `pushPath` остаётся `nil`.
    var pushPath: Binding<[ProfilePreviewDest]>?

    init(journeyId: UUID) {
        self.ownJourneyId = journeyId
        self.social = nil
        self.pushPath = nil
    }

    /// Чужое путешествие (0.6.8, S6): значения с сервера, в базу не пишутся и
    /// из неё не читаются — `manager`/`JourneyManager` в этом режиме не
    /// зовётся вовсе.
    init(social: SocialJourneyResponse, pushPath: Binding<[ProfilePreviewDest]>?) {
        self.ownJourneyId = nil
        self.social = social
        self.pushPath = pushPath
    }

    private var journeyId: UUID { ownJourneyId ?? social!.journey.id }
    private var isSocial: Bool { social != nil }

    @EnvironmentObject private var lang: LanguageManager
    @EnvironmentObject private var mapVM: MapViewModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.distanceUnit) private var distanceUnit
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var manager = JourneyManager.shared
    @ObservedObject private var auth = AuthService.shared

    @State private var trips: [Trip] = []
    @State private var aggregate = JourneyAggregate.build(trips: [])
    /// Склейка `previewPolyline` плеч. Карта режет её по разрывам больше
    /// километра сама, так что каждое плечо выходит своей ниткой.
    @State private var coordinates: [CLLocationCoordinate2D] = []
    @State private var routeBreaks: [Int] = []
    @State private var hiddenRouteRuns: [[CLLocationCoordinate2D]] = []
    @State private var hiddenRouteLocks: [CLLocationCoordinate2D] = []
    /// Имена мест из кэша геокодера, посчитанные один раз на загрузку: ходить
    /// в CoreData из `body` — значит ходить туда на каждый кадр прокрутки.
    /// Отметки всех плеч кружками. Без миниатюр: снимок грузится с диска, а
    /// кружок на обзорной карте его всё равно не показывает — на герое стоит
    /// `.compact`.
    @State private var checkpointMarkers: [CheckpointMarker] = []
    /// Снимки плеч, проверенные в режиме съёмки по полным трекам: их видит выбор
    /// обложки. Пока плечи не дочитаны, список пуст (ревью 21 ноября 2026).
    @State private var filmingPhotos: [TripPhoto] = []
    @State private var startName: String?
    @State private var farthestName: String?
    /// Обложка, выбранная руками, — снимок из плеч. Считается на загрузке, а не
    /// в `body`: `body` перебирал бы фотографии всех плеч на каждый кадр
    /// прокрутки. Снимок, уехавший вместе с плечом, молча возвращает карту.
    @State private var coverPhoto: TripPhoto?
    /// Имя стоянки по id ПЕРВОЙ её поездки, а не по номеру дня: в одном дне
    /// стоянок бывает две (город → трасса → город), и номер дня склеил бы их.
    @State private var localNames: [UUID: String] = [:]
    /// Поколение пересчёта для режима съёмки: плечи с точками догружаются в
    /// фоне, и ответ устаревшего прохода не должен лечь поверх нового.
    @State private var filmingPass = 0

    @State private var showEdit = false
    @State private var showActions = false
    @State private var confirmDelete = false
    /// Лист публикации (S5) и подтверждение скрытия — «…» экрана,
    /// зеркало `showPublishSheet`/`unpublishConfirm` у поездки.
    @State private var showPublishSheet = false
    @State private var showHiddenQuestionForPublish = false
    /// Приватные плечи и число уже публичных, посчитанные ОДИН раз в момент
    /// запроса (`requestPublish`), а не в билдере листа: `privateLegs(in:)` —
    /// полная выборка окна в CoreData, а `publishSheet` пересчитывается на
    /// каждое обновление состояния, пока лист поднят. Тот же приём и по той же
    /// причине, что `TripDetailView.unpublishMessageText`.
    @State private var publishPrivateLegs: [Trip] = []
    @State private var publishAlreadyPublic = 0
    @State private var confirmHide = false
    /// Гость на «Опубликовать»/«Скрыть» — тот же гейт, что у поездки
    /// (`TripDetailView.signInPrompt`).
    @State private var signInPrompt: SignInPromptSheet.Action?
    @State private var toastItem: ToastItem?
    /// Плечо, которое просят убрать. Спрашиваем ДО правки: из ленты пропадает
    /// целый день дороги, и молча такое не делается. Вернуть плечо есть чем —
    /// полка «Убранные поездки» в листе правки, — но вопрос всё равно задаём:
    /// возврат живёт на другом экране, и знать о нём в момент нажатия человек
    /// не обязан.
    @State private var legToRemove: Trip?
    @State private var isMapFullscreen = false
    @State private var openTripId: UUID?
    @State private var heroProgress: Double = 0
    /// Плечи ещё не читались. Без этого флага экран на первом кадре показывает
    /// «Пока пусто» и через мгновение подменяет его лентой — мигание, которое
    /// читается как поломка.
    @State private var loaded = false

    /// Guard на «Поделиться» — сеть одна, тапов в неё быть не должно два.
    @State private var isSharingJourney = false

    private var colors: AppTheme.Colors { AppTheme.colors(for: scheme) }
    private var journey: Journey? {
        if let social { return Journey(socialHead: social.journey) }
        return manager.journeys.first { $0.id == journeyId }
    }

    private static let heroHeight: CGFloat = 300

    var body: some View {
        stage
            .fullScreenCover(isPresented: $isMapFullscreen) { fullscreenMap }
            .sheet(isPresented: $showEdit) { editSheet }
            .sheet(isPresented: $showPublishSheet) { publishSheet }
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
                        guard let journey else { return }
                        publishPrivateLegs = manager.privateLegs(in: journey)
                        publishAlreadyPublic = trips.count - publishPrivateLegs.count
                        showPublishSheet = true
                    }
                }
                .environmentObject(lang)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
            .sheet(item: $signInPrompt) { action in
                SignInPromptSheet(action: action)
                    .environmentObject(lang)
                    .environmentObject(auth)
            }
            .toast(item: $toastItem)
            .navigationDestination(item: $openTripId) { id in
                TripDetailView(tripId: id, viewModel: TripsViewModel(tripManager: mapVM.tripManager))
            }
            .appConfirm(
                isPresented: $confirmHide,
                title: AppStrings.journeyHideTitle(lang.language),
                message: AppStrings.journeyHideMessage(lang.language),
                actions: [
                    AppDialogAction(AppStrings.journeyHide(lang.language), kind: .destructive,
                                    identifier: "journey_hide_confirm") {
                        manager.hide(id: journeyId)
                    }
                ]
            )
            .appConfirm(
                isPresented: $confirmDelete,
                title: AppStrings.journeyDelete(lang.language),
                message: AppStrings.journeyDeleteHint(lang.language),
                actions: [
                    AppDialogAction(AppStrings.delete(lang.language), kind: .destructive,
                                    identifier: "journey_delete_confirm") {
                        manager.delete(id: journeyId)
                    }
                ]
            )
            // На КОРНЕ экрана, а не внутри ленты: накладка размером с секцию
            // уезжала бы вместе с прокруткой (см. `AppConfirmDialog`). Поездка
            // приходит аргументом замыкания — читать её из состояния после
            // закрытия диалога нельзя, он гасит себя первым.
            .appConfirm(
                item: $legToRemove,
                title: { _ in AppStrings.journeyRemoveLeg(lang.language) },
                message: { _ in AppStrings.journeyRemoveLegHint(lang.language) },
                actions: { trip in
                    [AppDialogAction(AppStrings.journeyRemoveLeg(lang.language),
                                     kind: .destructive,
                                     identifier: "journey_remove_leg_confirm") {
                        removeLeg(trip)
                    }]
                }
            )
    }

    private var stage: some View {
        scroll
            .background(colors.bg)
            // Экран уходит под статус-бар (`.ignoresSafeArea` ниже), и на
            // светлой карте-склейке часы со связью пропадали. Накладка — под
            // шапкой: её кнопки остаются чёткими.
            .edgeScrims(top: true)
            .overlay(alignment: .top) { topBar }
            .navigationBarHidden(true)
            .hideAppTabBar()
            .ignoresSafeArea(.container, edges: .top)
            .task(id: journeyId) { reload() }
            // Поездку удаляют с ЕЁ экрана, открытого отсюда же. Без этой
            // строки плечо остаётся строкой ленты и километрами в итоге, а
            // нажатие на него уводит в `TripDetailView` без поездки — а там
            // без поездки нет ни шапки, ни кружка «Назад»: экран без выхода.
            // Тот же случай и то же лечение, что в `ProfileView`.
            //
            // Все три обработчика ниже читают `manager`/`openTripId`, а у
            // чужого путешествия ни того, ни другого нет: `manager.journeys`
            // никогда не содержит запись с этим `id` (её и не должно — она с
            // чужого сервера, а не из своей базы), и без проверки на
            // `isSocial` `.onChange(of: manager.journeys)` закрывал бы экран
            // сам собой на первом же кадре.
            .onReceive(NotificationCenter.default.publisher(for: .tripDeleted)) { _ in
                if !isSocial { reload() }
            }
            // Возврат с экрана плеча. Там же его переименовывают, добавляют
            // снимки и ставят отметки — всё это лента дня показывает своими
            // строками, миниатюрами и кружками на карте.
            .onChange(of: openTripId) { _, new in if !isSocial, new == nil { reload() } }
            // Режим съёмки включается сам при записи экрана — посреди открытого
            // путешествия. Маршрут и обложка обязаны пересчитаться сразу.
            .onChange(of: filmingMode.isActive) { _, _ in if !isSocial { reload() } }
            // Удаление (своё или прилетевшее синком) не оставляет экрана,
            // которому нечего показать.
            //
            // Сравниваются СВОИ записи из старого и нового списка, а не списки
            // целиком: `journeys` меняется от любой чужой правки и от каждого
            // пула, а `reload()` перечитывает поездки окна и пересчитывает
            // итог. Без этой проверки экран одного путешествия перебирал бы
            // базу всякий раз, когда меняется соседнее.
            .onChange(of: manager.journeys) { old, new in
                guard !isSocial else { return }
                let before = old.first { $0.id == journeyId }
                let after = new.first { $0.id == journeyId }
                if after == nil { dismiss() } else if before != after { reload() }
            }
    }

    // MARK: - Полотно

    private var scroll: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Чужой режим: строка автора — первая в скролле, НАД героем.
                // Своего режима эта ветка не касается вовсе.
                authorRow
                hero
                    // `onGeometryChange`, а не предпочтение из `GeometryReader`:
                    // внутри прокрутки оно приходит один раз и замирает — урок
                    // `TripDetailView` (11 окт) и экрана места (17 нояб 2026).
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.frame(in: .named(Self.scrollSpace)).minY
                    } action: { minY in
                        // Квантуется ДО состояния: на полной точности каждый
                        // пройденный пункт перерисовывает тело с MKMapView.
                        let span = max(1, Self.heroHeight - 60)
                        let raw = min(max(-minY / span, 0), 1)
                        let stepped = (raw * 20).rounded() / 20
                        if stepped != heroProgress { heroProgress = stepped }
                    }
                pageBody(colors)
            }
        }
        .coordinateSpace(name: Self.scrollSpace)
        .scrollIndicators(.hidden)
    }

    @ViewBuilder
    private func pageBody(_ c: AppTheme.Colors) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            // Пустое чужое путешествие — законный ответ сервера (все плечи
            // приватны для этого зрителя), а не повод показать карточку
            // «Добавить поездку»: править чужое окно нечем и незачем. Итог и
            // (пустая) лента дней остаются — «0 дней» честнее исчезнувшего
            // экрана.
            if trips.isEmpty, !isSocial {
                if loaded { emptyCard(c) }
            } else {
                totals(c)
                JourneyDaysList(
                    aggregate: aggregate,
                    language: lang.language,
                    localNames: localNames,
                    onOpenTrip: openTrip,
                    // Лента только сообщает, о чём попросили: вопрос задаёт
                    // экран, на его корне. У чужого путешествия убирать
                    // плечо нечем — `nil` гасит и поповер, и действие
                    // VoiceOver внутри списка.
                    onRemoveLeg: isSocial ? nil : { legToRemove = $0 }
                )
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 18)
        .padding(.bottom, 40)
    }

    /// Тап по плечу: своя поездка открывается на месте (`openTripId`), чужая
    /// толкает в `pushPath` тем же `SocialFeedTrip`, которым путешествие
    /// приехало, — `TripDetailView` для нашего аккаунта строит его через
    /// `Trip(social:)`, минуя поиск в локальной базе, которого для чужой
    /// поездки нет и не будет.
    private func openTrip(_ trip: Trip) {
        guard let social else {
            openTripId = trip.id
            return
        }
        guard let feedTrip = social.legs.first(where: { $0.id == trip.id }) else { return }
        pushPath?.wrappedValue.cappedAppend(.socialTrip(feedTrip, focus: .top))
    }

    // MARK: - Герой

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            heroMap
            LinearGradient(
                colors: [.clear, .black.opacity(0.75)],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: 150)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .allowsHitTesting(false)
            heroCaption
        }
        .frame(height: Self.heroHeight)
        .clipped()
        .overlay(alignment: .bottomTrailing) { expandButton }
    }

    /// Строка автора чужого путешествия (S6) — ОТДЕЛЬНАЯ секция НАД героем в
    /// скролле, не оверлей на нём.
    ///
    /// Раньше строка висела оверлеем в углу героя (`topLeading`) — герой
    /// уезжает вместе со скроллом, а неподвижная кнопка «назад» стоит на
    /// месте (`TripDetailTopBar`, `topInset + 8`, 44pt). В покое между ними
    /// оставалось ~4pt, а на первых кадрах прокрутки герой утаскивал строку
    /// ПОД кнопку — накладка, которую поймал ревью, не симулятор. Плоская
    /// секция с фоном `c.bg` решает оба: у неё свой верх с отдельным отступом
    /// от шапки (не завязанным на геометрию героя), и скроллится она как
    /// обычная строка контента — под неподвижной шапкой, как строки итога
    /// ниже, а не как подпись, приклеенная к картинке.
    ///
    /// Без кнопки «Подписаться» в 0.6.8: решение контроллера, кнопка живёт в
    /// `PublicProfileView.followButton` и требует состояния полного профиля,
    /// которого у этого экрана нет и заводить его ради одной кнопки здесь не
    /// стали — тап по строке уже ведёт туда, где она есть.
    @ViewBuilder
    private var authorRow: some View {
        if let social {
            let author = social.journey.author
            Button {
                Haptics.tap()
                pushPath?.wrappedValue.cappedAppend(.profile(author.id, author))
            } label: {
                HStack(spacing: 10) {
                    Text(author.avatarEmoji ?? "🚗")
                        .font(.inter(18))
                        .frame(width: 34, height: 34)
                        .background(colors.cardAlt, in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text(author.displayName ?? AppStrings.blockedListUser(lang.language))
                            .font(.inter(14, weight: .bold))
                            .foregroundStyle(colors.text)
                            .lineLimit(1)
                        Text("\(dateRangeText) · \(aggregate.calendarDays) \(AppStrings.nounDays(lang.language, aggregate.calendarDays))")
                            .font(.inter(12, weight: .medium))
                            .foregroundStyle(colors.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableCardStyle())
            .accessibilityIdentifier("journey_author")
            .padding(.horizontal, 16)
            // Отступ от статус-бара до низа шапки: `topInset + 8` (верхний
            // паддинг `TripDetailTopBar`) + 44 (кнопка) + 8 (нижний паддинг
            // бара) = `topInset + 60`, плюс восемь для зазора под пальцем —
            // считается от `topInset`, а не подгоняется на глаз под один
            // кадр симулятора.
            .padding(.top, safeAreaTop + 68)
            .padding(.bottom, 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(colors.bg)
        }
    }

    @ViewBuilder
    private var heroMap: some View {
        if let photo = coverPhoto {
            // Выбранная обложка — вместо карты, под тем же градиентом: имя и
            // даты обязаны читаться и на светлом снимке. Кнопка «во весь
            // экран» при этом остаётся: маршрут никуда не делся, и это
            // единственный способ его посмотреть.
            AsyncThumbnailView(filename: photo.filename, maxSize: 1_200)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .accessibilityIdentifier("journey_hero_cover")
        } else if coordinates.count > 1 {
            // Не интерактивная нарочно: панорама живёт на полном экране, а
            // жест по карте внутри прокрутки съедает саму прокрутку.
            RouteMapView(
                coordinates: coordinates,
                routeBreaks: routeBreaks,
                hiddenRuns: isSocial ? [] : hiddenRouteRuns,
                hiddenLockPoints: isSocial ? [] : hiddenRouteLocks,
                isInteractive: false,
                checkpointMarkers: checkpointMarkers,
                checkpointMarkerStyle: .compact,
                showsFog: false
            )
        } else {
            Color.black.opacity(0.88)
                .overlay {
                    if isSocial && trips.contains(where: { $0.distance > 0 }) {
                        Text(AppStrings.routeHiddenByAuthor(lang.language))
                            .font(.inter(14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    } else {
                        Image(systemName: "map")
                            .font(.largeTitle)
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
        }
    }

    private var heroCaption: some View {
        let caption = captionText
        return VStack(alignment: .leading, spacing: 6) {
            if !caption.isEmpty {
                Text(caption)
                    .font(.inter(10, weight: .bold))
                    .tracking(0.4)
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(2)
            }
            Text(titleText)
                .font(.inter(26, weight: .bold))
                .tracking(-0.5)
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .padding(.trailing, 52)
    }

    @ViewBuilder
    private var expandButton: some View {
        if coordinates.count > 1 {
            MapChromeButton(
                systemImage: "arrow.up.left.and.arrow.down.right",
                accessibilityLabelText: AppStrings.openRouteMapA11y(lang.language)
            ) {
                Haptics.tap()
                isMapFullscreen = true
            }
            .accessibilityIdentifier("journey_map_expand")
            .padding(.trailing, 6)
            .padding(.bottom, 4)
        }
    }

    private var topBar: some View {
        TripDetailTopBar(
            progress: heroProgress,
            topInset: safeAreaTop,
            title: titleText,
            language: lang.language,
            // Поделиться путешествием пока нечем: у него нет ни своей
            // страницы на сервере, ни постера. Кнопка, которая ничего не
            // делает, хуже её отсутствия.
            showShare: false,
            shareDisabled: true,
            showActions: true,
            actionsPresented: $showActions,
            onBack: { dismiss() },
            onShare: {},
            pill: { EmptyView() },
            popover: { ActionPopoverList(items: actions) }
        )
    }

    private var actions: [ActionPopoverList.Item] {
        // Поповер закрывается ДО показа листа: UIKit роняет sheet, запрошенный,
        // пока поповер ещё на экране (тот же приём, что в `ownerActions`).
        func present(_ work: @escaping @MainActor () -> Void) {
            showActions = false
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 260_000_000)
                work()
            }
        }
        // Чужое путешествие: «…» это ровно один пункт, и «Изменить»/
        // «Удалить»/«Опубликовать» на нём НЕТ — их только у себя. Убрать
        // плечо тут нечем — та же кнопка, что и в `journeyRemoveLeg`, здесь
        // просто не существует.
        if isSocial {
            return [
                .init(title: AppStrings.share(lang.language), systemImage: "square.and.arrow.up",
                      accessibilityId: "journey_action_share") {
                    present { shareJourney() }
                },
            ]
        }
        // Первым пунктом — публикация или скрытие, зеркало `publishAction`/
        // `unpublishAction` у поездки. Без `journey` (окно исчезло синком в
        // момент, когда поповер уже открыт) — молчим: экран за кадром вот-вот
        // закроется сам (`onChange(of: manager.journeys)`).
        var items: [ActionPopoverList.Item] = []
        if let journey {
            if journey.isPrivate {
                items.append(.init(title: AppStrings.journeyPublish(lang.language), systemImage: "globe",
                                    accessibilityId: "journey_action_publish") {
                    present { requestPublish() }
                })
            } else {
                // Опубликованное СВОЁ путешествие делится так же, как чужое, и
                // первым пунктом: ссылка — то, ради чего публикацию и нажали.
                items.append(.init(title: AppStrings.share(lang.language),
                                    systemImage: "square.and.arrow.up",
                                    accessibilityId: "journey_action_share") {
                    present { shareJourney() }
                })
                items.append(.init(title: AppStrings.journeyHide(lang.language), systemImage: "lock",
                                    accessibilityId: "journey_action_hide") {
                    present { requestHide() }
                })
            }
        }
        items.append(contentsOf: [
            .init(title: AppStrings.journeyEdit(lang.language), systemImage: "pencil",
                  accessibilityId: "journey_action_edit") { present { showEdit = true } },
            .init(title: AppStrings.journeyDelete(lang.language), systemImage: "trash",
                  isDestructive: true, accessibilityId: "journey_action_delete") {
                present { confirmDelete = true }
            },
        ])
        return items
    }

    /// Гость публиковать не может — путешествие уедет синком, и без сессии
    /// ему некуда. Тот же гейт, что у поездки (`TripDetailView.requestPublish`).
    private func requestPublish() {
        guard auth.isSignedIn else {
            signInPrompt = .publish
            return
        }
        // Окно исчезло синком, пока поповер был открыт — листу нечего
        // показывать, а экран за кадром вот-вот закроется сам.
        guard let journey else { return }
        if HiddenEdgesQuestionPolicy.shouldAskBeforePublish(
            pending: UserDefaults.standard.bool(forKey: "privacy.edgeQuestionPendingOnPublish"),
            answered: UserDefaults.standard.bool(forKey: "privacy.edgeQuestionAnswered")
        ) {
            showHiddenQuestionForPublish = true
            return
        }
        publishPrivateLegs = manager.privateLegs(in: journey)
        publishAlreadyPublic = trips.count - publishPrivateLegs.count
        showPublishSheet = true
    }

    /// Вход обязателен, только если путешествие уже на сервере — снять то,
    /// что туда никогда не уезжало, можно и гостем. Тот же гейт, что у
    /// поездки (`TripDetailView.requestUnpublish`).
    private func requestHide() {
        guard let journey else { return }
        guard auth.isSignedIn || journey.serverCreatedAt == nil else {
            signInPrompt = .publish
            return
        }
        confirmHide = true
    }

    /// «Поделиться» путешествием — чужим (S6) и СВОИМ опубликованным: минтит
    /// ссылку на СЕРВЕРЕ (`POST /social/share-journey`) и отдаёт её системному
    /// листу — тот же `ShareLinkPresenter`, которым делится поездка и профиль.
    /// Один путь на оба экрана: человек, только что нажавший «Опубликовать»,
    /// иначе не имел бы в приложении ни одного способа получить свою ссылку
    /// `/j/<код>`. Гость на «Поделиться» получает вход, а не тихий отказ:
    /// `.share` — тот же гейт, на который заведена эта самая кнопка у
    /// `SignInPromptSheet.Action`.
    private func shareJourney() {
        guard auth.isSignedIn else {
            signInPrompt = .share
            return
        }
        guard !isSharingJourney else { return }
        isSharingJourney = true
        Task {
            defer { isSharingJourney = false }
            do {
                let req = SocialShareJourneyRequest(journeyId: journeyId, expiresInDays: nil)
                let res: SocialShareResponse = try await APIClient.shared.post(
                    APIEndpoint.socialShareJourney, body: req)
                if let url = URL(string: res.shareUrl) {
                    await ShareLinkPresenter.present(url: url, title: titleText)
                }
            } catch {
                // Сеть подвела — молчим, как у `PublicProfileView.shareTrip`
                // при отказе `/social/share`: тост на «не вышло поделиться»
                // здесь не заведён нарочно, отдельной строки под него нет.
                journeyDetailLog.error("journey share link failed: \(error.localizedDescription)")
            }
        }
    }

    /// `JourneyPublishSheet` держит свой `.contentSizedSheet` сама (как
    /// `PlaceRenameSheet`) — снаружи оборачивать её ещё раз не нужно, в
    /// отличие от `editSheet`, чьё содержимое его не несёт.
    @ViewBuilder
    private var publishSheet: some View {
        JourneyPublishSheet(
            title: titleText,
            privateLegs: publishPrivateLegs,
            alreadyPublic: publishAlreadyPublic,
            onConfirm: { excludeFromDiscovery in
                // Тост успеха — только после успеха. Единственная ошибка
                // (`JourneyError.notFound`) значит, что путешествие исчезло,
                // пока лист был открыт: синком со второго телефона или
                // удалением здесь же.
                do {
                    try manager.publish(
                        id: journeyId,
                        tripManager: mapVM.tripManager,
                        excludeFromDiscovery: excludeFromDiscovery,
                        confirmedPrivateLegIds: Set(publishPrivateLegs.map(\.id))
                    )
                } catch {
                    toastItem = ToastItem(
                        type: .error, message: AppStrings.journeyUnavailable(lang.language))
                    return
                }
                toastItem = ToastItem(
                    type: .success, message: AppStrings.journeyPublished(lang.language))
            }
        )
        .environmentObject(lang)
    }

    // MARK: - Итог

    private func totals(_ c: AppTheme.Colors) -> some View {
        let l = lang.language
        return LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ], spacing: 10) {
            DetailStatCard(
                value: "\(aggregate.calendarDays)",
                unit: AppStrings.nounDays(l, aggregate.calendarDays),
                label: AppStrings.journeyDurationLabel(l),
                color: AppTheme.accent
            )
            DetailStatCard(
                value: journeyDistance(l).value,
                unit: journeyDistance(l).unit,
                label: AppStrings.journeyDistanceLabel(l),
                color: c.distance
            )
            if isSocial {
                // S6: три плитки, не четыре. «В пути» — из точного трека
                // всех плеч, а чужой ответ его не везёт; и подпись третьей
                // плитки другая — «плеч · публичных» напоминает, что
                // приватные плечи автора в это число не входят.
                DetailStatCard(
                    value: "\(aggregate.legCount)",
                    unit: AppStrings.nounTrips(l, aggregate.legCount),
                    label: AppStrings.journeyPublicLegsLabel(l),
                    color: AppTheme.blue
                )
            } else {
                DetailStatCard(
                    value: "\(aggregate.legCount)",
                    unit: AppStrings.nounTrips(l, aggregate.legCount),
                    label: AppStrings.journeyLegsLabel(l),
                    color: AppTheme.blue
                )
                DetailStatCard(
                    segments: TripDetailFormat.durationSegments(aggregate.drivingSeconds, lang: l),
                    label: AppStrings.journeyDrivingLabel(l),
                    color: AppTheme.accent
                )
            }
        }
    }

    /// Окно без единой поездки — законное состояние, а не поломка: даты можно
    /// сдвинуть куда угодно, и путешествие переживёт удаление своих плеч.
    ///
    /// Карточка НАЖИМАЕТСЯ и ведёт в лист правки. Раньше она печатала
    /// «Добавить поездку» обычным текстом внутри мёртвой рамки: кнопки «+» на
    /// экране путешествия нет и не будет — плечи набираются датами, потому что
    /// членство это окно, — и человек тыкал в надпись, которая ничего не
    /// делала. Обещать действие и не давать его — ровно то, чего не велит
    /// CLAUDE.md («если нажатие что-то открывает — это видно; если не
    /// открывает — не притворяемся»).
    private func emptyCard(_ c: AppTheme.Colors) -> some View {
        Button {
            Haptics.tap()
            showEdit = true
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(AppStrings.journeyEmptyTitle(lang.language))
                    .font(.inter(17, weight: .bold))
                    .foregroundStyle(c.text)
                HStack(spacing: 6) {
                    // Ведём туда, где правят окно, и называем это тем же
                    // словом, что стоит на самом листе.
                    Text(AppStrings.journeyEdit(lang.language))
                        .font(.inter(13, weight: .semibold))
                        .foregroundStyle(AppTheme.accent)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(AppTheme.accent)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(c.card, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(PressableCardStyle())
        .accessibilityIdentifier("journey_empty")
    }

    // MARK: - Листы

    /// Лист правки. `.contentSizedSheet` — СНАРУЖИ `if let`, а не внутри.
    ///
    /// Модификатор меряет содержимое и держит замер в своём `@State`. Внутри
    /// ветки он пропадает вместе с ней: в тот момент, когда путешествие
    /// исчезает из списка (удалили прямо из листа), детент теряется, и лист
    /// на прощание раздувается во весь экран. Снаружи он переживает пустую
    /// ветку и закрывается той высотой, которой стоял.
    private var editSheet: some View {
        Group {
            if let journey {
                JourneyEditSheet(journey: journey, photos: !isSocial && filmingMode.isActive
                                 ? filmingPhotos : trips.flatMap { visiblePhotos(in: $0) })
                    .environmentObject(lang)
            }
        }
        .contentSizedSheet(background: colors.bg)
    }

    /// Полная карта — та же склейка и без реплея: реплей живёт у поездки, где
    /// есть время каждой точки.
    private var fullscreenMap: some View {
        FullscreenMapSheet(
            coordinates: coordinates,
            routeBreaks: routeBreaks,
            hiddenRuns: isSocial ? [] : hiddenRouteRuns,
            hiddenLockPoints: isSocial ? [] : hiddenRouteLocks,
            distanceMeters: aggregate.totalMetres,
            checkpointMarkers: checkpointMarkers,
            showsFog: false,
            language: lang.language,
            // Проигрывать нечего: склейка плеч — не маршрут, и машинка пошла
            // бы напрямик через пустоту между городами.
            allowsPlayback: false
        )
        .environmentObject(lang)
    }

    // MARK: - Загрузка

    private func reload() {
        if let social {
            // Чужое путешествие: плечи и итог считаются из ОТВЕТА, репозиторий
            // и `JourneyManager` в этом режиме не читаются вовсе. Обложки нет
            // никогда — героем всегда идёт карта ниток (решение контроллера):
            // `coverPhotoId` с сервера указывает на чужой снимок, которого у
            // нас нет и грузить неоткуда.
            let legs = social.legs.map(Trip.init(social:))
            let agg = JourneyAggregate.build(trips: legs)
            trips = legs
            aggregate = agg
            (coordinates, routeBreaks) = routeGeometry(for: legs)
            hiddenRouteRuns = []
            hiddenRouteLocks = []
            checkpointMarkers = legs.flatMap(markers(of:))
            coverPhoto = nil
            loaded = true
            loadLocalityNames(agg: agg)
            return
        }
        guard let journey else { return }
        let legs = manager.trips(in: journey)
        let agg = JourneyAggregate.build(trips: legs)
        trips = legs
        aggregate = agg
        // Через `previewCoordinates`, а не `decodePolyline` напрямую: те же
        // байты уже разобраны для карточки в «Моих» и лежат в `NSCache`.
        (coordinates, routeBreaks) = routeGeometry(for: legs)
        (hiddenRouteRuns, hiddenRouteLocks) = hiddenGeometry(for: legs)
        // В режиме съёмки отметки приходят вместе с маршрутом из
        // `loadFilmingGeometry`: решать, какие из них на скрытом, можно только
        // по точкам трека, а у плеч окна их нет.
        checkpointMarkers = filmingMode.isActive ? [] : legs.flatMap(markers(of:))
        coverPhoto = journey.coverPhotoId.flatMap { id in
            legs.lazy.flatMap { visiblePhotos(in: $0) }.first { $0.id == id }
        }
        loaded = true
        loadLocalityNames(agg: agg)
        if filmingMode.isActive { loadFilmingGeometry(legs: legs, coverPhotoId: journey.coverPhotoId) }
    }

    /// Режим съёмки прячет скрытые участки, а найти их можно только по точкам
    /// трека. Плечи окна приходят БЕЗ точек (`trips(in:)` читает превью), и
    /// маршрут из пустых точек выходил пустым: на герое оставалась заглушка
    /// вместо карты, а обложку проверить было нечем (17 ноября 2026). Плечи с
    /// точками догружаются в фоне; пока их нет, маршрута и обложки нет тоже —
    /// показать до этого превью значило бы показать на записи экрана дом.
    private func loadFilmingGeometry(legs: [Trip], coverPhotoId: UUID?) {
        filmingPass += 1
        let pass = filmingPass
        coordinates = []
        routeBreaks = []
        coverPhoto = nil
        filmingPhotos = []
        Task { @MainActor in
            let repository = CoreDataTripRepository(persistenceController: .shared)
            var full: [Trip] = []
            for leg in legs {
                full.append(await repository.fetchTripDetailAsync(id: leg.id) ?? leg)
            }
            let edge = PrivacySettings.load().edgeMetres
            let zone = HomeSettings.load().activeZone
            let result = await Task.detached(priority: .userInitiated) {
                Self.filmingGeometry(legs: full, edge: edge, zone: zone, coverPhotoId: coverPhotoId)
            }.value
            guard pass == filmingPass, filmingMode.isActive else { return }
            (coordinates, routeBreaks) = (result.points, result.breaks)
            coverPhoto = result.cover
            filmingPhotos = result.photos
            checkpointMarkers = full.flatMap(markers(of:)).filter { result.checkpointIds.contains($0.id) }
        }
    }

    /// Видимые куски всех плеч и обложка, не попавшая в скрытое. Чистая функция:
    /// считается вне главного потока на плечах с точками.
    nonisolated private static func filmingGeometry(
        legs: [Trip], edge: Int?, zone: Zone?, coverPhotoId: UUID?
    ) -> (points: [CLLocationCoordinate2D], breaks: [Int], cover: TripPhoto?, checkpointIds: Set<UUID>,
          photos: [TripPhoto]) {
        var points: [CLLocationCoordinate2D] = []
        var breaks: [Int] = []
        var cover: TripPhoto?
        var checkpointIds: Set<UUID> = []
        var photos: [TripPhoto] = []
        for leg in legs {
            let resolution = HiddenPartsResolver.resolve(
                points: leg.trackPoints, recordingBreaks: leg.recordingBreaks,
                startMetres: leg.hiddenParts?.startMetres ?? edge ?? 0,
                endMetres: leg.hiddenParts?.endMetres ?? edge ?? 0,
                sections: leg.hiddenParts?.sections ?? [], zone: zone)
            if cover == nil, let coverPhotoId, let photo = leg.photos.first(where: { $0.id == coverPhotoId }),
               FilmingModeFilters.coverIsVisible(photo, points: leg.trackPoints, resolution: resolution, homeZone: zone) {
                cover = photo
            }
            checkpointIds.formUnion(FilmingModeFilters.visibleCheckpoints(
                leg.checkpoints, points: leg.trackPoints, resolution: resolution).map(\.id))
            if !leg.trackPoints.isEmpty {
                photos += FilmingModeFilters.visiblePhotos(leg.photos, points: leg.trackPoints,
                                                           resolution: resolution, homeZone: zone)
            }
            let route = resolution.previewPoints
            guard !route.isEmpty else { continue }
            let offset = points.count
            if offset > 0 { breaks.append(offset) }
            breaks.append(contentsOf: resolution.previewBreaks.filter { $0 > 0 && $0 < route.count }.map { $0 + offset })
            points.append(contentsOf: route)
        }
        return (points, breaks.sorted(), cover, checkpointIds, photos)
    }

    private func routeGeometry(for legs: [Trip]) -> ([CLLocationCoordinate2D], [Int]) {
        var points: [CLLocationCoordinate2D] = []
        var breaks: [Int] = []
        for leg in legs {
            let filming = !isSocial && filmingMode.isActive
            let privacy: HiddenPartsResolution? = filming ? HiddenPartsResolver.resolve(
                points: leg.trackPoints, recordingBreaks: leg.recordingBreaks,
                startMetres: leg.hiddenParts?.startMetres ?? PrivacySettings.load().edgeMetres ?? 0,
                endMetres: leg.hiddenParts?.endMetres ?? PrivacySettings.load().edgeMetres ?? 0,
                sections: leg.hiddenParts?.sections ?? [], zone: HomeSettings.load().activeZone
            ) : nil
            let route = privacy?.previewPoints ?? leg.previewCoordinates
            guard !route.isEmpty else { continue }
            let offset = points.count
            if offset > 0 { breaks.append(offset) }
            let routeBreaks = privacy?.previewBreaks ?? (leg.previewBreaks ?? [])
            breaks.append(contentsOf: routeBreaks.filter { $0 > 0 && $0 < route.count }.map { $0 + offset })
            points.append(contentsOf: route)
        }
        return (points, breaks.sorted())
    }

    private func hiddenGeometry(for legs: [Trip]) -> ([[CLLocationCoordinate2D]], [CLLocationCoordinate2D]) {
        guard isSocial || !filmingMode.isActive else { return ([], []) }
        var runs: [[CLLocationCoordinate2D]] = []
        var locks: [CLLocationCoordinate2D] = []
        let defaults = PrivacySettings.load().edgeMetres ?? 0
        let zone = HomeSettings.load().activeZone
        for leg in legs where !leg.trackPoints.isEmpty {
            let resolution = HiddenPartsResolver.resolve(
                points: leg.trackPoints, recordingBreaks: leg.recordingBreaks,
                startMetres: leg.hiddenParts?.startMetres ?? defaults,
                endMetres: leg.hiddenParts?.endMetres ?? defaults,
                sections: leg.hiddenParts?.sections ?? [], zone: zone
            )
            runs.append(contentsOf: resolution.hiddenRuns.map { $0.map(\.coordinate) })
            locks.append(contentsOf: resolution.lockPoints)
        }
        return (runs, locks)
    }

    private func visiblePhotos(in trip: Trip) -> [TripPhoto] {
        guard !isSocial, filmingMode.isActive else { return trip.photos }
        // Без точек трека скрытое не вычислить, а пустой ответ резолвера
        // пропустил бы любой снимок: в режиме съёмки такой снимок не показывается.
        guard !trip.trackPoints.isEmpty else { return [] }
        let zone = HomeSettings.load().activeZone
        let resolution = HiddenPartsResolver.resolve(
            points: trip.trackPoints, recordingBreaks: trip.recordingBreaks,
            startMetres: trip.hiddenParts?.startMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            endMetres: trip.hiddenParts?.endMetres ?? PrivacySettings.load().edgeMetres ?? 0,
            sections: trip.hiddenParts?.sections ?? [], zone: zone)
        return trip.photos.filter { photo in
            !HiddenPartsResolver.photoIsHidden(capturedAt: photo.capturedAt,
                coordinate: photo.exifCoordinate, resolution: resolution,
                points: trip.trackPoints, zone: zone)
        }
    }

    /// Имена мест — отдельным шагом, после того как остальное уже нарисовано.
    /// `cachedLocalities` берёт ВСЮ пачку координат одним фоновым запросом; по
    /// одной синхронной `cachedLocality` на шапку и на каждую стоянку экран
    /// ходил бы в CoreData на главном потоке столько раз, сколько у путешествия
    /// стоянок. Экран показывает карту и ленту сразу, а подписи мест
    /// проступают, когда придёт ответ.
    private func loadLocalityNames(agg: JourneyAggregate) {
        var anchorByKey: [UUID: CLLocationCoordinate2D] = [:]
        for day in agg.days {
            for item in day.items {
                guard case .local(let group, let anchor, _) = item, let key = group.first?.id else { continue }
                anchorByKey[key] = anchor
            }
        }
        var coords: [CLLocationCoordinate2D] = []
        if let start = agg.firstStart { coords.append(start) }
        if let farthest = agg.farthestEnd { coords.append(farthest) }
        coords.append(contentsOf: anchorByKey.values)
        guard !coords.isEmpty else { return }

        // Кэш геокодера живёт у `TripManager`, а тот — один на приложение и
        // лежит в `MapViewModel`: своего заводить нельзя, у него внутри
        // очередь записи поездки.
        let geocoder = mapVM.tripManager
        Task { @MainActor in
            let names = await geocoder.cachedLocalities(for: coords)
            startName = agg.firstStart.flatMap { names[TripManager.geocodeCacheKey(for: $0)] }
            farthestName = agg.farthestEnd.flatMap { names[TripManager.geocodeCacheKey(for: $0)] }
            localNames = anchorByKey.compactMapValues { names[TripManager.geocodeCacheKey(for: $0)] }
        }
    }

    /// «Убрать из путешествия»: поездка выходит из окна, но остаётся в
    /// истории — обёртка правится, запись о дороге не трогается вовсе.
    ///
    /// Зовётся только из подтверждения (`legToRemove`). Обратный ход — полка
    /// «Убранные поездки» в листе правки: она и есть единственное место, где
    /// `excludedTripIds` уменьшается.
    ///
    /// Пишется именно исключение, а не сдвиг дат: сосед может лежать в
    /// середине окна, и подвинуть границу так, чтобы он выпал, значило бы
    /// выкинуть заодно всё, что стоит за ним.
    private func removeLeg(_ trip: Trip) {
        guard var updated = journey, !updated.excludedTripIds.contains(trip.id) else { return }
        updated.excludedTripIds.append(trip.id)
        // Даты не двигаются — пересечься с соседним окном нечем, и `.overlaps`
        // здесь недостижим. Молчим о нём вместо того, чтобы показывать ошибку,
        // которой не бывает.
        try? manager.update(updated)
        reload()
    }

    /// Отметки одного плеча в том виде, в каком их рисует карта. Номера
    /// считаются ВНУТРИ плеча — как на экране самой поездки: «вторая отметка
    /// на дороге к морю», а не «седьмая отметка путешествия».
    /// Километры путешествия — число и подпись из одних рук.
    private func journeyDistance(_ l: LanguageManager.Language) -> Measure.Parts {
        Measure.distanceParts(
            metres: aggregate.totalMetres, unit: distanceUnit, lang: l, style: .grouped)
    }

    private func markers(of trip: Trip) -> [CheckpointMarker] {
        // Номер у отметки — по её месту ВО ВРЕМЕНИ, поэтому нумеруем до
        // отсева: отметка без координаты (обрезана приватной зоной, 0.8.3) не
        // рисуется, но и не сдвигает номера соседям.
        trip.checkpoints.enumerated().compactMap { index, checkpoint in
            guard checkpoint.hasCoordinate else { return nil }
            return CheckpointMarker(
                id: checkpoint.id,
                latitude: checkpoint.latitude, longitude: checkpoint.longitude,
                number: index + 1,
                name: checkpoint.name ?? AppStrings.checkpointDefaultName(lang.language, number: index + 1),
                reading: CheckpointReading.text(
                    elapsed: checkpoint.elapsedFromStart,
                    metres: checkpoint.distanceFromStart,
                    unit: distanceUnit,
                    lang: lang.language),
                image: nil,
                timestamp: checkpoint.timestamp)
        }
    }

    // MARK: - Строки

    /// Имя человека, иначе «Краснодар — Тбилиси», иначе даты — общая лестница
    /// с карточкой в «Моих» (`JourneyTitle`). Ни одного из трёх не бывает
    /// пусто: даты у окна есть всегда.
    private var titleText: String {
        guard let journey else { return dateRangeText }
        return JourneyTitle.text(journey, aggregate: aggregate,
                                 startName: startName, farthestName: farthestName,
                                 dateRange: dateRangeText)
    }

    /// «12–17 сен · Краснодарский край, Северная Осетия».
    ///
    /// Даты уходят из подписи, когда заголовок САМ стал датами (имени взять
    /// неоткуда) — но только они: регионы остаются. Сравнение было по всей
    /// строке, и подпись целиком считалась не совпавшей, стоило появиться
    /// хоть одному региону, — «12–17 СЕН · КРАСНОДАРСКИЙ КРАЙ» над заголовком
    /// «12–17 сен».
    private var captionText: String {
        var parts: [String] = []
        if titleText != dateRangeText { parts.append(dateRangeText) }
        let regions = aggregate.regions
            .compactMap { RegionDisplay.localized($0, language: lang.language) }
            .filter { !$0.isEmpty }
        if !regions.isEmpty { parts.append(regions.joined(separator: ", ")) }
        return parts.joined(separator: " · ").uppercased(lang.language)
    }

    private var dateRangeText: String {
        guard let journey else { return "" }
        let end = journey.endDate ?? trips.last?.endDate ?? journey.startDate
        return JourneyFormat.dateRange(from: journey.startDate, to: end, language: lang.language)
    }

    private var safeAreaTop: CGFloat { UIApplication.tt_safeAreaInsets?.top ?? 59 }

    private static let scrollSpace = "journeyScroll"
}

