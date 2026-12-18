import Foundation
import CoreData
import Combine
import CoreLocation

/// How a trip's average speed is reported.
/// - `overall`: distance / total elapsed time (includes stops & pauses).
/// - `moving`: distance / driving time only (the "чистого хода" speed).
enum AvgSpeedMode: String, CaseIterable {
    case overall
    case moving
}

final class SettingsManager: ObservableObject {
    static let shared = SettingsManager()

    @Published var avatarEmoji: String = "😎"
    @Published var themeMode: String = "dark"
    @Published var language: String = "ru"
    @Published var fuelConsumption: Double = 7.8
    @Published var fuelPrice: Double = 56.0
    @Published var selectedVehicleId: UUID?
    @Published var vehicles: [Vehicle] = []

    // MARK: - Плюс (0.8.0)

    /// Рамка аватара — один из шести вариантов «Плюса». `nil` — без рамки,
    /// тот же ответ, что у всех аккаунтов до 0.8.0. Персистится в
    /// `UserSettingsEntity.avatarFrame`, а НА СЕРВЕР уезжает через
    /// `POST /auth/profile-update` — тем же путём, что `profileBackground`, и
    /// нигде больше (в `SettingsSyncPayload` её нет нарочно). Строка, а не
    /// enum: варианты знает `Views/Profile/AvatarFrame.swift`.
    /// Пишется дверью `setAvatarFrame(_:)`, не присваиванием.
    @Published var avatarFrame: String?
    /// Значок «Плюс» у имени в ленте/профиле/комментариях — можно выключить
    /// в приватности, не теряя саму подписку. По умолчанию включён: значок
    /// на аккаунте без «Плюса» ничего не покажет, а прятать награду молча —
    /// решение, которое человек должен принять сам, а не получить готовым.
    @Published var showPlusBadge: Bool = true

    /// Выбрать рамку аватара. Дверь, а не присваивание: кроме памяти выбор
    /// обязан доехать до `UserSettingsEntity` (иначе он не переживёт
    /// перезапуск) и до аккаунта (иначе его не увидит никто, кроме владельца
    /// телефона) — ровно та же ошибка, что ловил `selectedVehicleId`.
    func setAvatarFrame(_ raw: String?) {
        let normalized = (raw?.isEmpty == true) ? nil : raw
        guard normalized != avatarFrame else { return }
        avatarFrame = normalized
        // Выбор на этом телефоне — уже ответ: «без рамки» дальше уезжает как
        // «стереть», а не прячется как «ещё не знаю».
        markCosmeticsReconciled(for: TokenStore.shared.accountId)
        saveSettings()
        // `SettingsManager` не главноактёрный целиком, `AuthService` —
        // главноактёрный: тот же хоп, что у `SyncEnqueuer.enqueue` строкой
        // ниже по файлу.
        Task { @MainActor in AuthService.shared.pushPlusCosmetics() }
    }

    /// Тумблер «Значок «Плюс»» из «Приватности». Та же дверь и та же причина.
    func setShowPlusBadge(_ value: Bool) {
        guard value != showPlusBadge else { return }
        showPlusBadge = value
        saveSettings()
        Task { @MainActor in AuthService.shared.pushPlusCosmetics() }
    }

    /// Ответ `/auth/me`: аккаунт — источник правды для этой пары, потому что
    /// он единственный, кто её хранит. `nil` — «сервер молчит» (старая
    /// сборка бэкенда), и тогда локальное не трогается: правило 0.6.7.
    func applyRemotePlusCosmetics(
        avatarFrame remoteFrame: String?, showPlusBadge remoteBadge: Bool?,
        profileBackground remoteBackground: String? = nil
    ) {
        var changed = false
        if let remoteFrame {
            let normalized = remoteFrame.isEmpty ? nil : remoteFrame
            if normalized != avatarFrame { avatarFrame = normalized; changed = true }
        }
        if let remoteBadge, remoteBadge != showPlusBadge {
            showPlusBadge = remoteBadge
            changed = true
        }
        // Фон приезжает отсюда же (0.9.0): своего пула у него нет, и на
        // свежем телефоне он иначе оставался пустым навсегда. Без пуша назад —
        // это значение сервера, его незачем отправлять обратно.
        if let remoteBackground, remoteBackground != profileBackground {
            profileBackground = remoteBackground
        }
        guard changed, let entity = settingsEntity else { return }
        entity.avatarFrame = avatarFrame
        entity.showPlusBadge = showPlusBadge
        persistenceController.save()
    }

    /// Для какого аккаунта телефон уже сверил оформление с сервером (0.9.0).
    /// До сверки пустые фон и рамка — «не знаю», а не «стереть».
    private static let cosmeticsReconciledKey = "com.triptrack.settings.cosmeticsReconciledAccount"

    func cosmeticsReconciled(for accountId: UUID?) -> Bool {
        guard let accountId else { return false }
        return UserDefaults.standard.string(forKey: Self.cosmeticsReconciledKey) == accountId.uuidString
    }

    func markCosmeticsReconciled(for accountId: UUID?) {
        guard let accountId else { return }
        UserDefaults.standard.set(accountId.uuidString, forKey: Self.cosmeticsReconciledKey)
    }

    // User identity (local UUID, persisted in UserSettingsEntity.id)
    @Published private(set) var localUserId: UUID = UUID()

    // Cloud sync toggle. UserDefaults persisted. Default `false` — TripTrack
    // is privacy-first; nothing leaves the device until the user opts in.
    // For existing installs that had it on, `migrateCloudSyncToOptIn()` flips
    // them to false on the upgrade so previously-cached `true` doesn't bypass
    // the new default.
    @Published var cloudSyncEnabled: Bool = UserDefaults.standard.object(forKey: "com.triptrack.settings.cloudSyncEnabled") as? Bool ?? false {
        didSet { UserDefaults.standard.set(cloudSyncEnabled, forKey: "com.triptrack.settings.cloudSyncEnabled") }
    }

    // Profile background identifier (one of ProfileBackground rawValues, "" = default).
    @Published var profileBackground: String = UserDefaults.standard.string(forKey: "com.triptrack.settings.profileBackground") ?? "" {
        didSet { UserDefaults.standard.set(profileBackground, forKey: "com.triptrack.settings.profileBackground") }
    }

    /// A local background selection also changes the public profile. Keep
    /// that write alongside persistence so every picker sends the same update.
    /// The callback lets tests exercise the real profile payload on an isolated
    /// URLSession; normal calls use the cosmetics generation guard.
    func setProfileBackground(
        _ value: String,
        pushCosmetics: @escaping @MainActor () -> Void = { AuthService.shared.pushPlusCosmetics() }
    ) {
        guard value != profileBackground else { return }
        profileBackground = value
        markCosmeticsReconciled(for: TokenStore.shared.accountId)
        Task { @MainActor in pushCosmetics() }
    }

    // Badge id pinned to the profile ("" = none) — shown prominently on the «Я» screen.
    @Published var pinnedBadgeId: String = UserDefaults.standard.string(forKey: "com.triptrack.settings.pinnedBadgeId") ?? "" {
        didSet { UserDefaults.standard.set(pinnedBadgeId, forKey: "com.triptrack.settings.pinnedBadgeId") }
    }

    // MARK: - Profile identity («Мой профиль» hub, 0.6.0)
    //
    // All three are LOCAL ONLY. `ProfileUpdateRequest` carries none of them, so
    // nothing here leaves the device — and the public profile other people see
    // is exactly where canon draws the handle, the flag pill and the bio
    // (Figma 962:405). What the backend still owes, in order:
    //   · `username` on the account + an availability endpoint. Until that
    //     exists `UsernameEditorSheet` is handed a check that always answers
    //     "не удалось проверить", and two accounts can claim the same handle.
    //   · `bio` accepted on /auth/profile-update. It is already RETURNED on
    //     `SocialProfile` (read-only), so only the write half is missing.
    //   · `country` on the account, echoed back on `SocialProfile`.
    // Deliberately UserDefaults and not CoreData: the model already gained a
    // version this release, and a second migration in the same commit buys
    // nothing for three short strings.

    // Handle, stored WITHOUT the leading «@» and already lowercased by the
    // editor. "" = not set.
    @Published var profileUsername: String = UserDefaults.standard.string(forKey: "com.triptrack.settings.profileUsername") ?? "" {
        didSet { UserDefaults.standard.set(profileUsername, forKey: "com.triptrack.settings.profileUsername") }
    }

