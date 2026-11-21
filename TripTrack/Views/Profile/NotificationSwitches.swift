import SwiftUI
import OSLog

private let notifSwitchLog = Logger(subsystem: "com.triptrack", category: "settings")

// MARK: - Notification switches

struct NotificationSwitchesResponse: Decodable {
    let notifyReactions: Bool
    let notifyFollows: Bool
    /// Optional: some deployed backends predate the comments and companions
    /// rollouts and don't return these keys. Missing = server default (true).
    let notifyComments: Bool?
    let notifyWeeklyRecap: Bool
    let notifyCompanions: Bool?
    /// 0.7.0. Оба ключа опциональны: сервер, задеплоенный до этой версии, их
    /// не шлёт — и отсутствие `isAdmin` значит «не админ», то есть карточки
    /// нет. Молчание никогда не выдаёт админские права.
    let isAdmin: Bool?
    let notifyNewAccounts: Bool?
}

struct NotificationSwitchesUpdate: Encodable {
    let notifyReactions: Bool
    let notifyFollows: Bool
    let notifyComments: Bool
    let notifyWeeklyRecap: Bool
    let notifyCompanions: Bool
    /// Уезжает всегда, у кого угодно: сервер пишет его ТОЛЬКО админу, а
    /// у остальных молча игнорирует (см. план 0.7.0). Условная отправка
    /// потребовала бы второй формы пейлоада ради ключа, который и так
    /// никому не вредит.
    let notifyNewAccounts: Bool
}

/// The «Уведомления» master canon puts in Настройки, over the same
/// `/auth/notification-prefs` payload the detailed screen edits (Входящие →
/// ⚙). It is the server's, not the device's: iOS permission is separate and
/// stays where iOS put it.
///
/// «Уведомления» is DERIVED — the server has no master flag, only the five
/// categories, so it is off exactly when all five are. Muting stashes the
/// pre-mute set and puts it back on the way up; without that, one tap on the
/// master flattens a hand-picked selection into "everything on" and the user
/// never learns why.
///
/// Four of the five categories are edited one screen over (Входящие → ⚙); the
/// fifth, «Добавление в попутчики», is also offered on «Приватность», which is
/// why this class publishes it. It reads all five either way, so the master can
/// be derived and the untouched ones written back unchanged.
///
/// ONE instance per settings tree: `ProfileView` owns it and hands the same
/// object to `SettingsScreen` and `PrivacySettingsView`, both pages of the «Я»
/// stack since 0.9.6. Two instances would each load, each
/// write all five flags, and the second save would post a stale copy of
/// whatever the first one changed.
@MainActor
final class NotificationSwitches: ObservableObject {
    @Published private(set) var isLoaded = false
    @Published private(set) var master = true

    /// Флаг `is_admin` из ответа сервера. Единственный источник — БД, где его
    /// ставят руками; ни эндпоинта, ни списка email в клиенте нет. `false`
    /// при любом сомнении: старый сервер, ошибка загрузки, гость.
    @Published private(set) var isAdmin = false

    /// «Новые пользователи» — пуш админу о КАЖДОЙ чужой регистрации.
    /// В `master` НЕ входит нарочно: общий выключатель «Уведомления»
    /// обещает тишину про твои события, а это событие чужое, и схлопнуть
    /// их в один тумблер значило бы соврать в обе стороны.
    @Published private(set) var newAccounts = true

    /// Published because «Приватность» edits it (`PrivacySettingsView`). The
    /// other four are not: they belong to the detailed screen (Входящие → ⚙),
    /// and are held here only because the master is DERIVED from all five and
    /// the update payload has to carry them back unchanged.
    @Published private(set) var companions = true
    private var reactions = true
    private var follows = true
    private var comments = true
    private var weeklyRecap = true
    /// Debounced save — flipping the master and then a category collapses
    /// into one POST carrying the final state.
    private var saveTask: Task<Void, Never>?

    private static let preMuteKey = "com.triptrack.settings.notificationsPreMute"

    /// Вставной клиент — чтобы тесты читали тело POST'а с провода через
    /// `MockURLProtocol`, как `CompanionsStore`. В приложении всегда `.shared`.
    private let client: APIClient

    #if DEBUG
    /// `-debug-admin` рисует карточку «Админ» так, как её увидит владелец:
    /// без сервера с `is_admin = true` её не показать ни на симуляторе, ни на
    /// снимке. Компилируется только в debug и в релиз не попадает.
    /// `var`, а не `let`, и только в debug: тестам нужен этот же путь, а
    /// подменить аргументы запуска у работающего прогона нечем.
    static var forcesAdmin = ProcessInfo.processInfo.arguments.contains("-debug-admin")
    #endif

    init(client: APIClient = .shared) {
        self.client = client
        #if DEBUG
        // ТОЛЬКО `isAdmin`. Взводить здесь ещё и `isLoaded` нельзя: `load()`
        // вышел бы на своём `guard`, флаги остались бы дефолтными «всё
        // включено», и первый же щелчок любого тумблера записал бы эти
        // дефолты поверх НАСТОЯЩИХ настроек аккаунта.
        if Self.forcesAdmin { isAdmin = true }
        #endif
    }

    /// Чтение идёт своей задачей, одной на обе страницы. `.task` страницы
    /// отменяется, как только поверх неё пушат следующую (настройки →
    /// приватность), и отмена, пойманная тем же `catch`, что сбой сети,
    /// выдавала дефолты «всё включено» за загруженные: первый же щелчок
    /// тумблера записывал их поверх настоящих флагов аккаунта (ревью 0.9.6).
    private var loading: Task<Void, Never>?
    /// Сессия флагов: ответ, начатый до выхода из аккаунта, на следующую не ложится.
    private var generation = 0

    func load() async {
        guard !isLoaded else { return }
        let task: Task<Void, Never>
        if let loading {
            task = loading
        } else {
            // Поколение фиксируется здесь, а не в `fetch`: задача, созданная до
            // выхода из аккаунта, но начавшаяся после, иначе прочитала бы уже
            // новое поколение и сошла бы за свою.
            let started = generation
            task = Task { await fetch(started) }
            loading = task
        }
        await task.value
    }

    /// Загруженным считается только ответ сервера. Сбой оставляет тумблеры
    /// выключенными (`isEnabled: isLoaded`), и следующий вход спросит снова:
    /// записать нечего, пока неизвестно, что там сейчас.
    private func fetch(_ started: Int) async {
        defer { if started == generation { loading = nil } }
        guard started == generation else { return }
        do {
            let res: NotificationSwitchesResponse = try await client.post(
                APIEndpoint.notificationPrefsGet, body: EmptyRequest())
            guard started == generation else { return }
            apply(res)
            isLoaded = true
        } catch {
            notifSwitchLog.error("notification prefs load failed: \(error.localizedDescription)")
        }
    }

    /// Флаги принадлежат аккаунту, а выход из него возвращает на ту же страницу
    /// настроек: без сброса там оставались админская группа и флаги прежней
    /// сессии, а вход другим аккаунтом с этой же страницы их не перечитывал
    /// (ревью 0.9.6). Неотправленная правка прежнего аккаунта не уходит.
    func forgetAccount() {
        generation += 1
        loading?.cancel()
        loading = nil
        saveTask?.cancel()
        saveTask = nil
        isLoaded = false
        isAdmin = false
        #if DEBUG
        if Self.forcesAdmin { isAdmin = true }
        #endif
        master = true
        newAccounts = true
        companions = true
        reactions = true
        follows = true
        comments = true
        weeklyRecap = true
    }

    func setMaster(_ on: Bool) {
        guard on != master else { return }
        if on {
            let restored = Self.preMuteSet()
            reactions = restored?[0] ?? true
            follows = restored?[1] ?? true
            comments = restored?[2] ?? true
            weeklyRecap = restored?[3] ?? true
            companions = restored?[4] ?? true
        } else {
            UserDefaults.standard.set(
                [reactions, follows, comments, weeklyRecap, companions],
                forKey: Self.preMuteKey
            )
            reactions = false
            follows = false
            comments = false
            weeklyRecap = false
            companions = false
        }
        refreshMaster()
        scheduleSave()
    }

    /// «Добавление в попутчики». Flipping it can move the derived master too —
    /// muting the last live category IS muting the account, and the switch one
    /// screen up has to say so.
    func setCompanions(_ on: Bool) {
        guard on != companions else { return }
        companions = on
        refreshMaster()
        scheduleSave()
    }

    /// «Новые пользователи». Оптимистично — и тем же отложенным POST'ом,
    /// что остальные категории; `master` он не трогает.
    func setNewAccounts(_ on: Bool) {
        guard on != newAccounts else { return }
        newAccounts = on
        scheduleSave()
    }

    /// Отсутствие ключа — это «не админ», а не «неизвестно»: карточку,
    /// которую нечем подтвердить, не показываем.
    static func resolveAdmin(_ remote: Bool?) -> Bool {
        #if DEBUG
        return (remote ?? false) || forcesAdmin
        #else
        return remote ?? false
        #endif
    }

    private func refreshMaster() {
        master = reactions || follows || comments || weeklyRecap || companions
    }

    /// The set as it stood before the last mute — nil when there is none, or
    /// when it was written by an older build with a different shape, or when
    /// it is all-off (which cannot be restored: the master would still read
    /// off, and the switch the user just turned on would snap back).
    private static func preMuteSet() -> [Bool]? {
        guard let stored = UserDefaults.standard.array(forKey: preMuteKey) as? [Bool],
              stored.count == 5,
              stored.contains(true) else { return nil }
        return stored
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            await save()
        }
    }

    private func save() async {
        do {
            let res: NotificationSwitchesResponse = try await client.post(
                APIEndpoint.notificationPrefsUpdate,
                body: NotificationSwitchesUpdate(
                    notifyReactions: reactions,
                    notifyFollows: follows,
                    notifyComments: comments,
                    notifyWeeklyRecap: weeklyRecap,
                    notifyCompanions: companions,
                    notifyNewAccounts: newAccounts
                ))
            // Ответ на UPDATE — это состояние, которое сервер СОХРАНИЛ, а оно
            // не обязано совпадать с отправленным: `notifyNewAccounts` у
            // не-админа он молча игнорирует (см. план 0.7.0), и без этой
            // строки экран показывал бы значение, которого в базе нет.
            //
            // Но не поверх более свежей правки: пока запрос был в полёте,
            // человек мог щёлкнуть ещё раз, и `scheduleSave` отменил эту
            // задачу — отменённой ответ уже не принадлежит.
            guard !Task.isCancelled else { return }
            apply(res)
        } catch {
            notifSwitchLog.error("notification prefs save failed: \(error.localizedDescription)")
        }
    }

    /// Единственное место, где ответ сервера становится состоянием экрана —
    /// и у GET, и у UPDATE он одной формы. Две копии этого разбора однажды
    /// разошлись бы на новом ключе.
    private func apply(_ res: NotificationSwitchesResponse) {
        reactions = res.notifyReactions
        follows = res.notifyFollows
        comments = res.notifyComments ?? true
        weeklyRecap = res.notifyWeeklyRecap
        companions = res.notifyCompanions ?? true
        isAdmin = Self.resolveAdmin(res.isAdmin)
        newAccounts = res.notifyNewAccounts ?? true
        refreshMaster()
    }
}