    // «О себе» — free text, ≤140 chars (capped by the editor). "" = not set.
    @Published var profileBio: String = UserDefaults.standard.string(forKey: "com.triptrack.settings.profileBio") ?? "" {
        didSet {
            UserDefaults.standard.set(profileBio, forKey: "com.triptrack.settings.profileBio")
            if !applyingJournalSnapshot && oldValue != profileBio { profileBioDirty = true; profileJournalRevision &+= 1 }
        }
    }

    private(set) var profileJournalRevision = 0
    private var applyingJournalSnapshot = false
    var profileBioDirty: Bool = (UserDefaults.standard.object(forKey: "profileBioDirty") as? Bool)
        ?? !(UserDefaults.standard.string(forKey: "com.triptrack.settings.profileBio") ?? "").isEmpty {
        didSet { UserDefaults.standard.set(profileBioDirty, forKey: "profileBioDirty") }
    }
    var pinnedTripsDirty: Bool = UserDefaults.standard.bool(forKey: "pinnedTripsDirty") {
        didSet { UserDefaults.standard.set(pinnedTripsDirty, forKey: "pinnedTripsDirty") }
    }
    @Published private(set) var pinnedTripIds: [UUID] =
        (UserDefaults.standard.stringArray(forKey: "profilePinnedTrips") ?? []).compactMap(UUID.init(uuidString:)) {
        didSet { UserDefaults.standard.set(pinnedTripIds.map(\.uuidString), forKey: "profilePinnedTrips") }
    }

    func applyRemoteJournal(bio: String?, pinnedTripIds: [UUID]?, bioProvided: Bool = false) {
        applyingJournalSnapshot = true
        defer { applyingJournalSnapshot = false }
        if !profileBioDirty, bioProvided || bio != nil { profileBio = bio ?? "" }
        if !pinnedTripsDirty, let pinnedTripIds { self.pinnedTripIds = Array(pinnedTripIds.prefix(3)) }
    }

    /// Drops one pin, if it is there (the trip was deleted on this phone).
    func unpinTrip(_ id: UUID) {
        guard pinnedTripIds.contains(id) else { return }
        pinnedTripIds.removeAll { $0 == id }
        pinnedTripsDirty = true
        profileJournalRevision &+= 1
        Task { await AuthService.shared.syncProfileToServer(refreshFeedAfter: false) }
    }

    @discardableResult
    func togglePinnedTrip(_ id: UUID) -> Bool {
        if pinnedTripIds.contains(id) { pinnedTripIds.removeAll { $0 == id } }
        else {
            guard pinnedTripIds.count < 3 else { return false }
            pinnedTripIds.append(id)
        }
        pinnedTripsDirty = true
        profileJournalRevision &+= 1
        Task { await AuthService.shared.syncProfileToServer(refreshFeedAfter: false) }
        return true
    }

    /// Drops pins this phone KNOWS became unfit (now private, a draft, not
    /// finished). A pin whose trip is simply absent stays: a phone without the
    /// cloud library, or before its first pull, does not have the trips that
    /// `/auth/me` pinned on another phone, and clearing them here would wipe
    /// the person's «Витрина» everywhere. The server drops deleted and private
    /// trips from the public answer by itself.
    func reconcilePinnedTrips(_ trips: [Trip]) {
        let known = Dictionary(trips.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let valid = pinnedTripIds.filter { id in
            guard let trip = known[id] else { return true }
            return !trip.isPrivate && !trip.isDraft && trip.endDate != nil
        }
        guard valid != pinnedTripIds else { return }
        pinnedTripIds = valid
        pinnedTripsDirty = true
        profileJournalRevision &+= 1
        Task { await AuthService.shared.syncProfileToServer(refreshFeedAfter: false) }
    }

    func wipeProfileJournal() {
        profileJournalRevision &+= 1
        applyingJournalSnapshot = true
        profileBio = ""
        pinnedTripIds = []
        profileBioDirty = false
        pinnedTripsDirty = false
        applyingJournalSnapshot = false
    }

    // ISO-3166 alpha-2 ("RU"), or one of `CountryChoice`'s sentinels
    // ("WORLD" / "NEUTRAL"). "" = «Не указывать», which is a real answer and
    // not missing data — see `CountryChoice`.
    @Published var profileCountry: String = UserDefaults.standard.string(forKey: "com.triptrack.settings.profileCountry") ?? "" {
        didSet { UserDefaults.standard.set(profileCountry, forKey: "com.triptrack.settings.profileCountry") }
    }

    // How average speed is reported. Default `.overall` = no change for existing
    // users; `.moving` reports distance / driving time (excludes stops & pauses).
    @Published var avgSpeedMode: AvgSpeedMode =
        AvgSpeedMode(rawValue: UserDefaults.standard.string(forKey: "com.triptrack.settings.avgSpeedMode") ?? "") ?? .overall {
        didSet { UserDefaults.standard.set(avgSpeedMode.rawValue, forKey: "com.triptrack.settings.avgSpeedMode") }
    }

    // Opt-IN to showing the user's PUBLIC trips on the website's public globe
    // (account-level; synced to the server via syncProfileToServer, not the
    // settings entity). Default FALSE — privacy-first, nobody is on the globe
    // until they enable it. Local mirror of the server `account.show_on_public_map`;
    // seeded from the login response and reset on sign-out.
    @Published var showOnPublicMap: Bool =
        UserDefaults.standard.object(forKey: "com.triptrack.settings.showOnPublicMap") as? Bool ?? false {
        didSet { UserDefaults.standard.set(showOnPublicMap, forKey: "com.triptrack.settings.showOnPublicMap") }
    }

    // MARK: - Дом (0.6.6)
    //
    // Дом — единственное, что отличает путешествие от поездки: подсказка
    // «Похоже на путешествие» стоит на ночёвке НЕ ДОМА, и без этой точки её
    // нет вовсе. Выводится из истории (`JourneySuggester.inferHome`), но
    // хранится только после того, как человек подтвердил догадку: вывод —
    // предположение, а тут лежит ответ.
    //
    // Двумя числами, а не `Codable`-структурой: `CLLocationCoordinate2D` в
    // UserDefaults не кладётся, а заводить ради двух double архивацию —
    // лишний слой, который сломается молча.
    private static let homeLatitudeKey = "com.triptrack.settings.homeLatitude"
    private static let homeLongitudeKey = "com.triptrack.settings.homeLongitude"
    @Published var homeLocation: CLLocationCoordinate2D? = SettingsManager.storedHome() {
        didSet {
            let d = UserDefaults.standard
            if let home = homeLocation {
                d.set(home.latitude, forKey: SettingsManager.homeLatitudeKey)
                d.set(home.longitude, forKey: SettingsManager.homeLongitudeKey)
            } else {
                d.removeObject(forKey: SettingsManager.homeLatitudeKey)
                d.removeObject(forKey: SettingsManager.homeLongitudeKey)
            }
        }
    }
    /// Ответил ли человек «Да». Тогда вопрос закрыт навсегда: дом известен,
    /// и спрашивать больше не о чем.
    @Published var homeAsked: Bool =
        UserDefaults.standard.bool(forKey: "com.triptrack.settings.homeAsked") {
        didSet { UserDefaults.standard.set(homeAsked, forKey: "com.triptrack.settings.homeAsked") }
    }

    /// Когда человек ответил «Нет». nil — не отвечал.
    ///
    /// Дата, а не флаг «спрашивали»: «нет» раньше гасило подсказки НАВСЕГДА, и
    /// вернуть их было нечем — задать дом руками в 0.6.6 нельзя. А ответ этот
    /// чаще всего про данные, а не про решение: на третьей неделе записи вывод
    /// показывал работу вместо двора, человек честно отвечал «нет» — и терял
    /// всю ветку путешествий до конца жизни приложения. Через месяц ночей
    /// накопится вдвое больше, и вывод будет другим; вопрос стоит задать
    /// снова — но именно через месяц, а не завтра.
    private static let homeDeclinedAtKey = "com.triptrack.settings.homeDeclinedAt"
    @Published var homeDeclinedAt: Date? =
        UserDefaults.standard.object(forKey: SettingsManager.homeDeclinedAtKey) as? Date {
        didSet {
            let d = UserDefaults.standard
            if let at = homeDeclinedAt { d.set(at, forKey: SettingsManager.homeDeclinedAtKey) }
            else { d.removeObject(forKey: SettingsManager.homeDeclinedAtKey) }
        }
    }

    /// Ключ отказа от подсказки. Живёт здесь, а не в экране, который его
    /// пишет: стирать его обязано «Удалить аккаунт», и второй литерал в
    /// `LocalDataWipe` разошёлся бы с первым молча.
    static let dismissedJourneySuggestionKey = "com.triptrack.journeys.dismissedSuggestionTripId"

    /// Стирает всё, что подсказка путешествий запомнила о человеке.
    ///
    /// Зовётся из `LocalDataWipe`. Дом — это домашний АДРЕС с точностью до
    /// двора, а не настройка вроде темы: обещание «безвозвратно, везде» на нём
    /// обязано держаться, даже притом что остальной UserDefaults вайп не
    /// трогает.
    @MainActor
    func wipeJourneyPrivateState() {
        homeLocation = nil   // didSet уберёт обе координаты из UserDefaults
        homeAsked = false
        homeDeclinedAt = nil
        UserDefaults.standard.removeObject(forKey: Self.dismissedJourneySuggestionKey)
    }

    private static func storedHome() -> CLLocationCoordinate2D? {
        let d = UserDefaults.standard
        guard let lat = d.object(forKey: homeLatitudeKey) as? Double,
              let lon = d.object(forKey: homeLongitudeKey) as? Double else { return nil }
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    // Gamification
    @Published var profileXP: Int = 0
    @Published var profileLevel: Int = 1
    @Published var currentStreak: Int = 0
    @Published var bestStreak: Int = 0

    // Auto-record
    @Published var autoRecordMode: AutoRecordMode = .off {
        didSet {
            guard !isLoadingAutoRecord else { return }
            UserDefaults.standard.set(autoRecordMode.rawValue, forKey: "autoRecordMode")
        }
    }
    @Published var autoRecordTrigger: AutoRecordTrigger = .motionOrStereo {
        didSet {
            guard !isLoadingAutoRecord else { return }
            UserDefaults.standard.set(autoRecordTrigger.rawValue, forKey: "autoRecordTrigger")
        }
    }
    @Published var autoStopTimeout: Int = 3 {
        didSet {
            guard !isLoadingAutoRecord else { return }
            UserDefaults.standard.set(autoStopTimeout, forKey: "autoStopTimeout")
        }
    }
    @Published var savedBluetoothDevices: [SavedBluetoothDevice] = [] {
        didSet {
            guard !isLoadingAutoRecord else { return }
            if let data = try? JSONEncoder().encode(savedBluetoothDevices) {
                UserDefaults.standard.set(data, forKey: "savedBluetoothDevices")
            }
        }
    }

    private var isLoadingAutoRecord = false
    private let persistenceController: PersistenceController
    private var settingsEntity: UserSettingsEntity?
    private var settingsEnqueueDebouncer: Timer?
    private var cancellables = Set<AnyCancellable>()
    private let unitStore: UserDefaults

    func scheduleSettingsSync() {
        settingsEnqueueDebouncer?.invalidate()
        settingsEnqueueDebouncer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                SyncEnqueuer.enqueue(SyncOperation(
                    entityType: .settings, entityId: self.localUserId, action: .upload))
            }
        }
    }

    /// - Parameter unitStore: где лежит выбор единиц. В приложении это
    ///   `UserDefaults.standard` — тот же, из которого единицу читает
    ///   `@AppStorage` на экранах. Отдельным параметром он сделан ради тестов:
    ///   свой сьют не переписывает настоящий выбор человека и не дерётся с
    ///   синглтоном за один и тот же ключ (оба подписаны на один пул).
    /// - Parameter regionUnit: догадка по региону телефона. Параметром, а не
    ///   прямым вызовом `DistanceUnit.guessFromRegion()` внутри, чтобы тест
    ///   мог поставить «этот телефон американский», не переучивая симулятор, —
    ///   иначе первый запуск проверялся бы только руками на устройстве, то
    ///   есть не проверялся бы.
    init(persistenceController: PersistenceController = .shared,
         unitStore: UserDefaults = .standard,
         regionUnit: DistanceUnit = .guessFromRegion()) {
        self.persistenceController = persistenceController
        self.unitStore = unitStore
        // Считано ДО `loadSettings()` нарочно: там `seedUnitsAtLaunch` сам
        // положит в `UserDefaults` значение колонки, и после него «ключа не
        // было» уже не отличить от «ключ был».
        let hadChoice = unitStore.string(forKey: Self.distanceUnitKey) != nil
        migrateCloudSyncToOptIn()
        migrateTripsToPrivateByDefault()
        migrateVehicleMapToOptIn()
        migrateArchiveAway()
        loadAutoRecordSettings()
        loadSettings()
        if !hadChoice { seedDistanceUnitFromRegion(regionUnit) }
        // Выбор единиц со второго телефона приезжает пулом прямо в CoreData —
        // мимо всех, кто зовёт `loadSettings()` руками, и мимо `@AppStorage`,
        // из которого экраны его читают. Без этой подписки приехавший выбор
        // лежал бы в базе невидимым до перезапуска приложения: та же причина,
        // по которой на пул подписан `JourneyManager`.
        NotificationCenter.default.publisher(for: .syncPullCompleted)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.reloadUnitsFromStore()
            }
            .store(in: &cancellables)
        persistenceController.migrateUserIdIfNeeded(userId: localUserId)
        loadVehicles()
        // No default vehicle is created. A fresh garage is empty on purpose:
        // the app invented a car nobody had ever driven, gave it a random
        // colour, and left the person to discover it. Trips record fine with
        // no vehicle at all, so there is nothing to stand in for.
        migrateDefaultVehicleName()
    }

    /// Privacy-by-default: trips created before this version were public by
    /// default. Flip every local trip private. Stripping the server copies
    /// (`.unpublish`) requires the user to be signed in — at SettingsManager
    /// init time `AuthService` may not have hydrated yet, so we persist the
    /// IDs and let `AuthService.drainPendingPrivateMigrationUnpublish()`
    /// flush them after sign-in instead of firing a doomed enqueue here.
    /// Архива больше нет — возвращаем в строй всё, что успело в него уехать.
    ///
    /// Без этого машина, убранная в архив до отмены механики, тихо исчезла бы
    /// из выбора при записи: механики нет, а флаг остался. Ровно тот класс
    /// поломки, ради которого архив и переделывали.
    ///
    /// Флаг `isArchived` остаётся в схеме и в синке: выкидывать колонку ради
    /// уборки — менять версию модели и ломать обмен со старыми сборками.
    /// Просто больше никто его не ставит и не читает.
    private func migrateArchiveAway() {
        let key = "com.triptrack.settings.archiveRemovedV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "isArchived == YES")
        if let rows = try? context.fetch(request), !rows.isEmpty {
            for row in rows {
                row.isArchived = false
                row.lastModifiedAt = Date()
                row.syncStatus = SyncStatus.pendingUpload.rawValue
            }
            persistenceController.save()
            loadVehicles()
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Карта маршрутов у машин, заведённых ДО 0.6.4, выключается один раз.
    ///
    /// Обещание дано и в журнале изменений, и во всех двенадцати текстах
    /// магазина, и заметках ревьюеру — а выполнял его только бэкенд, и то
    /// вхолостую: сырой `UPDATE` не трогает `updated_at`, поэтому инкрементный
    /// пул это изменение вниз не отдаёт, а следующий апсерт с телефона
    /// возвращает локальное `true` обратно. То есть на устройстве флаг
    /// оставался включённым, и текст магазина описывал поведение, которое
    /// приложение само же и отменяло.
    ///
    /// Чинится там, где живёт правда для устройства: локально и один раз.
    /// Машины, заведённые ПОСЛЕ обновления, получают карту включённой — их
    /// заводят в версии, где переключатель на виду.
    ///
    /// `syncStatus` намеренно ставится в `pendingUpload`: выключенная карта
    /// должна уехать на сервер, иначе на другом устройстве она останется
    /// включённой, и обещание выполнится только наполовину.
    private func migrateVehicleMapToOptIn() {
        let key = "com.triptrack.settings.vehicleMapOptInV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "mapVisible == YES")
        if let rows = try? context.fetch(request), !rows.isEmpty {
            for row in rows {
                row.mapVisible = false
                row.lastModifiedAt = Date()
                row.syncStatus = SyncStatus.pendingUpload.rawValue
            }
            persistenceController.save()
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    private func migrateTripsToPrivateByDefault() {
        let key = "com.triptrack.settings.privateByDefaultMigrationV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let repo: TripRepository = CoreDataTripRepository(persistenceController: persistenceController)
        let serverSideIds = repo.migrateAllTripsToPrivate()
        if !serverSideIds.isEmpty {
            let strings = serverSideIds.map { $0.uuidString }
            UserDefaults.standard.set(strings, forKey: Self.pendingPrivateMigrationUnpublishKey)
        }
        UserDefaults.standard.set(true, forKey: key)
    }

    /// Key for the UUIDs (as strings) of trips whose server copies still
    /// need unpublishing as part of the privacy-by-default migration. Drained
    /// by `AuthService` after a successful sign-in.
    static let pendingPrivateMigrationUnpublishKey =
        "com.triptrack.settings.pendingPrivateMigrationUnpublish"

    /// One-shot privacy-default migration. Existing installs may have
    /// `cloudSyncEnabled = true` cached in UserDefaults from before TripTrack
    /// switched to opt-in sync. On first launch after the update we force it
    /// to false so no data leaves the device until the user explicitly turns
    /// sync on. The pending sync queue is preserved — re-enabling sync later
    /// resumes from where we stopped. Server-side data (already-uploaded
    /// trips/photos) is untouched; only new pushes are paused.
    private func migrateCloudSyncToOptIn() {
        let key = "com.triptrack.settings.cloudSyncOptInMigrationV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        cloudSyncEnabled = false
        // Re-show the GDPR-style consent next time the user toggles sync on
        // — the contract changed (now strictly opt-in), so prior consent
        // shouldn't carry over silently.
        UserDefaults.standard.set(false, forKey: "com.triptrack.sync.firstToggleShown")
        // Drain any sync ops queued before the migration so we don't fire
        // them off the moment the user re-enables sync from a stale state.
        // SyncQueue is @MainActor; settings init is also called on the main
        // thread during app launch, so the hop is just for actor isolation.
        Task { @MainActor in SyncQueue.shared.clearAll() }
        UserDefaults.standard.set(true, forKey: key)
    }

    // MARK: - Auto-record Settings

    private func loadAutoRecordSettings() {
        isLoadingAutoRecord = true
        defer { isLoadingAutoRecord = false }
        if let raw = UserDefaults.standard.string(forKey: "autoRecordMode"),
           let mode = AutoRecordMode(rawValue: raw) {
            autoRecordMode = mode
        }
        autoRecordTrigger = AutoRecordTrigger.parse(UserDefaults.standard.string(forKey: "autoRecordTrigger"))
        let timeout = UserDefaults.standard.integer(forKey: "autoStopTimeout")
        autoStopTimeout = timeout > 0 ? timeout : 3
        if let data = UserDefaults.standard.data(forKey: "savedBluetoothDevices"),
           let devices = try? JSONDecoder().decode([SavedBluetoothDevice].self, from: data) {
            savedBluetoothDevices = devices
        }
    }

    func isSavedBluetoothDevice(name: String) -> Bool {
        savedBluetoothDevices.contains { $0.name == name }
    }

    func bluetoothDevice(forVehicle vehicleId: UUID) -> SavedBluetoothDevice? {
        savedBluetoothDevices.first { $0.vehicleId == vehicleId }
    }

    /// Магнитола → машина, НО только та, на которую сейчас можно писать.
    ///
    /// Без этой проверки правило «в архив — значит не пишем» обходилось само,
    /// без единого тапа человека: воткнулся в магнитолу архивной машины — и
    /// она молча снова стала активной, потому что оба вызывающих отсюда пишут
    /// результат прямо в сохранённый выбор. Поездка при этом остаётся на той
    /// машине, что активна сейчас, и переназначить её задним числом можно
    /// бесплатно.
    func vehicleId(forDeviceName name: String) -> UUID? {
        let recordableIds = Set(recordableVehicles.map(\.id))
        return savedBluetoothDevices.first {
            $0.name == name && $0.vehicleId.map(recordableIds.contains) == true
        }?.vehicleId
    }

    var hasLinkedRecordableStereo: Bool {
        let recordableIds = Set(recordableVehicles.map(\.id))
        return savedBluetoothDevices.contains {
            $0.vehicleId.map(recordableIds.contains) == true
        }
    }

    func addBluetoothDevice(_ device: SavedBluetoothDevice) {
        if let index = savedBluetoothDevices.firstIndex(where: { $0.uuid == device.uuid }) {
            savedBluetoothDevices[index] = device
            return
        }
        savedBluetoothDevices.append(device)
    }

    func removeBluetoothDevice(uuid: String) {
        savedBluetoothDevices.removeAll { $0.uuid == uuid }
    }

    func removeBluetoothDevice(forVehicle vehicleId: UUID) {
        savedBluetoothDevices.removeAll { $0.vehicleId == vehicleId }
    }

    // MARK: - Settings

    private func loadSettings() {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<UserSettingsEntity> = UserSettingsEntity.fetchRequest()
        request.fetchLimit = 1

        if let entity = try? context.fetch(request).first {
            settingsEntity = entity
            syncFromEntity(entity)
        } else {
            let entity = UserSettingsEntity(context: context)
            entity.id = UUID()
            persistenceController.save()
            settingsEntity = entity
            syncFromEntity(entity)
        }
    }

    private static let vehicleEmojis: Set<String> = ["🏎️", "🚗", "🏍️", "🚙", "🛻", "🚐", "🏁", "⛽"]

    // MARK: - Единицы измерения

    /// Ключи в `UserDefaults`, которыми пользуются `@AppStorage` на экранах.
    ///
    /// Менять их НЕЛЬЗЯ никогда: те же самые строки лежат в колонке
    /// `UserSettingsEntity.distanceUnit` и в поле
    /// `SettingsSyncPayload.distanceUnit`, то есть это контракт и с сервером,
    /// и со вторым телефоном.
    /// Строка одна на весь проект и лежит у типа: два одинаковых литерала в
    /// двух файлах — это два ключа, которые однажды разойдутся на опечатке, а
    /// разъехавшись, они не сломают сборку, а молча потеряют выбор.
    static let distanceUnitKey = DistanceUnit.storageKey
    static let volumeUnitKey = "volumeUnit"

    /// В чём человек считает расстояние ПРЯМО СЕЙЧАС. Нераспознанное значение
    /// (чужой клиент, будущая версия) читается как километры, а не как пустота.
    var distanceUnit: DistanceUnit {
        DistanceUnit(rawValue: unitStore.string(forKey: Self.distanceUnitKey) ?? "") ?? .km
    }

    /// Литры или галлоны НА ВЕСЬ АККАУНТ — и с 0.6.7 гараж этого не
    /// спрашивает и не пишет.
    ///
    /// Объём топлива стал помашинным: он выводится из приборки машины
    /// (`ConsumptionUnit.forDashboard`), потому что настройка тут одна, а
    /// машин в гараже несколько. До 0.6.7 сегмент «л/100 | mpg» на карточке
    /// КОНКРЕТНОЙ машины писал сюда — и американка, заведённая в российском
    /// гараже, переводила в галлоны весь аккаунт, включая второй телефон.
    ///
    /// Колонка и провод остаются: это контракт с сервером
    /// (`SettingsSyncPayload.volumeUnit`), и выкидывать из него ключ — отдельная
    /// работа с бэкендом, а не уборка. Пишущего экрана у него сейчас нет.
    var volumeUnit: VolumeUnit {
        VolumeUnit(rawValue: unitStore.string(forKey: Self.volumeUnitKey) ?? "") ?? .liters
    }

    /// Единственная дверь для записи выбора — по образцу `selectVehicle`.
    ///
    /// Голое присваивание `@AppStorage` меняло только `UserDefaults`, а
    /// `UserSettingsEntity` и пейлоад синка читаются из базы. Ровно поэтому
    /// выбор миль до 0.6.7 не уезжал с телефона ВООБЩЕ: колонка оставалась
    /// пустой, и `APISyncTransport` каждый раз честно слал `"km"`.
    func setDistanceUnit(_ unit: DistanceUnit) {
        unitStore.set(unit.rawValue, forKey: Self.distanceUnitKey)
        saveSettings()
    }

    func setVolumeUnit(_ unit: VolumeUnit) {
        unitStore.set(unit.rawValue, forKey: Self.volumeUnitKey)
        saveSettings()
    }

    /// База → `UserDefaults`. Обратная половина провода: пул кладёт выбор в
    /// колонку, а читают его экраны через `@AppStorage`.
    ///
    /// Нераспознанное значение НЕ записывается: пустая строка или «kilometers»
    /// с чужого клиента молча стёрли бы выбор человека, а так остаётся то, что
    /// стояло.
    private func adoptUnits(from entity: UserSettingsEntity) {
        if let raw = entity.distanceUnit, DistanceUnit(rawValue: raw) != nil {
            unitStore.set(raw, forKey: Self.distanceUnitKey)
        }
        if let raw = entity.volumeUnit, VolumeUnit(rawValue: raw) != nil {
            unitStore.set(raw, forKey: Self.volumeUnitKey)
        }
    }

    /// Перечитать единицы из хранилища. Зовётся по `.syncPullCompleted`.
    func reloadUnitsFromStore() {
        let request: NSFetchRequest<UserSettingsEntity> = UserSettingsEntity.fetchRequest()
        request.fetchLimit = 1
        guard let entity = try? persistenceController.container.viewContext.fetch(request).first else { return }
        settingsEntity = entity
        adoptUnits(from: entity)
    }

    private func syncFromEntity(_ entity: UserSettingsEntity) {
        if let id = entity.id {
            localUserId = id
        }
        let stored = entity.avatarEmoji ?? "😎"
        // Migrate: old vehicle emoji as profile avatar → reset to person emoji
        avatarEmoji = Self.vehicleEmojis.contains(stored) ? "😎" : stored
        themeMode = entity.themeMode ?? "dark"
        language = entity.language ?? "ru"
        fuelConsumption = entity.fuelConsumption
        fuelPrice = entity.fuelPrice
        selectedVehicleId = entity.selectedVehicleId
        avatarFrame = entity.avatarFrame
        showPlusBadge = entity.showPlusBadge
        // Gamification
        profileXP = Int(entity.profileXP)
        profileLevel = Int(entity.profileLevel)
        currentStreak = Int(entity.currentStreak)
        bestStreak = Int(entity.bestStreak)
        seedUnitsAtLaunch(from: entity)
    }

    /// На ЗАПУСКЕ местный выбор сильнее колонки — и это не вкусовщина.
    ///
    /// У `distanceUnit` в схеме стоит `defaultValueString="km"`, и стоит с
    /// первой версии модели. Значит колонка НЕ БЫВАЕТ пустой в проде: она
    /// заполнилась «km» в момент вставки строки, а переписать её было некому —
    /// провод настройки был оборван до 0.6.7. У человека, выбравшего мили,
    /// в `UserDefaults` лежит «miles», в колонке «km», и безусловный
    /// `adoptUnits` на первом же запуске 0.6.7 стёр бы выбор молча, а
    /// следующий `saveSettings()` зацементировал бы потерю в базе и на сервере.
    ///
    /// Поэтому здесь наоборот: есть местный выбор — он ЗАСЕВАЕТСЯ в колонку
    /// (заодно впервые доезжая до сервера); нет — берём из колонки.
    /// Входящее с сервера адоптируется в другом месте (`reloadUnitsFromStore`
    /// по `.syncPullCompleted`), и там оно уже прошло защиту по времени правки
    /// в `applyRemoteSettings`.
    private func seedUnitsAtLaunch(from entity: UserSettingsEntity) {
        if let local = unitStore.string(forKey: Self.distanceUnitKey),
           DistanceUnit(rawValue: local) != nil {
            if entity.distanceUnit != local { entity.distanceUnit = local }
        } else if let raw = entity.distanceUnit, DistanceUnit(rawValue: raw) != nil {
            unitStore.set(raw, forKey: Self.distanceUnitKey)
        }

        if let local = unitStore.string(forKey: Self.volumeUnitKey),
           VolumeUnit(rawValue: local) != nil {
            if entity.volumeUnit != local { entity.volumeUnit = local }
        } else if let raw = entity.volumeUnit, VolumeUnit(rawValue: raw) != nil {
            unitStore.set(raw, forKey: Self.volumeUnitKey)
        }
    }

    /// Первая догадка о единице — по региону телефона, и ровно один раз.
    ///
    /// **Как отличить «не выбирал» от «выбрал километры».** Пикер записывает
    /// ЛЮБОЙ ответ, включая километры (`setDistanceUnit`), поэтому отсутствие
    /// ключа в `UserDefaults` — это и есть «человек не выбирал». Ключ есть —
    /// выбор человека, догадка молчит, даже если в ключе те же километры.
    /// Отличать по значению нельзя: «km» — самый частый осознанный ответ.
    ///
    /// **Почему этого мало и нужна вторая проверка.** У колонки
    /// `UserSettingsEntity.distanceUnit` стоит `defaultValueString="km"` с
    /// первой версии модели, то есть пустой она не бывает и «km» в ней ничего
    /// не значит. А вот «miles» в ней значит много: положить их туда мог
    /// только пул со второго телефона (до 0.6.7 колонку не писал никто), и это
    /// уже НАСТОЯЩИЙ выбор, приехавший чужим путём. К моменту этого вызова
    /// `seedUnitsAtLaunch` уже перенёс колонку в `UserDefaults`, поэтому
    /// достаточно спросить итог: не километры — значит выбор есть, догадка
    /// молчит. Иначе восстановление аккаунта на новом телефоне теряло бы
    /// единицу на каждом запуске.
    ///
    /// Отметку времени догадка НЕ трогает — как и `seedUnitsAtLaunch`: она не
    /// правка человека, и приехавший следом пул обязан её перебить.
    private func seedDistanceUnitFromRegion(_ guess: DistanceUnit) {
        guard distanceUnit == .km, guess != .km else { return }
        unitStore.set(guess.rawValue, forKey: Self.distanceUnitKey)
        settingsEntity?.distanceUnit = guess.rawValue
    }

    func saveSettings() {
        guard let entity = settingsEntity else { return }
        entity.avatarEmoji = avatarEmoji
        entity.themeMode = themeMode
        entity.language = language
        entity.fuelConsumption = fuelConsumption
        entity.fuelPrice = fuelPrice
        entity.selectedVehicleId = selectedVehicleId
        entity.avatarFrame = avatarFrame
        entity.showPlusBadge = showPlusBadge
        // Единицы живут в `UserDefaults` (их читает `@AppStorage` на экранах),
        // а уезжают из колонки. Списываются здесь, а не в сеттере, чтобы любой
        // путь к сохранению донёс их до базы — включая тот, который забудут
        // провести через `setDistanceUnit`.
        entity.distanceUnit = distanceUnit.rawValue
        entity.volumeUnit = volumeUnit.rawValue
        // Отметка времени — то, чем входящий пул отличает свежую правку от
        // своей же старой копии (`applyRemoteSettings`). Её здесь не ставил
        // НИКТО: строка настроек была единственной, у которой `lastModifiedAt`
        // трогал только сервер. Из-за этого локальная правка выглядела вечно
        // прошлогодней — пул её затирал, а сервер на апсерте видел свою
        // собственную дату и отвечал конфликтом.
        entity.lastModifiedAt = Date()
        persistenceController.save()
        scheduleSettingsSync()
    }

    /// Persisting vehicle selection — single source of truth for "which car".
    /// Always use this instead of assigning `selectedVehicleId` directly: a bare
    /// assignment mutates only the in-memory @Published value, but the recording
    /// start path re-reads the vehicle from the *persisted* UserSettingsEntity
    /// (MapViewModel.selectedVehicleId → fetchSettingsEntity). A missing save
    /// there is exactly why Shortcuts/automations and the idle quick-picker
    /// always started with the stale (first) car. Setting + saving here keeps
    /// the two stores in lockstep.
    func selectVehicle(id: UUID?) {
        selectedVehicleId = id
        saveSettings()
    }

    /// На что можно писать ПРЯМО СЕЙЧАС — и единственное место, где это
    /// решается.
    ///
    /// `vehicles` намеренно остаётся неотфильтрованным: через него четыре
    /// экрана достают машину СТАРОЙ поездки (`VehicleDetailView`,
    /// `TripDetailView` дважды, сам гараж), и фильтр там стёр бы историю —
    /// поездка двухлетней давности показала бы «Транспорт удалён».
    /// Фильтровать можно только в точке ПРИМЕНЕНИЯ, то есть здесь.
    ///
    /// Условие ровно одно: машина не продана. Архив из него убран вместе с
    /// самой механикой — «одна активная, остальные в архив» была подготовкой к
    /// монетизации, а не пользой, и заставляла человека руками разбирать
    /// собственный гараж. Машин столько, сколько есть, все рабочие; одна из
    /// них — та, на которую пойдёт следующая поездка.
    var recordableVehicles: [Vehicle] {
        vehicles.filter { !$0.isSold }
    }

    /// Машина, на которую уйдёт СЛЕДУЮЩАЯ поездка, — и единственный ответ на
    /// этот вопрос для всех экранов сразу.
    ///
    /// `nil` тут значит «без транспорта», и это законный выбор человека, а не
    /// сбой: подменять пустой выбор первой попавшейся машиной нельзя, иначе
    /// нажатие «Без транспорта» молча отменяется.
    ///
    /// Отдельно ловится случай, которого не бывает по своей воле: выбранная
    /// машина перестала быть доступной НЕ через этот экран. Синхронизация с
    /// другого устройства пишет `isArchived` прямо в запись машины и выбора не
    /// трогает — без этой проверки поездка уехала бы на архивную машину,
    /// причём гараж в этот момент показывал бы её как активную.
    var activeRecordableVehicleId: UUID? {
        guard let id = selectedVehicleId else { return nil }
        return recordableVehicles.contains { $0.id == id } ? id : nil
    }

    /// Пропускает id, только если на эту машину сейчас можно писать.
    ///
    /// Через это горлышко проходит и «Команды»: ярлык, сохранённый месяц назад,
    /// помнит машину, которую с тех пор убрали в архив, и iOS показывает его
    /// до следующего опроса. Такая поездка запишется без транспорта — назначить
    /// машину задним числом можно бесплатно и в любой момент.
    func recordableVehicleId(_ id: UUID?) -> UUID? {
        guard let id else { return nil }
        // Читаем ЗАПИСЬ, а не список в памяти. Список — снимок, он обновляется
        // только когда его кто-то перечитает, и однажды кто-то этого не
        // сделает: ровно так синк уже проносил архивную машину мимо проверки.
        // Это последний рубеж, он обязан спрашивать у хранилища, а не у копии.
        // Цена — один запрос на старт поездки, раз в несколько часов.
        //
        // Сама выборка живёт в репозитории: вписанная рукой поездка
        // (`TripManager.createManualTrip`) проходит тот же рубеж, а хранилище
        // у неё своё — две копии этого запроса однажды разошлись бы.
        return CoreDataTripRepository(persistenceController: persistenceController)
            .recordableVehicleId(id)
    }

    /// Resolve a vehicle by id. Nil in, nil out.
    ///
    /// This used to fall back to `vehicles.first` for any id it could not
    /// match, which made two different facts look identical: "no vehicle was
    /// chosen" and "the chosen one is gone". Recording without transport is a
    /// first-class state now — falling back would put a car the person did not
    /// pick on their Lock Screen.
    func vehicle(for id: UUID?) -> Vehicle? {
        guard let id else { return nil }
        return vehicles.first { $0.id == id }
    }

    // MARK: - Vehicles

    /// Перечитать список машин — то же, что делает приходящий синк, дописав
    /// запись машины напрямую. Нужен тестам, которым надо воспроизвести именно
    /// этот путь, а не пройти через методы экрана.
    func reloadVehiclesForTesting() { loadVehicles() }

    private func loadVehicles() {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \VehicleEntity.name, ascending: true)]

        // Наградные километры — ОДНОЙ выборкой на весь гараж, а не по машине
        // на карточку: уровень у всех считается от них, и второй проход по
        // поездкам здесь стоил бы столько же, сколько первый.
        let rewardKm = CoreDataTripRepository(persistenceController: persistenceController)
            .rewardKmByVehicle()
        vehicles = (try? context.fetch(request))?
            .compactMap { vehicleFromEntity($0, rewardKm: rewardKm[$0.id ?? UUID()] ?? 0) } ?? []
        healStuckSelection()
    }

    /// Выбор указывает на машину, которая больше не может принимать поездки, —
    /// чиним молча и отдаём слот другой.
    ///
    /// Пустой выбор не трогаем НИКОГДА: `nil` значит «Без транспорта», это
    /// решение человека, а не поломка.
    ///
    /// Случай не выдуманный: продажа машины раньше меняла выбор только в
    /// памяти и не сохраняла его, поэтому на диске он так и остался стоять на
    /// проданной. Пока запись брала выбор на веру, поездки уезжали на неё;
    /// после того как проверка появилась, человек остался вообще без активной
    /// машины — и без единого намёка, почему. Такие данные уже лежат на
    /// устройствах, и вычистить их можно только здесь.
    private func healStuckSelection() {
        guard let id = selectedVehicleId,
              !recordableVehicles.contains(where: { $0.id == id }) else { return }
        selectVehicle(id: recordableVehicles.first?.id)
    }

    private func migrateDefaultVehicleName() {
        let legacyNames: Set<String> = ["Телега", "Telega"]
        guard let first = vehicles.first, legacyNames.contains(first.name) else { return }

        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", first.id as CVarArg)
        request.fetchLimit = 1

        guard let entity = try? context.fetch(request).first else { return }
        let lang = LanguageManager.currentLanguage
        entity.name = AppStrings.defaultVehicleName(lang)
        persistenceController.save()
        loadVehicles()
    }

    /// Returns the new vehicle's id so the caller can select it or follow it
    /// with the fuel figures from the same form submission.
    @discardableResult
    func addVehicle(
        name: String,
        emoji: String,
        avatarStyle: String = VehicleAvatar.defaultStyle,
        type: VehicleType = .car,
        plate: String = "",
        plateVisible: Bool = false,
        visibleToOthers: Bool = true
    ) -> UUID {
        let context = persistenceController.container.viewContext
        let entity = VehicleEntity(context: context)
        let vehicleId = UUID()
        entity.id = vehicleId
        entity.name = name
        entity.avatarEmoji = emoji
        entity.avatarStyle = avatarStyle
        entity.vehicleType = type.rawValue
        entity.plate = plate
        entity.plateVisible = plateVisible
        entity.visibleToOthers = visibleToOthers
        entity.odometerKm = 0
        entity.vehicleLevel = 1
        entity.createdAt = Date()
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: vehicleId, action: .upload))
        }
        return vehicleId
    }

    func deleteVehicle(id: UUID) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)

        if let entity = try? context.fetch(request).first {
            context.delete(entity)
            // Привязка магнитолы к удалённой машине пережила бы саму машину и
            // осталась бы указывать в никуда: `vehicleId(forDeviceName:)` по
            // ней ничего не найдёт, а список привязок будет копить мусор.
            removeBluetoothDevice(forVehicle: id)
            // Снимки машины лежат файлами на диске, а строка про них — без
            // связи с машиной, поэтому каскад их не заберёт: без этой строки
            // фотографии удалённой машины оставались в Documents навсегда, и
            // добраться до них было уже нечем.
            VehiclePhotoStore.deleteAll(of: id)
            VehiclePhotoVisibilityAsk.forget(id)
            persistenceController.save()
            loadVehicles()
            // Удалённая не может остаться выбранной — иначе следующая поездка
            // уйдёт на несуществующий id и покажется «Транспорт удалён».
            if selectedVehicleId == id {
                selectVehicle(id: recordableVehicles.first?.id)
            }
            Task { @MainActor in
                SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .delete))
            }
        }
    }

    /// - Parameter rewardKm: наградные километры ЭТОЙ машины — сумма только
    ///   записанных поездок. Приходит параметром, а не считается здесь:
    ///   выборка одна на весь гараж (`loadVehicles`), и заводить её по разу
    ///   на карточку значило бы читать библиотеку N раз.
    private func vehicleFromEntity(_ entity: VehicleEntity, rewardKm: Double) -> Vehicle? {
        guard let id = entity.id else { return nil }

        // Decode stickers from JSON
        var stickers: [VehicleSticker] = []
        if let json = entity.stickersJSON, !json.isEmpty,
           let data = json.data(using: .utf8),
           let ids = try? JSONDecoder().decode([String].self, from: data) {
            stickers = ids.compactMap { VehicleSticker(rawValue: $0) }
        }

        var v = Vehicle(
            id: id,
            name: entity.name ?? "",
            avatarEmoji: entity.avatarEmoji ?? "🏎️",
            avatarStyle: entity.avatarStyle ?? VehicleAvatar.defaultStyle,
            type: VehicleType(storage: entity.vehicleType),
            plate: entity.plate ?? "",
            plateVisible: entity.plateVisible,
            visibleToOthers: entity.visibleToOthers,
            odometerKm: entity.odometerKm,
            // NSNumber, а не Double: колонка опциональна, и «не заполнено»
            // должно отличаться от «ноль» (ноль — законный пробег новой машины).
            manualOdometerKm: entity.manualOdometerKm?.doubleValue,
            rewardOdometerKm: rewardKm,
            // Derived, not read. The stored column was written by the old
            // ten-rung curve, so every vehicle that existed before this change
            // carries a number that no longer means anything — and the level
            // is a function of the mileage, so there is nothing to store.
            // The column stays for the sync payload's sake.
            //
            // От НАГРАДНЫХ километров, а не от одометра (0.8.0): вписанная
            // рукой поездка идёт в пробег, но не в уровень — см.
            // `Trip.rewardKm`.
            level: VehicleLevelSystem.level(for: rewardKm),
            stickers: stickers,
            createdAt: entity.createdAt ?? Date(),
            cityConsumption: entity.cityConsumption,
            highwayConsumption: entity.highwayConsumption,
            fuelPrice: entity.fuelPrice,
            fuelCurrency: entity.fuelCurrency ?? FuelCurrency.current
        )
        // Поля паспорта присваиваются ОТДЕЛЬНО, а не аргументами инициализатора:
        // с ними одно выражение перестало проверяться по типам за разумное
        // время («unable to type-check this expression in reasonable time»).
        // Разбиение — не стилевая прихоть, а условие сборки.
        // Приборка — сюда же и по той же причине. Нераспознанное значение
        // (машина приехала с клиента, который знает четвёртую единицу)
        // показывается как «как в приложении»: печатать в единице, которой
        // этот бинарник не знает, всё равно нечем. Сама строка в базе при этом
        // остаётся нетронутой — её не перезапишет никто, кроме человека.
        v.dashboardUnits = DashboardUnits.parse(entity.dashboardUnits) ?? .app
        // Электро и гибриды (0.8.3). Тип двигателя — тем же приёмом, что
        // приборка строкой выше: нераспознанное значение читается как
        // «топливо» (ответ всех машин до 0.8.3), а сама строка в базе остаётся
        // нетронутой — её не перезапишет никто, кроме человека.
        v.powertrain = Powertrain.parse(entity.powertrain) ?? .fuel
        v.electricConsumption = entity.electricConsumption
        v.electricityPrice = entity.electricityPrice
        v.electricRangeKm = entity.electricRangeKm
        v.cardStyle = entity.cardStyle
        v.drive2URL = entity.drive2URL
        v.modTags = VehicleModTags.decodeJSON(entity.modTagsJSON)
        v.paintFinish = entity.paintFinish
        v.mods = VehicleMod.decodeJSON(entity.modsJSON)
        v.catalogModelId = entity.catalogModelId
        v.catalogGenerationId = entity.catalogGenerationId
        v.catalogVariantId = entity.catalogVariantId
        v.about = entity.about ?? ""
        v.make = entity.make ?? ""
        v.model = entity.model ?? ""
        v.year = Int(entity.year)
        v.bodyType = entity.bodyType ?? ""
        v.photosVisible = entity.photosVisible
        v.mapVisible = entity.mapVisible
        v.isArchived = entity.isArchived
        v.soldAt = entity.soldAt
        return v
    }

    /// Записать пробег с приборной панели. `nil` стирает значение и возвращает
    /// карточку к треканному числу.
    ///
    /// Уровень машины НЕ пересчитывается: он считается от треканного пробега,
    /// иначе уровни раздавались бы за цифру, набранную на клавиатуре.
    func setManualOdometer(vehicleId: UUID, km: Double?) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", vehicleId as CVarArg)
        guard let entity = try? context.fetch(request).first else { return }
        entity.manualOdometerKm = km.map { NSNumber(value: max(0, $0)) }
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        // Как у остальных мутаторов машины: без этого значение уезжало бы
        // только на следующем запуске, через восстановление зависших сущностей.
        Task { @MainActor in
            SyncEnqueuer.enqueue(
                SyncOperation(entityType: .vehicle, entityId: vehicleId, action: .update))
        }
        loadVehicles()
    }

    /// The identity half of the form: everything the person typed or picked
    /// that is not a fuel figure. One write, one sync operation.
    /// Марка, модель, год и кузов — поля паспорта (0.6.4).
    ///
    /// Отдельной функцией, а не аргументами `updateVehicleIdentity`: та уже
    /// принимает семь параметров и отвечает за то, КАК машина выглядит и кому
    /// видна, а это — что она такое. Плюс её вызывают из мест, которым про
    /// каталог знать незачем.
    func updateVehiclePassport(
        id: UUID, make: String, model: String, year: Int, bodyType: String,
        about: String = ""
    ) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        guard let entity = try? context.fetch(request).first else { return }
        entity.make = make
        entity.model = model
        // 0 — «не указан»: год не бывает нулевым, и опционал протёк бы в каждую
        // подпись. Заведомо неправдоподобные значения не сохраняем — пустое
        // поле честнее, чем «1» в паспорте.
        entity.year = (year >= 1900 && year <= 2100) ? Int32(year) : 0
        entity.bodyType = bodyType
        entity.about = about
        entity.lastModifiedAt = Date()
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
        }
    }

    func updateVehicleGarage(id: UUID, drive2URL: String? = nil, modTags: [String]? = nil,
                             paintFinish: VehicleFinish? = nil, mods: [VehicleMod]? = nil,
                             catalogModelId: String? = nil, catalogGenerationId: String? = nil,
                             catalogVariantId: String? = nil) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        guard let entity = try? context.fetch(request).first else { return }
        if let drive2URL { entity.drive2URL = Drive2Link(drive2URL)?.url.absoluteString ?? "" }
        if let modTags { entity.modTagsJSON = VehicleModTags.encodeJSON(modTags) }
        if let paintFinish { entity.paintFinish = paintFinish.rawValue }
        if let catalogModelId { entity.catalogModelId = catalogModelId }
        if let catalogGenerationId { entity.catalogGenerationId = catalogGenerationId }
        if let catalogVariantId { entity.catalogVariantId = catalogVariantId }
        if let mods { entity.modsJSON = VehicleMod.encodeJSON(Array(mods.prefix(VehicleMod.limit))) }
        entity.lastModifiedAt = Date()
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
        }
    }

    /// Архив и продажа — РАЗНЫЕ состояния, и намеренно двумя функциями.
    ///
    /// «Не активна» значит «машина твоя, просто новые поездки идут не на неё».
    /// «Продана» значит «владелец сменился, биография заморожена»: записать на
    /// такую машину поездку — приписать чужую дорогу своему паспорту. Поэтому
    /// активной проданную сделать нельзя, пока продажу не отменили.
    func setVehicleSold(id: UUID, soldAt: Date?) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        guard let entity = try? context.fetch(request).first else { return }
        entity.soldAt = soldAt
        entity.lastModifiedAt = Date()
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        // Активной проданная быть не может: следующая запись ушла бы на чужую
        // машину. Снимаем выбор молча — альтернатива это диалог посреди
        // подтверждения продажи.
        persistenceController.save()
        loadVehicles()
        // ПОСЛЕ loadVehicles и через selectVehicle, а не голым присваиванием:
        // запись читает выбор из СОХРАНЁННОЙ UserSettingsEntity, а голое
        // присваивание меняло только @Published. Из-за этого следующая после
        // продажи поездка уходила ровно на проданную машину — то самое, ради
        // чего эти три строки и были написаны.
        if soldAt != nil {
            removeBluetoothDevice(forVehicle: id)
            if selectedVehicleId == id {
                selectVehicle(id: recordableVehicles.first?.id)
            }
        }
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
        }
    }

    /// Четыре оси видимости машины (экран 13). Отдельно от
    /// `updateVehicleIdentity`: та про то, как машина ВЫГЛЯДИТ, а это про то,
    /// кому она видна, и меняется с другого экрана и по другому поводу.
    func updateVehicleVisibility(
        id: UUID, visibleToOthers: Bool, plateVisible: Bool,
        mapVisible: Bool, photosVisible: Bool
    ) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        guard let entity = try? context.fetch(request).first else { return }
        entity.visibleToOthers = visibleToOthers
        entity.plateVisible = plateVisible
        entity.mapVisible = mapVisible
        entity.photosVisible = photosVisible
        entity.lastModifiedAt = Date()
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
        }
    }

    func updateVehicleIdentity(
        id: UUID,
        name: String,
        emoji: String,
        type: VehicleType,
        plate: String,
        plateVisible: Bool,
        visibleToOthers: Bool,
        // No default. A caller that says nothing about the silhouette is not
        // asking for a saloon, but the assignment below cannot tell the
        // difference — and a defaulted argument makes that a silent data loss
        // the compiler is happy with. Required, so forgetting it is an error
        // rather than a vehicle quietly turning back into a car.
        avatarStyle: String
    ) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        guard let entity = try? context.fetch(request).first else { return }
        entity.name = name
        entity.avatarEmoji = emoji
        entity.avatarStyle = avatarStyle
        entity.vehicleType = type.rawValue
        // A type that cannot carry a plate keeps none: switching a car to a
        // bicycle must not leave a hidden plate behind in the database.
        entity.plate = type.hasPlate ? plate : ""
        entity.plateVisible = type.hasPlate ? plateVisible : false
        entity.visibleToOthers = visibleToOthers
        // Правка человека взводит `pendingUpload` и двигает `lastModifiedAt`
        // — как у паспорта и приборки. Без флага приехавший пул считает машину
        // синхронизированной и кладёт поверх серверное значение, а гейт
        // `!hasLocalEdits` в `applyRemoteVehicle` оказывается мёртвым: его
        // некому взвести.
        //
        // Здесь цена промаха выше всего: `plateVisible` и `visibleToOthers` —
        // это приватные решения человека, и гейт для них написан с причиной
        // («вернувшееся название машины — досада, вернувшаяся видимость —
        // утечка»), но взводить его было некому.
        entity.lastModifiedAt = Date()
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
        }
    }

    /// Записать, в чём показывает приборка этой машины.
    ///
    /// Ничего не пересчитывает и ничего не переписывает: хранение метрическое,
    /// 142 000 километров остаются теми же километрами — меняется только
    /// единица, в которой их печатают и вводят. (Мы здесь третьи: Fleetio
    /// ПЕРЕИМЕНОВЫВАЕТ число, Fuelly ПЕРЕСЧИТЫВАЕТ заправки, и обоим пришлось
    /// написать про это предупреждение. Своё поведение надо называть вслух —
    /// подпись в подвале пикера.)
    ///
    /// `pendingUpload` + операция в очереди — как у ручного пробега. Без
    /// первого приехавший пул считает машину «синхронизированной» и молча
    /// кладёт поверх серверное значение; без второй выбор уедет в лучшем
    /// случае на следующем запуске, через восстановление зависших сущностей.
    func setDashboardUnits(vehicleId: UUID, _ units: DashboardUnits) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", vehicleId as CVarArg)
        request.fetchLimit = 1
        guard let entity = try? context.fetch(request).first else { return }
        entity.dashboardUnits = units.rawValue
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(
                SyncOperation(entityType: .vehicle, entityId: vehicleId, action: .update))
        }
    }

    /// Фон карточки машины — косметика «Плюса» (0.8.0). Отдельной дверью, как
    /// `setDashboardUnits`: своя строка в очереди синка на своё изменение, и
    /// смена фона не тащит за собой правку имени и типа.
    func setCardStyle(vehicleId: UUID, _ style: VehicleCardStyle) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", vehicleId as CVarArg)
        request.fetchLimit = 1
        guard let entity = try? context.fetch(request).first else { return }
        // Пустая строка — «без фона»: в базе это `nil`, а не "", чтобы
        // «ничего не выбрано» имело один вид, а не два.
        entity.cardStyle = style == .none ? nil : style.rawValue
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(
                SyncOperation(entityType: .vehicle, entityId: vehicleId, action: .update))
        }
    }

    func updateVehicleCurrency(id: UUID, symbol: String) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        guard let entity = try? context.fetch(request).first else { return }
        entity.fuelCurrency = symbol
        // Правка человека взводит `pendingUpload` и двигает `lastModifiedAt`
        // — как у паспорта и приборки. Без флага приехавший пул считает машину
        // синхронизированной и кладёт поверх серверное значение, а гейт
        // `!hasLocalEdits` в `applyRemoteVehicle` оказывается мёртвым: его
        // некому взвести.
        entity.lastModifiedAt = Date()
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
        }
    }

    func renameVehicle(id: UUID, name: String) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        if let entity = try? context.fetch(request).first {
            entity.name = name
            persistenceController.save()
            loadVehicles()
            Task { @MainActor in
                SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
            }
        }
    }

    func updateVehicleAvatar(id: UUID, emoji: String) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        if let entity = try? context.fetch(request).first {
            entity.avatarEmoji = emoji
            persistenceController.save()
            loadVehicles()
            Task { @MainActor in
                SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
            }
        }
    }

    func updateVehicleFuel(id: UUID, city: Double, highway: Double, price: Double) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        if let entity = try? context.fetch(request).first {
            entity.cityConsumption = city
            entity.highwayConsumption = highway
            entity.fuelPrice = price
        // Правка человека взводит `pendingUpload` и двигает `lastModifiedAt`
        // — как у паспорта и приборки. Без флага приехавший пул считает машину
        // синхронизированной и кладёт поверх серверное значение, а гейт
        // `!hasLocalEdits` в `applyRemoteVehicle` оказывается мёртвым: его
        // некому взвести.
            entity.lastModifiedAt = Date()
            entity.syncStatus = SyncStatus.pendingUpload.rawValue
            persistenceController.save()
            loadVehicles()
            Task { @MainActor in
                SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
            }
        }
    }

    /// Записать тип двигателя. Своя дверь, как у `setDashboardUnits`, и по той
    /// же причине: своя строка в очереди синка на своё изменение.
    ///
    /// Введённые числа при смене типа НЕ стираются (спека §2.4): гибрид,
    /// ставший «Топливом», хранит свои киловатт-часы, и возврат к гибриду
    /// возвращает их. Стирать их значило бы наказывать человека за то, что он
    /// нажал не туда и нажал обратно.
    func setPowertrain(vehicleId: UUID, _ powertrain: Powertrain) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", vehicleId as CVarArg)
        request.fetchLimit = 1
        guard let entity = try? context.fetch(request).first else { return }
        entity.powertrain = powertrain.rawValue
        entity.syncStatus = SyncStatus.pendingUpload.rawValue
        persistenceController.save()
        loadVehicles()
        Task { @MainActor in
            SyncEnqueuer.enqueue(
                SyncOperation(entityType: .vehicle, entityId: vehicleId, action: .update))
        }
    }

    /// Записать расход электричества, цену киловатт-часа и запас хода.
    ///
    /// Близнец `updateVehicleFuel`: те же три шага и та же очередь. Числа
    /// приходят УЖЕ нормализованными — киловатт-часы на сотню километров и
    /// цена за киловатт-час; мили на киловатт-час превращает в них
    /// `ElectricUnit` на границе разбора поля, а не эта функция.
    func updateVehicleEnergy(id: UUID, consumption: Double, price: Double, rangeKm: Double) {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        if let entity = try? context.fetch(request).first {
            entity.electricConsumption = consumption
            entity.electricityPrice = price
            entity.electricRangeKm = rangeKm
            entity.syncStatus = SyncStatus.pendingUpload.rawValue
            persistenceController.save()
            loadVehicles()
            Task { @MainActor in
                SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
            }
        }
    }

    func reloadFromCoreData() {
        loadSettings()
        loadVehicles()
    }

    func reloadGamificationState() {
        if let entity = settingsEntity {
            profileXP = Int(entity.profileXP)
            profileLevel = Int(entity.profileLevel)
            currentStreak = Int(entity.currentStreak)
            bestStreak = Int(entity.bestStreak)
        }
        loadVehicles()
    }

    /// Called by the app's reward entry points after CoreData has saved.
    /// Keeping network/UI work here leaves an injected GamificationManager
    /// independent of the singleton store (including in-memory backfills).
    @MainActor
    func earnedProgressDidChange() {
        reloadGamificationState()
        scheduleSettingsSync()
        Task { await AuthService.shared.syncProgressToServer() }
    }

    /// Read the saved rewards, not the UI mirror. Rewards and backfills write
    /// CoreData directly; the profile screen may not have opened since then.
    func profileProgressForSync() -> ProfileProgress? {
        let request: NSFetchRequest<UserSettingsEntity> = UserSettingsEntity.fetchRequest()
        request.fetchLimit = 1
        guard let entity = try? persistenceController.container.viewContext.fetch(request).first else { return nil }
        settingsEntity = entity
        profileXP = Int(entity.profileXP)
        profileLevel = max(Int(entity.profileLevel), LevelSystem.level(for: profileXP))
        currentStreak = Int(entity.currentStreak)
        bestStreak = Int(entity.bestStreak)
        return ProfileProgress(entity: entity)
    }

    /// Account progress is available even with Cloud Sync off. Merge only
    /// earned progress: a stale account must never lower this phone, and a
    /// missing XP field on an older server must never invent XP locally.
    func applyRemoteProfileProgress(level: Int?, xp: Int?) {
        let request: NSFetchRequest<UserSettingsEntity> = UserSettingsEntity.fetchRequest()
        request.fetchLimit = 1
        guard let entity = try? persistenceController.container.viewContext.fetch(request).first else { return }
        let mergedXP = max(entity.profileXP, Int64(xp ?? 0))
        let mergedLevel = max(Int(entity.profileLevel), level ?? 1,
                              LevelSystem.level(for: Int(mergedXP)))
        if mergedXP != entity.profileXP || mergedLevel != Int(entity.profileLevel) {
            entity.profileXP = mergedXP
            entity.profileLevel = Int32(clamping: mergedLevel)
            persistenceController.save()
        }
        _ = profileProgressForSync()
    }
}
