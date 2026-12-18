import Foundation

enum AppStrings {
    // MARK: - Tabs
    static func feed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feed", ru: "Лента", en: "Feed")
    }
    static func record(_ lang: LanguageManager.Language) -> String {
        tr(lang, "record", ru: "Запись", en: "Record")
    }
    static func regions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "regions", ru: "Места", en: "Places")
    }
    static func profile(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profile", ru: "Профиль", en: "Profile")
    }
    /// Вкладка карты зовётся «Атлас» с 0.7.0: карта — это то, что рисует
    /// Apple, а атлас — то, что человек собрал сам, лист за листом.
    static func tabMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tabMap", ru: "Атлас", en: "Atlas")
    }
    static func tabMe(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tabMe", ru: "Я", en: "Me")
    }

    /// 0.6.8: «Места» в слоте «Групп». Ключ `regions` («Места») остался от
    /// вкладки регионов 0.5 и нигде не читается — не переиспользован нарочно:
    /// старую строку однажды удалят, новая не должна уехать вместе с ней.
    static func tabPlaces(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tabPlaces", ru: "Места", en: "Places")
    }

    // MARK: - Places (0.6.8, Figma 2895:160)
    static func placesEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesEmptyTitle", ru: "Мест пока нет", en: "No places yet")
    }
    /// Одна фраза о том, откуда берутся места: из отметки в поездке. Без
    /// кнопки — в этой версии «сделать местом» руками нельзя, место
    /// рождается само (решение владельца, спека §7).
    static func placesEmptyBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesEmptyBody",
           ru: "Поставьте отметку в поездке — приложение узнает это место в следующий раз и покажет, сколько до него обычно.",
           en: "Mark a spot during a trip — the app will recognise it next time and tell you how long it usually takes to get there.")
    }

    // MARK: - Places · экраны (0.6.8)
    static func placeUnnamed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeUnnamed", ru: "Место без имени", en: "Unnamed place")
    }
    /// «11 проездов · последний 6 сен» — вторая половина.
    static func placeLastPass(_ lang: LanguageManager.Language, date: String) -> String {
        String(format: tr(lang, "placeLastPass", ru: "последний %@", en: "last %@"), date)
    }
    /// «обычно 2:14 от старта» — акцентная строка карточки.
    static func placeUsually(_ lang: LanguageManager.Language, time: String) -> String {
        String(format: tr(lang, "placeUsually", ru: "обычно %@ от старта", en: "usually %@ from the start"), time)
    }
    /// Заголовок карточки. Уточнение «от старта поездки» с 0.7.0 ушло из него
    /// вниз отдельной подписью: одной строкой через точку-разделитель оно
    /// читалось как часть заголовка и заставляло перечитывать.
    /// Заголовок секции «Последний проезд» над «Моими местами» (спека §3.6).
    static func placeLastPassSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeLastPassSection", ru: "Последний проезд", en: "Last pass")
    }

    /// «Вчера · на 7 мин быстрее обычного».
    ///
    /// Подстановки токенами, а не интерполяцией: `tr` для остальных
    /// одиннадцати языков читает ГОТОВУЮ строку из таблиц и значений в момент
    /// вызова получить не может (CLAUDE.md).
    static func placeLastPassFaster(_ lang: LanguageManager.Language,
                                    when: String, delta: String) -> String {
        tr(lang, "placeLastPassFaster",
           ru: "{when} · на {delta} быстрее обычного",
           en: "{when} · {delta} faster than usual")
            .replacingOccurrences(of: "{when}", with: when)
            .replacingOccurrences(of: "{delta}", with: delta)
    }

    /// «Вчера · на 12 мин дольше обычного». Те же слова и тот же цвет, что у
    /// «быстрее»: это наблюдение, а не провал.
    static func placeLastPassSlower(_ lang: LanguageManager.Language,
                                    when: String, delta: String) -> String {
        tr(lang, "placeLastPassSlower",
           ru: "{when} · на {delta} дольше обычного",
           en: "{when} · {delta} longer than usual")
            .replacingOccurrences(of: "{when}", with: when)
            .replacingOccurrences(of: "{delta}", with: delta)
    }

    static func placeUsuallyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeUsuallyTitle", ru: "Обычно занимает", en: "Usually takes")
    }
    /// Подпись под заголовком: от чего отсчитаны минуты.
    static func placeUsuallyCaption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeUsuallyCaption", ru: "от старта поездки", en: "from the trip start")
    }
    /// «от 1 ч 10 мин до 1 ч 30 мин» — разброс проездов одного направления.
    /// Показывается только когда края разошлись (`PlaceUsuallyLine`).
    static func placeUsuallyRange(_ lang: LanguageManager.Language, min: String, max: String) -> String {
        tr(lang, "placeUsuallyRange", ru: "от {min} до {max}", en: "from {min} to {max}")
            .replacingOccurrences(of: "{min}", with: min)
            .replacingOccurrences(of: "{max}", with: max)
    }
    /// «в сторону Джубги» — направление словами, а не голым именем города:
    /// одно имя рядом с временем читается как «это время до города», а оно
    /// от старта поездки.
    static func placeTowards(_ lang: LanguageManager.Language, name: String) -> String {
        tr(lang, "placeTowards", ru: "в сторону {name}", en: "towards {name}")
            .replacingOccurrences(of: "{name}", with: name)
    }
    /// «от старта» внутри строки, со строчной. Своим ключом, а не
    /// `checkpointFromStart(l).lowercased(l)`: у немецкого «Ab Start» строчная
    /// съела бы заглавную у существительного, а это ошибка орфографии, а не
    /// стиля.
    static func placeFromStartInline(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeFromStartInline", ru: "от старта", en: "from start")
    }
    /// Подписи, не награды: опыта и значков места не дают.
    static func placeChipFrequent(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeChipFrequent", ru: "Частый гость", en: "Frequent guest")
    }
    static func placeChipFirst(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeChipFirst", ru: "Первый раз здесь", en: "First time here")
    }
    static func placeTileFirst(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeTileFirst", ru: "первый раз", en: "first time")
    }
    static func placeTileLast(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeTileLast", ru: "последний", en: "last")
    }
    static func placePassesSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placePassesSection", ru: "Проезды", en: "Passes")
    }
    /// Заголовок над плитками дней: не весь список, а пять последних.
    static func placeRecentPasses(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeRecentPasses", ru: "Последние проезды", en: "Recent passes")
    }
    /// «Все 23 проезда» — счётное существительное приходит уже напечатанным.
    static func placeShowAllPasses(_ lang: LanguageManager.Language, passes: String) -> String {
        tr(lang, "placeShowAllPasses", ru: "Все {passes}", en: "All {passes}")
            .replacingOccurrences(of: "{passes}", with: passes)
    }
    /// Заголовок листа переименования. Не «Переименовать» (это ДЕЙСТВИЕ, и
    /// оно уже произошло — лист открыт), а то, что в поле.
    static func placeRenameTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeRenameTitle", ru: "Название места", en: "Place name")
    }
    /// Почему имя можно писать любое: оно личное и адреса не меняет.
    static func placeRenameHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeRenameHint",
           ru: "Название видите только вы — адрес места от него не меняется.",
           en: "Only you see this name — the address of the place stays as it is.")
    }
    /// То же с известным адресом: «…останется прежним: Горячий Ключ».
    static func placeRenameHintAddress(_ lang: LanguageManager.Language, address: String) -> String {
        tr(lang, "placeRenameHintAddress",
           ru: "Название видите только вы. Адрес останется прежним: {address}.",
           en: "Only you see this name. The address stays as it is: {address}.")
            .replacingOccurrences(of: "{address}", with: address)
    }
    /// Вернуть в поле имя, которое дал геокодер.
    static func placeRenameUseAddress(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeRenameUseAddress",
           ru: "Вернуть название по адресу", en: "Use the address as the name")
    }
    /// Подпись под кнопкой удаления: короткая половина `placeDeleteMessage`.
    /// Полный текст остаётся в самом диалоге — здесь он длиннее кнопки.
    static func placeDeleteHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeDeleteHint",
           ru: "Поездки останутся — забудется только история места.",
           en: "Your trips stay — only the place history is forgotten.")
    }
    static func placeRename(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeRename", ru: "Переименовать", en: "Rename")
    }
    static func placeDelete(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeDelete", ru: "Удалить место", en: "Delete place")
    }
    static func placeDeleteTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeDeleteTitle", ru: "Удалить место?", en: "Delete this place?")
    }
    /// Честно про надгробие: отметки живут, история забывается, новая
    /// отметка здесь заведёт место заново (тот же id).
    static func placeDeleteMessage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeDeleteMessage",
           ru: "Отметки останутся в своих поездках, история проездов забудется. Новая отметка здесь заведёт место заново.",
           en: "Checkpoints stay in their trips; the pass history is forgotten. A new checkpoint here will create the place again.")
    }
    static func placeNamePlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeNamePlaceholder", ru: "Название места", en: "Place name")
    }
    /// «Здесь 11 раз» — без порядкового «11-й»: порядковые на тринадцати
    /// языках (род, падеж, суффиксы) — источник ошибок, а «раз» уже переведён.
    static func placeHereTimes(_ lang: LanguageManager.Language, count: Int) -> String {
        let times = "\(formattedCount(count, lang: lang)) \(nounTimes(lang, count))"
        return String(format: tr(lang, "placeHereTimes", ru: "Здесь %@", en: "Here %@"), times)
    }
    static func placeChipUsually(_ lang: LanguageManager.Language, time: String) -> String {
        String(format: tr(lang, "placeChipUsually", ru: "обычно %@", en: "usually %@"), time)
    }
    static func placeNoDirection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeNoDirection", ru: "Без направления", en: "No direction")
    }

    // MARK: - Places · подсказки и объяснение (0.8.0)
    /// Заголовок секции под списком мест. «Похоже» — потому что приложение
    /// догадывается по концам маршрутов, а не знает.
    static func placeSuggestSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeSuggestSection", ru: "Похоже, вы здесь бываете", en: "Looks like you come here")
    }
    /// «3 поездки начинались или заканчивались здесь» — число уже с
    /// просклонённым словом «поездки».
    static func placeSuggestTrips(_ lang: LanguageManager.Language, trips: String) -> String {
        tr(lang, "placeSuggestTrips",
           ru: "{trips} начинались или заканчивались здесь",
           en: "{trips} started or ended here")
            .replacingOccurrences(of: "{trips}", with: trips)
    }
    static func placeSuggestSave(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeSuggestSave", ru: "Сохранить как место", en: "Save as place")
    }
    /// Подсказка без имени: кэш геокодера этот двор ещё не называл.
    /// Координату не пишем — число из семи знаков ничего не объясняет.
    static func placeSuggestUnnamed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placeSuggestUnnamed", ru: "Точка на карте", en: "A spot on the map")
    }
    /// Заголовок карточки «как это работает» — показывается, пока мест почти
    /// нет и подсказать нечего.
    /// «3 места из 5 в периоде» — сколько своих мест попало в выбранное окно
    /// «Атласа». Счётное существительное приходит уже напечатанным.
    static func atlasPlacesInPeriod(_ lang: LanguageManager.Language,
                                    places: String, total: Int) -> String {
        tr(lang, "atlasPlacesInPeriod",
           ru: "{places} из {total} в периоде", en: "{places} of {total} in the period")
            .replacingOccurrences(of: "{places}", with: places)
            .replacingOccurrences(of: "{total}", with: formattedCount(total, lang: lang))
    }
    /// «Места в бете» — тот же значок, что у «Атласа», и тот же повод:
    /// вкладку переделали в 0.8.1 и продолжают дорабатывать.
    static func placesBetaTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesBetaTitle", ru: "Места в бете", en: "Places is in beta")
    }
    static func placesBetaBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesBetaBody",
           ru: "Вкладка ещё меняется: как места узнаются на проезде, что показывает их экран и какие из них приложение предлагает само. Напишите, если что-то здесь работает не так, как вы ждёте.",
           en: "This tab is still changing: how places are recognised on a pass, what their screen shows, and which ones the app suggests on its own. Write if something here does not work the way you expect.")
    }
    /// Одна фраза под заголовком пустой вкладки: чем место отличается от
    /// точки на карте. Без неё экран объяснял, ЧТО нажать, но не зачем.
    static func placesEmptyIntro(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesEmptyIntro",
           ru: "Приложение узнаёт место на каждом проезде и считает, сколько раз вы здесь были.",
           en: "The app recognises a place on every pass and counts how many times you have been there.")
    }
    /// Имя места в карточке-образце. Своих мест ещё нет, и показать нечего —
    /// значит показываем, КАК это выглядит, а не пустоту.
    static func placesExampleName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesExampleName", ru: "Родители", en: "Parents")
    }
    /// Заголовки трёх шагов. Описания у них прежние — `placesHowMark`,
    /// `placesHowTap`, `placesHowSuggest`.
    static func placesHowMarkTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesHowMarkTitle", ru: "Отметьте на ходу", en: "Mark it as you drive")
    }
    static func placesHowTapTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesHowTapTitle", ru: "Отметьте точку на маршруте", en: "Tap a point on the route")
    }
    static func placesHowSuggestTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesHowSuggestTitle", ru: "Или дождитесь подсказки", en: "Or wait for a suggestion")
    }
    static func placesHowTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesHowTitle", ru: "Как появляются места", en: "Where places come from")
    }
    static func placesHowMark(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesHowMark",
           ru: "Кнопка отметки на экране записи — прямо на ходу",
           en: "The checkpoint button while you drive")
    }
    static func placesHowTap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesHowTap",
           ru: "Нажатие на маршрут открытой поездки — отметка встанет на дорогу",
           en: "A tap on an open trip's route drops a checkpoint on the road")
    }
    static func placesHowSuggest(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesHowSuggest",
           ru: "Приложение само предложит двор, куда вы возвращаетесь",
           en: "The app will suggest the spots you keep returning to")
    }
    static func placesOpenLastTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesOpenLastTrip", ru: "Открыть последнюю поездку", en: "Open the last trip")
    }

    // MARK: - Места 0.8.1 (макет «TripTrack · Места»)

    /// Заголовок секции своих мест. Стоит над списком, а число — справа от
    /// него: «сколько их» отвечают один раз, а не в каждой строке.
    static func placesMineSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesMineSection", ru: "Мои места", en: "My places")
    }
    /// «24 места» в шапке — появляется, когда список перестал читаться
    /// целиком с одного экрана.
    static func placesCount(_ lang: LanguageManager.Language, count: Int) -> String {
        "\(formattedCount(count, lang: lang)) \(nounPlaces(lang, count))"
    }
    static func placesViewList(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesViewList", ru: "Список", en: "List")
    }
    static func placesViewMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesViewMap", ru: "Карта", en: "Map")
    }
    static func placesSearchPlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSearchPlaceholder", ru: "Поиск места", en: "Search places")
    }
    /// Вторая строка под «Ничего не нашлось» (состояние 11 спеки «Места v2»).
    /// Единственный совет, который тут уместен: предложить что-то ещё нечего —
    /// ищем по именам мест, и имена пишет сам человек.
    static func placesSearchEmptyHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSearchEmptyHint", ru: "Проверьте написание", en: "Check the spelling")
    }
    /// Подпись на бумаге вместо карты, когда плиток Apple нет (состояние 24).
    /// Про СПИСОК она не говорит ничего нарочно: места локальные, и список,
    /// статистика и экран места от сети не зависят вовсе.
    static func placesOfflineMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesOfflineMap",
           ru: "Карта появится, когда будет сеть",
           en: "The map will appear once you’re online")
    }
    /// Голос скелетона подсказок (состояние 23): «Мои места» уже на экране, а
    /// «Похоже, вы здесь бываете» ещё считается вне главного потока.
    static func placesSuggestLoading(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSuggestLoading", ru: "Подсказки считаются", en: "Finding suggestions")
    }
    /// Заголовок листа сортировки.
    static func placesSortTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSortTitle", ru: "Порядок", en: "Order")
    }
    static func placesSortRecent(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSortRecent", ru: "Недавно", en: "Recent")
    }
    static func placesSortFrequent(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSortFrequent", ru: "Часто", en: "Most visited")
    }
    static func placesSortName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSortName", ru: "По имени", en: "By name")
    }
    /// Группа списка. Тем же словом, что и чип у строки, — иначе человек
    /// решит, что это два разных признака.
    static func placesGroupFrequent(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesGroupFrequent", ru: "Частые гости", en: "Frequent stops")
    }
    static func placesGroupOthers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesGroupOthers", ru: "Остальные", en: "The rest")
    }
    /// Пустой поиск внутри вкладки.
    static func placesSearchEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesSearchEmpty", ru: "Ничего не нашлось", en: "Nothing found")
    }
    /// Новичок: места ещё не заведены, но подсказка уже есть.
    static func placesNoneYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesNoneYet", ru: "Мест пока нет", en: "No places yet")
    }
    static func placesNoneYetBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesNoneYetBody",
           ru: "Сохраните подсказку ниже или отметьте точку в поездке.",
           en: "Save a suggestion below, or drop a checkpoint on a trip.")
    }
    /// Заголовок над списком поездок в состоянии новичка.
    static func placesMarkInTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesMarkInTrip", ru: "Отметить в поездке", en: "Mark it on a trip")
    }
    /// Подпись у примера на пустом экране — чтобы карточку не приняли за
    /// настоящее место.
    static func placesExample(_ lang: LanguageManager.Language) -> String {
        tr(lang, "placesExample", ru: "Пример", en: "Example")
    }

    // MARK: - Groups (coming soon, Figma 117:2265)
    /// Не «скоро»: тизер живёт с 0.6.8, а роадмап сайта держит клубы в
    /// «исследуем, сроков нет». Обещание срока здесь было бы единственным.
    static func groupsComingTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsComingTitle", ru: "Клубы — в планах", en: "Clubs — planned")
    }
    static func groupsComingBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsComingBody",
           ru: "Сообщества по маркам и интересам: Miata, VAG, Dodge, дальнобой, оффроуд. Общие поездки и рейтинги.",
           en: "Communities by make and interest: Miata, VAG, Dodge, trucking, off-road. Group drives and leaderboards.")
    }
    static func groupsNotifyMe(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsNotifyMe", ru: "Уведомить меня", en: "Notify me")
    }
    /// The done state used to say «Вы в списке», which claims a server-side
    /// waitlist — the flag is a local @AppStorage bool with no endpoint
    /// behind it, so the copy now promises only what the app itself does.
    static func groupsNotifyDone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsNotifyDone",
           ru: "Покажем, когда откроем",
           en: "We'll show it when it opens")
    }
    /// The real count, from `/groups/waitlist`. It used to be the literal
    /// «Уже ждут 1 240 человек» printed into the layout — a made-up number
    /// under a button that only set a local flag.
    static func groupsWaitlistCount(_ lang: LanguageManager.Language, count: Int) -> String {
        let n = formattedCount(count, lang: lang)
        let people = nounPeople(lang, count)
        switch lang {
        case .ru: return "Уже ждут \(n) \(people)"
        case .en: return "\(n) \(people) already waiting"
        case .de: return "\(n) \(people) warten bereits"
        case .es: return "Ya esperan \(n) \(people)"
        case .fr: return "\(n) \(people) attendent déjà"
        case .it: return "\(n) \(people) sono già in attesa"
        case .pl: return "Czeka już \(n) \(people)"
        case .id: return "\(n) \(people) sudah menunggu"
        case .tr: return "\(n) \(people) şimdiden bekliyor"
        case .fil: return "\(n) \(people) ang naghihintay"
        case .uk: return "Уже чекають \(n) \(people)"
        case .kk: return "\(n) \(people) күтіп отыр"
        case .pt: return "\(n) \(people) já esperando"
        }
    }

    /// «1 240» / «1,240» — the grouping the rest of the app uses.
    static func formattedCount(_ count: Int, lang: LanguageManager.Language) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = lang.locale
        return f.string(from: NSNumber(value: count)) ?? "\(count)"
    }

    /// Nobody has tapped it yet — an honest invitation instead of «ждут 0».
    static func groupsWaitlistFirst(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsWaitlistFirst", ru: "Вы можете быть первым", en: "You could be the first")
    }

    static func groupsPreviewCTA(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsPreviewCTA", ru: "Посмотреть что будет", en: "See what's coming")
    }
    static func clubsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubsTitle", ru: "Клубы", en: "Clubs")
    }
    /// Хвост подписи строки «Клубы» в профиле: «Уже ждут 6 человек · вы
    /// записаны». Строчная — это фрагмент после точки, не предложение.
    static func clubsRowJoined(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubsRowJoined", ru: "вы записаны", en: "you're on the list")
    }
    static func clubsSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubsSubtitle",
           ru: "Клубы по маркам и интересам",
           en: "Clubs by make and interest")
    }
    static func clubsSoonBadge(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubsSoonBadge", ru: "СКОРО", en: "SOON")
    }
    /// Section label on a club page.
    static func clubPerksTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubPerksTitle", ru: "Что будет в клубе", en: "What the club will have")
    }
    static func clubJoin(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubJoin", ru: "Вступить", en: "Join")
    }
    /// State after tapping «Вступить» on a club that does not exist yet: we
    /// remember it and will say when it opens. Not «Вы участник» — nobody is
    /// a member of anything yet.
    static func clubJoinWaiting(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubJoinWaiting", ru: "Ждёте", en: "Waiting")
    }
    static func clubWaitingCount(_ lang: LanguageManager.Language, count: Int) -> String {
        let n = formattedCount(count, lang: lang)
        switch lang {
        case .ru: return "\(n) ждут"
        case .en: return "\(n) waiting"
        case .de: return "\(n) warten"
        case .es: return "\(n) esperando"
        case .fr: return "\(n) en attente"
        case .it: return "\(n) in attesa"
        case .pl: return "\(n) czeka"
        case .id: return "\(n) menunggu"
        case .tr: return "\(n) bekliyor"
        case .fil: return "\(n) naghihintay"
        case .uk: return "\(n) чекають"
        case .kk: return "\(n) күтуде"
        case .pt: return "\(n) esperando"
        }
    }
    static func clubBeFirst(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubBeFirst", ru: "Пока никто не ждёт", en: "Nobody waiting yet")
    }
    static func clubComingFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubComingFootnote",
           ru: "Пока в планах, без сроков. Вступите — покажем, когда откроем.",
           en: "Planned, no date yet. Join and we'll show it when it opens.")
    }
    /// Shown under the CTA to a signed-out visitor: their place in the queue
    /// is recorded, but a push needs an account to land on.
    static func groupsNotifySignInHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsNotifySignInHint",
           ru: "Войдите, чтобы мы точно смогли прислать уведомление",
           en: "Sign in so we can actually send you that notification")
    }
    static func groupsChipTrucking(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsChipTrucking", ru: "🛻 Дальнобой", en: "🛻 Trucking")
    }
    static func groupsChipOffroad(_ lang: LanguageManager.Language) -> String {
        tr(lang, "groupsChipOffroad", ru: "🏔 Оффроуд", en: "🏔 Off-road")
    }

    // MARK: - Feed
    static func trips(_ lang: LanguageManager.Language) -> String {
        tr(lang, "trips", ru: "поездок", en: "trips")
    }
    static func km(_ lang: LanguageManager.Language) -> String {
        tr(lang, "km", ru: "км", en: "km")
    }
    static func time(_ lang: LanguageManager.Language) -> String {
        tr(lang, "time", ru: "в пути", en: "drive time")
    }
    static func filters(_ lang: LanguageManager.Language) -> String {
        tr(lang, "filters", ru: "Фильтры", en: "Filters")
    }
    static func noTrips(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noTrips", ru: "Пока нет поездок", en: "No trips yet")
    }
    static func goRide(_ lang: LanguageManager.Language) -> String {
        tr(lang, "goRide", ru: "Нажмите чтобы начать", en: "Tap to start")
    }

    // MARK: - Stats labels
    static func stats(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stats", ru: "Статистика", en: "Stats")
    }
    static func avg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avg", ru: "ср. скор.", en: "avg speed")
    }
    static func fuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuel", ru: "топливо", en: "fuel")
    }
    static func cost(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cost", ru: "расход", en: "fuel cost")
    }
    static func maxSpeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "maxSpeed", ru: "Макс. скорость", en: "Max speed")
    }
    static func elevation(_ lang: LanguageManager.Language) -> String {
        tr(lang, "elevation", ru: "набор высоты", en: "elevation")
    }
    static func elevationGain(_ lang: LanguageManager.Language) -> String {
        tr(lang, "elevationGain", ru: "Набор высоты", en: "Elevation gain")
    }
    static func maxAltitude(_ lang: LanguageManager.Language) -> String {
        tr(lang, "maxAltitude", ru: "Макс. высота", en: "Max altitude")
    }
    static func photos(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photos", ru: "Фото", en: "Photos")
    }

    // MARK: - Record
    static func startTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "startTrip", ru: "Начать поездку", en: "Start trip")
    }
    static func slideToStart(_ lang: LanguageManager.Language) -> String {
        tr(lang, "slideToStart", ru: "Сдвиньте", en: "Slide")
    }
    static func readyToRide(_ lang: LanguageManager.Language) -> String {
        tr(lang, "readyToRide", ru: "В путь?", en: "Ready to roll?")
    }

    // MARK: - Recording states (0.6.0)

    /// Shown when a start is refused, so the slider never just springs back
    /// with nothing said.
    static func startRefusedRecovery(_ lang: LanguageManager.Language) -> String {
        tr(lang, "startRefusedRecovery",
           ru: "Сначала закончите с прошлой поездкой",
           en: "Finish with the previous trip first")
    }
    static func startRefusedNoGeo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "startRefusedNoGeo",
           ru: "Нужен доступ к геолокации",
           en: "Location access is required")
    }
    /// Deliberately vague, because the honest answer is that we do not know —
    /// and saying nothing is worse than saying that.
    static func startRefusedUnknown(_ lang: LanguageManager.Language) -> String {
        tr(lang, "startRefusedUnknown",
           ru: "Не получилось начать запись — попробуйте ещё раз",
           en: "Could not start recording — try again")
    }
    /// No fix yet. Starting here records a trip whose beginning is missing,
    /// so the control waits — and says what it is waiting for.
    static func startRefusedNoFix(_ lang: LanguageManager.Language) -> String {
        tr(lang, "startRefusedNoFix",
           ru: "Ждём сигнал GPS — начало поездки не запишется",
           en: "Waiting for GPS — the start of the trip would be lost")
    }
    /// The escape hatch: an underground car park may never give a fix, and
    /// refusing forever is worse than recording a trip that begins late.
    static func startAnyway(_ lang: LanguageManager.Language) -> String {
        tr(lang, "startAnyway", ru: "Всё равно начать", en: "Start anyway")
    }
    /// Label on the start control itself while there is no fix.
    static func slideWaitingForGPS(_ lang: LanguageManager.Language) -> String {
        tr(lang, "slideWaitingForGPS", ru: "Ждём сигнал GPS", en: "Waiting for GPS")
    }
    /// Before the first accepted fix. Distinct from «слабый» on purpose —
    /// waiting for satellites is normal and temporary, a weak signal is a
    /// problem, and showing the alarming one for the ordinary case made the
    /// whole screen look broken.
    static func gpsSearching(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsSearching", ru: "Ищем спутники", en: "Finding GPS")
    }
    static func gpsLegendSearching(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsLegendSearching",
           ru: "Обычно пара секунд — под крышей дольше",
           en: "Usually a couple of seconds — longer under cover")
    }
    static func gpsAccurate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsAccurate", ru: "GPS точный", en: "GPS strong")
    }
    static func gpsMedium(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsMedium", ru: "GPS средний", en: "GPS fair")
    }
    static func gpsWeak(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsWeak", ru: "GPS слабый", en: "GPS weak")
    }
    static func gpsLost(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsLost", ru: "GPS потерян", en: "GPS lost")
    }
    static func gpsLegendAccurate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsLegendAccurate",
           ru: "≤ 10 м · запись идеальна",
           en: "≤ 10 m · perfect recording")
    }
    static func gpsLegendMedium(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsLegendMedium",
           ru: "10–35 м · возможны неточности",
           en: "10–35 m · minor inaccuracies")
    }
    /// С 0.8.1 запись принимает фиксы до 200 м (`FixGate`): трек не рвётся,
    /// а грубеет; пропуски остаются там, где фиксов нет совсем.
    static func gpsLegendWeak(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsLegendWeak", ru: "> 35 м · трек грубее, возможны пропуски", en: "> 35 m · rougher track, possible gaps")
    }
    static func weakSignalTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "weakSignalTitle", ru: "Сигнал слабый", en: "Weak signal")
    }
    static func weakSignalHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "weakSignalHint",
           ru: "На открытой местности точнее",
           en: "More accurate in open areas")
    }
    static func signalLostTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signalLostTitle", ru: "Сигнал GPS потерян", en: "GPS signal lost")
    }
    /// Без сигнала точки не пишутся; прогноз фильтра только рисует линию на
    /// экране. Пропуск закрывает финиш (`PostTripTrackProcessor.fillOpenGaps`),
    /// а дорогу — `RoadGapFiller`, только при сети. «Восстановим» обещало больше.
    static func signalLostHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signalLostHint",
           ru: "Точки сейчас не пишутся. После поездки пропуск соединим линией, при сети — по дороге",
           en: "No points are being recorded. After the trip we'll bridge the gap, along the road when online")
    }
    static func recordingPausedPill(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordingPausedPill", ru: "Запись на паузе", en: "Recording paused")
    }
    static func pauseShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "pauseShort", ru: "ПАУЗА", en: "PAUSED")
    }
    static func pauseAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "pauseAction", ru: "Пауза", en: "Pause")
    }
    static func resumeAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "resumeAction", ru: "Продолжить", en: "Resume")
    }
    /// Ending a recording cannot be undone — the trip closes and a later drive
    /// becomes a separate one. Worth one question.
    static func stopConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stopConfirmTitle", ru: "Завершить поездку?", en: "Finish the trip?")
    }
    static func stopConfirmBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stopConfirmBody",
           ru: "Продолжить эту же запись потом будет нельзя",
           en: "You won't be able to continue this recording later")
    }
    static func stopConfirmAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stopConfirmAction", ru: "Завершить и сохранить", en: "Finish and save")
    }
    /// Offered inside the stop dialog — «стоп» at a petrol station usually
    /// means «wait», and that answer belongs next to the question.
    static func stopConfirmPause(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stopConfirmPause", ru: "Поставить на паузу", en: "Pause instead")
    }
    static func stop(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stop", ru: "Стоп", en: "Stop")
    }
    static func noGeoTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noGeoTitle", ru: "Нет доступа к геолокации", en: "No location access")
    }
    static func noGeoSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noGeoSubtitle",
           ru: "Включите доступ в Настройках",
           en: "Enable access in Settings")
    }
    static func recoveryTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recoveryTitle", ru: "Запись была прервана", en: "Recording was interrupted")
    }
    /// Точки пишутся пачками (раз в 15 с), и пока приложение было закрыто,
    /// ничего не писалось: сохранено до закрытия, а не «весь маршрут».
    static func recoveryBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recoveryBody",
           ru: "Приложение закрылось до того, как вы завершили поездку. Маршрут сохранён до этого момента.",
           en: "The app closed before you finished the trip. Your route is saved up to that point.")
    }
    static func recoveryChip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recoveryChip", ru: "Восстановлено", en: "Recovered")
    }
    static func recoveryContinue(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recoveryContinue", ru: "Продолжить запись", en: "Continue recording")
    }
    static func recoveryFinish(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recoveryFinish", ru: "Завершить и сохранить", en: "Finish and save")
    }
    static func vehiclePickerTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePickerTitle", ru: "Транспорт для поездки", en: "Transport for this trip")
    }
    static func manageInGarage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manageInGarage", ru: "Управлять в Гараже", en: "Manage in Garage")
    }
    static func publishToFeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishToFeed", ru: "Опубликовать в ленту", en: "Publish to feed")
    }
    static func publishToFeedSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishToFeedSubtitle",
           ru: "Поездка появится в общей ленте",
           en: "Your trip will appear in the shared feed")
    }
    static func publishFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishFootnote",
           ru: "Поездки приватны, пока вы не опубликуете их сами.",
           en: "Trips stay private until you publish them yourself.")
    }
    /// The canon's one-line toggle hint. It replaces the two-line
    /// subtitle-plus-footnote on the finish card: both said the same thing at
    /// different lengths, and neither said what the switch does in each
    /// position — which is the only thing you need at that moment.
    static func publishToggleHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishToggleHint",
           ru: "Вкл — увидят все · выкл — только вы",
           en: "On — everyone sees it · off — only you")
    }
    /// Placeholder on the finish card's inline description field.
    static func describeTripPlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "describeTripPlaceholder", ru: "Добавить описание…", en: "Add a description…")
    }
    static func tripFinishedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripFinishedTitle", ru: "Поездка завершена!", en: "Trip finished!")
    }
    static func maxShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "maxShort", ru: "МАКС", en: "MAX")
    }
    static func photoShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoShort", ru: "Фото", en: "Photo")
    }
    static func kmh(_ lang: LanguageManager.Language) -> String {
        tr(lang, "kmh", ru: "км/ч", en: "km/h")
    }
    static func unitMeters(_ lang: LanguageManager.Language) -> String {
        tr(lang, "unitMeters", ru: "м", en: "m")
    }

    // MARK: - Подписи единиц (0.6.7)
    //
    // Три функции, которые зовёт ОДИН `Measure` и больше никто. Так и задумано:
    // подпись обязана приезжать вместе с числом, из того же места и по тому же
    // выбору. Сегодняшний постер — пример обратного: число форматируется на
    // одном экране, подпись дописывается на другом, и они разъезжаются.
    //
    // Строки написаны здесь inline-переключателем на тринадцать языков, а не
    // через `tr` с одиннадцатью таблицами, по той же причине, по которой так
    // устроен `nounTrips`: это не одна строка на язык, а форма,
    // которую выбирает число. Таблица «ключ → строка» такое не выражает.

    /// «км» / «mi» / «миль» — подпись у показанного расстояния.
    ///
    /// Между километром и милей структурная разница, а не подстановка слова:
    /// «км» — символ и не склоняется НИГДЕ, а миля в русском и украинском —
    /// обычное существительное женского рода, и «5 миля» читается как
    /// машинный перевод. Поэтому функция берёт уже показанное число (вместе с
    /// его десятыми) и сама решает форму.
    ///
    /// - Parameters:
    ///   - value: число, которое УЖЕ напечатано рядом, после округления.
    ///   - fractionDigits: сколько десятых у него на экране. Не значение, а
    ///     запись: «2,0» — это дробное число, «2» — целое, и по-русски это
    ///     «2,0 мили» против «2 мили»… совпало, а вот «21,0 мили» против
    ///     «21 миля» уже нет.
    static func unitDistanceShort(
        _ lang: LanguageManager.Language,
        unit: DistanceUnit,
        value: Double,
        fractionDigits: Int
    ) -> String {
        guard unit == .miles else { return km(lang) }
        let form = pluralForm(shown: value, fractionDigits: fractionDigits, lang)
        switch lang {
        case .ru: return plural(form: form, one: "миля", few: "мили", many: "миль")
        case .uk: return plural(form: form, one: "миля", few: "милі", many: "миль")
        // Казахский считает одной формой — как `nounTrips` для него же.
        case .kk: return "миля"
        // Остальные пишут символ, и он не меняется ни от числа, ни от падежа.
        //
        // Оговорка про турецкий и индонезийский: удалённая таблица
        // `unitMilesShort` держала для них «mil» — слово, а не символ, — и у
        // турецкой скорости слово стоит до сих пор («mil/sa» строкой ниже).
        // Здесь оставлен символ, как решено спекой 0.6.7 и как это держит
        // `UnitLabelTests`; те строки на экран не попадали ни разу (мили не
        // работали), так что шипнутого решения за ними нет. Если владелец
        // решит иначе — менять надо ЗДЕСЬ и вместе с тестом, а не в таблицах.
        case .en, .de, .es, .fr, .it, .pl, .pt, .fil, .id, .tr: return "mi"
        }
    }

    /// «км/ч» / «mph» — подпись у показанной скорости.
    ///
    /// Здесь проблемы склонения нет вовсе: mph — символ. Зато есть разнобой в
    /// сокращении часа, и он ровно тот же, что у метрической таблицы рядом
    /// («км/год» в украинском, «км/сағ» в казахском, «km/s» в турецком).
    static func unitSpeedShort(
        _ lang: LanguageManager.Language,
        unit: DistanceUnit
    ) -> String {
        guard unit == .miles else { return kmh(lang) }
        switch lang {
        case .ru: return "миль/ч"
        case .uk: return "миль/год"
        case .kk: return "миль/сағ"
        case .tr: return "mil/sa"
        case .en, .de, .es, .fr, .it, .pl, .pt, .fil, .id: return "mph"
        }
    }

    /// «м» / «ft» / «фута» — подпись у показанной высоты.
    ///
    /// Высота идёт той же настройкой, что и расстояние: «26.2 mi · ↑ 640 m» —
    /// тот же смешанный грех, что «79 mi · 68 км/ч». Пороги бейджей при этом
    /// остаются метрическими — это правила игры, одинаковые для всех.
    static func unitElevationShort(
        _ lang: LanguageManager.Language,
        unit: DistanceUnit,
        value: Double,
        fractionDigits: Int
    ) -> String {
        guard unit == .miles else { return unitMeters(lang) }
        let form = pluralForm(shown: value, fractionDigits: fractionDigits, lang)
        switch lang {
        case .ru: return plural(form: form, one: "фут", few: "фута", many: "футов")
        // Украинский — единственное место, где дробная форма НЕ совпала с
        // формой для двох-чотирьох: «2 фути», но «1,5 фута».
        case .uk: return plural(form: form, one: "фут", few: "фути", many: "футів",
                                fraction: "фута")
        case .kk: return "фут"
        case .en, .de, .es, .fr, .it, .pl, .pt, .fil, .id, .tr: return "ft"
        }
    }

    /// «км» / «mi» — двухбуквенный значок единицы в пикере настроек.
    ///
    /// Четвёртая подпись, и она существует не от хорошей жизни: в кружок 32pt
    /// не влезает слово, а по-русски у мили слово — «миль». Поэтому здесь
    /// символ, а не форма от числа. Но символ ЛОКАЛИЗОВАННЫЙ: у километра он
    /// свой в кириллице, и до 0.6.7 в этом кружке стояло латинское «km» даже
    /// на русском — единственное место в приложении, где километр писался не
    /// по-русски. Слово под значком (`labelFull`) остаётся словом.
    static func unitDistanceBadge(
        _ lang: LanguageManager.Language,
        unit: DistanceUnit
    ) -> String {
        unit == .miles ? "mi" : km(lang)
    }

    // MARK: - Regions
    static func regionsExplored(_ lang: LanguageManager.Language) -> String {
        tr(lang, "regionsExplored", ru: "регионов", en: "regions")
    }
    static func mapExplored(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mapExplored", ru: "исследовано", en: "explored")
    }
    static func unlocked(_ lang: LanguageManager.Language) -> String {
        tr(lang, "unlocked", ru: "открыто", en: "unlocked")
    }
    static func locked(_ lang: LanguageManager.Language) -> String {
        tr(lang, "locked", ru: "Заблокировано", en: "Locked")
    }
    static func view(_ lang: LanguageManager.Language) -> String {
        tr(lang, "view", ru: "Смотреть", en: "View")
    }

    // MARK: - Filters
    static func apply(_ lang: LanguageManager.Language) -> String {
        tr(lang, "apply", ru: "Применить", en: "Apply")
    }
    static func reset(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reset", ru: "Сбросить", en: "Reset")
    }
    static func resetSecondary(_ lang: LanguageManager.Language) -> String {
        tr(lang, "resetSecondary", ru: "Сбросить вторичные", en: "Reset secondary")
    }
    static func all(_ lang: LanguageManager.Language) -> String {
        tr(lang, "all", ru: "Все", en: "All")
    }
    static func region(_ lang: LanguageManager.Language) -> String {
        tr(lang, "region", ru: "Регион", en: "Region")
    }

    // MARK: - Periods
    static func week(_ lang: LanguageManager.Language) -> String {
        tr(lang, "week", ru: "Неделя", en: "Week")
    }
    static func month(_ lang: LanguageManager.Language) -> String {
        tr(lang, "month", ru: "Месяц", en: "Month")
    }
    static func year(_ lang: LanguageManager.Language) -> String {
        tr(lang, "year", ru: "Год", en: "Year")
    }
    static func total(_ lang: LanguageManager.Language) -> String {
        tr(lang, "total", ru: "Всё время", en: "All time")
    }

    // MARK: - Profile / Settings
    static func back(_ lang: LanguageManager.Language) -> String {
        tr(lang, "back", ru: "Назад", en: "Back")
    }
    static func theme(_ lang: LanguageManager.Language) -> String {
        tr(lang, "theme", ru: "Тема", en: "Theme")
    }
    static func lang(_ lang: LanguageManager.Language) -> String {
        tr(lang, "lang", ru: "Язык", en: "Language")
    }
    static func dark(_ lang: LanguageManager.Language) -> String {
        tr(lang, "dark", ru: "Тёмная", en: "Dark")
    }
    static func light(_ lang: LanguageManager.Language) -> String {
        tr(lang, "light", ru: "Светлая", en: "Light")
    }
    static func garage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garage", ru: "Гараж", en: "Garage")
    }
    static func about(_ lang: LanguageManager.Language) -> String {
        tr(lang, "about", ru: "О приложении", en: "About")
    }
    static func developer(_ lang: LanguageManager.Language) -> String {
        tr(lang, "developer", ru: "Разработчик", en: "Developer")
    }
    static func calendar(_ lang: LanguageManager.Language) -> String {
        tr(lang, "calendar", ru: "Календарь", en: "Calendar")
    }
    static func onlyCurrentWeek(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onlyCurrentWeek", ru: "только текущая неделя", en: "only current week")
    }
    static func thisWeek(_ lang: LanguageManager.Language) -> String {
        tr(lang, "thisWeek", ru: "Эта неделя", en: "This Week")
    }
    static func quickStats(_ lang: LanguageManager.Language) -> String {
        tr(lang, "quickStats", ru: "Статистика", en: "Quick stats")
    }
    static func pricePerLiter(_ lang: LanguageManager.Language) -> String {
        let c = FuelCurrency.current
        switch lang {
        case .ru: return "\(c) за литр"
        case .en: return "\(c)/L"
        case .de: return "\(c)/l"
        case .es: return "\(c)/l"
        case .fr: return "\(c)/l"
        case .it: return "\(c)/l"
        case .pl: return "\(c)/l"
        case .id: return "\(c)/l"
        case .tr: return "\(c)/l"
        case .fil: return "\(c)/L"
        case .uk: return "\(c) за літр"
        case .kk: return "\(c)/л"
        case .pt: return "\(c)/l"
        }
    }

    // MARK: - Trip detail
    static func distance(_ lang: LanguageManager.Language) -> String {
        tr(lang, "distance", ru: "Дистанция", en: "Distance")
    }
    static func duration(_ lang: LanguageManager.Language) -> String {
        tr(lang, "duration", ru: "Время", en: "Time")
    }
    static func avgSpeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avgSpeed", ru: "Ср. скорость", en: "Avg speed")
    }
    /// Feed-card metric label (Figma FeedCard 115:72 — «Ср. скор.», the
    /// full «Ср. скорость» overflows the third metric column at 11pt caps).
    static func avgSpeedShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avgSpeedShort", ru: "Ср. скор.", en: "Avg speed")
    }
    static func avgSpeedModeTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avgSpeedModeTitle", ru: "Расчёт средней скорости", en: "Average speed basis")
    }
    static func avgSpeedOverall(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avgSpeedOverall", ru: "Общая", en: "Overall")
    }
    static func avgSpeedMoving(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avgSpeedMoving", ru: "В движении", en: "Moving")
    }
    // Website-globe opt-in (per-user)
    static func publishOnGlobeTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishOnGlobeTitle",
           ru: "Публикация поездок на глобальной карте",
           en: "Publish trips on the global map")
    }
    /// «Анонимизируется» было неправдой: сервер срезает концы
    /// (`anonymize.util.ts`, 500 м) и огрубляет точки, но отдаёт имя автора,
    /// аватар, уровень, название, дату, длительность и скорости.
    static func publishOnGlobeSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishOnGlobeSubtitle",
           ru: "Только публичные поездки. С каждого конца маршрута срезается по 500 м, но рядом видны ваше имя, дата и цифры поездки. Приватные не показываются.",
           en: "Public trips only. 500 m is cut from each end of the route, but your name, the date and the trip's numbers are shown. Private trips are never shown.")
    }
    static func optYes(_ lang: LanguageManager.Language) -> String {
        tr(lang, "optYes", ru: "Да", en: "Yes")
    }
    static func optNo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "optNo", ru: "Нет", en: "No")
    }
    static func noVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noVehicle", ru: "Без транспорта", en: "No transport")
    }
    static func tripVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripVehicle", ru: "Машина поездки", en: "Trip vehicle")
    }
    static func statsToday(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsToday", ru: "сегодня", en: "today")
    }
    static func tripTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripTitle", ru: "Поездка", en: "Trip")
    }
    static func tripsHistory(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripsHistory", ru: "История ваших путешествий", en: "Your trip history")
    }
    static func tripsTab(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripsTab", ru: "Поездки", en: "Trips")
    }
    static func startFirstTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "startFirstTrip",
           ru: "Начните первую поездку чтобы увидеть её здесь",
           en: "Start your first trip to see it here")
    }
    /// «км всего» / «миль всего» — подпись под суммой на экране записи.
    ///
    /// Переехала из таблиц в inline-переключатель вместе с остальными
    /// строками, у которых единица стоит ВНУТРИ слова: порядок слов у языков
    /// разный («км всего» против «total km»), и склейкой из двух кусков он не
    /// собирается. Сама единица — параметр, а не слово.
    ///
    /// Единицу склоняет `Measure` по показанному числу: «1 332 мили всего», а не
    /// «1 332 миль».
    static func totalKm(_ lang: LanguageManager.Language, unitLabel u: String) -> String {
        switch lang {
        case .ru: return "\(u) всего"
        case .en: return "total \(u)"
        case .de: return "\(u) gesamt"
        case .es: return "\(u) en total"
        case .fr: return "\(u) au total"
        case .it: return "\(u) in totale"
        case .pl: return "\(u) łącznie"
        case .pt: return "\(u) no total"
        case .id: return "total \(u)"
        case .tr: return "toplam \(u)"
        case .fil: return "kabuuang \(u)"
        case .uk: return "\(u) усього"
        case .kk: return "барлығы \(u)"
        }
    }
    static func regionsCount(_ lang: LanguageManager.Language) -> String {
        tr(lang, "regionsCount", ru: "регионов", en: "regions")
    }

    // MARK: - Onboarding
    // Two-tone welcome headline (0.6.0): the hook line in text color, the
    // punch line in accent.
    static func onboardingWelcomeTitle1(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingWelcomeTitle1",
           ru: "Вы забудете почти каждую поездку.",
           en: "You'll forget almost every trip.")
    }
    static func onboardingWelcomeTitle2(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingWelcomeTitle2", ru: "TripTrack — нет.", en: "TripTrack won't.")
    }
    static func onboardingWelcomeSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingWelcomeSub",
           ru: "Дневник ваших дорог — маршруты, статистика, расход и гараж. Откройте через год — и вспомните всё.",
           en: "A diary of your roads — routes, stats, fuel and garage. Open it a year from now — and remember everything.")
    }
    static func onboardingPrivacyPill(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingPrivacyPill", ru: "Приватно по умолчанию", en: "Private by default")
    }
    static func onboardingValueTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingValueTitle",
           ru: "Вот как выглядит ваша поездка",
           en: "This is what your trip looks like")
    }
    static func onboardingMockTripTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingMockTripTitle", ru: "Поездка · 16 мая", en: "Trip · May 16")
    }
    // Short uppercase stat label on the onboarding sample card.
    static func onboardingStatAvg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingStatAvg", ru: "Средняя", en: "Avg")
    }
    static func onboardingLocation(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingLocation", ru: "Разрешите геолокацию", en: "Allow location access")
    }
    /// «Данные хранятся на устройстве» было верно лишь без публикации и без
    /// синхронизации; теперь сказано, когда именно поездки уходят на сервер.
    static func onboardingLocationSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingLocationSub",
           ru: "Для записи маршрутов нужен доступ к геолокации. Поездки покидают телефон, только если вы их публикуете или включаете синхронизацию.",
           en: "Location access is needed to record your routes. Trips leave your phone only if you publish them or turn on sync.")
    }
    /// Shown instead of «Разрешить» when the system permission is already
    /// granted — asking again would do nothing (iOS shows the prompt once),
    /// so the button has to say what it will actually do: move on.
    // Canon onboarding screens «Гео "Всегда"» and «Уведомления» — one ask
    // per screen, each explaining what breaks without it.
    static func onboardingBackgroundTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingBackgroundTitle",
           ru: "Запись в фоне",
           en: "Recording in the background")
    }
    // The background step asks for location, then Motion & Fitness. Explain
    // their purpose without choosing an answer on the person's behalf.
    static func onboardingBackgroundSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingBackgroundSub",
           ru: "Геолокация «Всегда» помогает замечать начало поездки, когда приложение закрыто. «Движение и фитнес» определяет движение без постоянной работы GPS. В системных окнах можно разрешить или отклонить доступ.",
           en: "Always location access helps detect drives when the app isn’t open. Motion & Fitness detects movement without continuously running GPS. You can allow or decline each request in the system prompts.")
    }
    static func onboardingBackgroundAllow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingBackgroundAllow", ru: "Разрешить «Всегда»", en: "Allow «Always»")
    }
    static func onboardingNotificationsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingNotificationsTitle", ru: "Будьте в курсе", en: "Stay in the loop")
    }
    static func onboardingNotificationsSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingNotificationsSub",
           ru: "Уведомления о реакциях, подписках и комментариях к вашим поездкам. Включите — и не пропустите отклик.",
           en: "Notifications about reactions, follows and comments on your trips. Turn them on so you don't miss the response.")
    }
    static func onboardingNotificationsEnable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingNotificationsEnable",
           ru: "Включить уведомления",
           en: "Turn on notifications")
    }
    static func onboardingNotNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingNotNow", ru: "Не сейчас", en: "Not now")
    }

    static func onboardingAlreadyGranted(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingAlreadyGranted", ru: "Доступ уже есть", en: "Access already granted")
    }
    static func onboardingContinue(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingContinue", ru: "Дальше", en: "Continue")
    }
    static func onboardingSkipForNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingSkipForNow", ru: "Позже", en: "Not now")
    }

    static func onboardingAllow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "onboardingAllow", ru: "Разрешить", en: "Allow")
    }
    /// Composes the full onboarding consent sentence with clickable Markdown links.
    /// Uses correct Russian declension (instrumental after «соглашаетесь с»).
    static func onboardingConsentMarkdown(
        _ lang: LanguageManager.Language,
        termsURL: String,
        privacyURL: String
    ) -> String {
        // «Соглашаетесь с» / «погоджуєтесь з» требуют творительного падежа;
        // заголовки документов стоят в именительном (`termsOfService`,
        // `privacyPolicy` — их читают кнопки и строки настроек). Это уже
        // чинилось (92fb6214) и сломалось при переносе строк в таблицы, когда
        // формы у ссылок стали общими с заголовками.
        let termsTitle: String
        let privacyTitle: String
        switch lang {
        case .ru: termsTitle = "Условиями использования"; privacyTitle = "Политикой конфиденциальности"
        case .uk: termsTitle = "Умовами використання"; privacyTitle = "Політикою конфіденційності"
        // «akceptujesz» и «қабылдайсыз» — винительный падеж.
        case .pl: termsTitle = "Warunki korzystania"; privacyTitle = "Politykę prywatności"
        case .kk: termsTitle = "Пайдалану шарттарын"; privacyTitle = "Құпиялық саясатын"
        default: termsTitle = termsOfService(lang); privacyTitle = privacyPolicy(lang)
        }
        let terms = "[\(termsTitle)](\(termsURL))"
        let privacy = "[\(privacyTitle)](\(privacyURL))"
        switch lang {
        case .ru: return "Продолжая, вы соглашаетесь с \(terms) и \(privacy)"
        case .en: return "By continuing, you accept our \(terms) and \(privacy)"
        case .de: return "Wenn Sie fortfahren, akzeptieren Sie die \(terms) und die \(privacy)"
        case .es: return "Si continúas, aceptas los \(terms) y la \(privacy)"
        case .fr: return "En continuant, vous acceptez les \(terms) et la \(privacy)"
        case .it: return "Continuando, accetti i \(terms) e l'\(privacy)"
        case .pl: return "Kontynuując, akceptujesz \(terms) i \(privacy)"
        case .id: return "Dengan melanjutkan, Anda menyetujui \(terms) dan \(privacy)"
        case .tr: return "Devam ederek \(terms) ve \(privacy) belgelerini kabul edersiniz"
        case .fil: return "Sa pagpapatuloy, tinatanggap mo ang \(terms) at \(privacy)"
        case .uk: return "Продовжуючи, ви погоджуєтесь з \(terms) і \(privacy)"
        case .kk: return "Жалғастыра отырып, сіз \(terms) және \(privacy) қабылдайсыз"
        case .pt: return "Ao continuar, você aceita os \(terms) e a \(privacy)"
        }
    }

    /// Nominative / standalone title. Use wherever the text stands alone
    /// (button, row in settings, link in the profile).
    static func termsOfService(_ lang: LanguageManager.Language) -> String {
        tr(lang, "termsOfService", ru: "Условия использования", en: "Terms of Service")
    }

    /// Nominative / standalone title.
    static func privacyPolicy(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyPolicy", ru: "Политика конфиденциальности", en: "Privacy Policy")
    }

    // MARK: - Badges
    static func badges(_ lang: LanguageManager.Language) -> String {
        tr(lang, "badges", ru: "Достижения", en: "Badges")
    }
    static func newBadge(_ lang: LanguageManager.Language) -> String {
        tr(lang, "newBadge", ru: "Новое достижение", en: "New badge")
    }
    static func achievementUnlocked(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementUnlocked", ru: "Достижение!", en: "Achievement Unlocked!")
    }
    static func earnedTimes(_ lang: LanguageManager.Language, count: Int) -> String {
        let t = nounTimes(lang, count)
        switch lang {
        case .ru: return "Получено \(count) \(t)"
        case .en: return "Earned \(count) \(t)"
        case .de: return "\(count)-mal erhalten"
        case .es: return "Conseguido \(count) \(t)"
        case .fr: return "Obtenu \(count) \(t)"
        case .it: return "Ottenuto \(count) \(t)"
        case .pl: return "Zdobyte \(count) \(t)"
        case .id: return "Diperoleh \(count) \(t)"
        case .tr: return "\(count) \(t) kazanıldı"
        case .fil: return "Nakuha nang \(count) \(t)"
        case .uk: return "Отримано \(count) \(t)"
        case .kk: return "\(count) \(t) алынды"
        case .pt: return "Conquistado \(count) \(t)"
        }
    }
    static func continueButton(_ lang: LanguageManager.Language) -> String {
        tr(lang, "continueButton", ru: "Продолжить", en: "Continue")
    }

    // MARK: - Regions / Exploration
    static func map(_ lang: LanguageManager.Language) -> String {
        tr(lang, "map", ru: "Карта", en: "Map")
    }
    static func tilesDiscovered(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tilesDiscovered", ru: "УЧАСТКОВ ОТКРЫТО", en: "TILES DISCOVERED")
    }
    // citiesCount / regionsCountLabel deleted — zero callers, and their RU
    // plural forms were wrong («5 города»). Use proper plural helpers if a
    // caller ever appears.

    // MARK: - My Map (0.6.0)

    /// Заголовок экрана — то же слово, что на вкладке: два разных названия
    /// одного места читались бы как два места.
    static func myMapTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myMapTitle", ru: "Атлас", en: "Atlas")
    }
    // The «Маршруты · Территория · Всё» segment is gone on purpose: the canon
    // note on the Карта page reads «Слоёв-переключателей нет» — territory and
    // trips share one layer, and depth comes from zoom instead.

    // MARK: - Бета «Атласа» (0.7.0)

    /// Значок рядом с заголовком. Тот же повод, что был у убранного 15
    /// сентября — «карта ещё дорабатывается», — но теперь про карту, которая
    /// ЗДЕСЬ и есть: редизайн 0.7.0 позади, а доработка нет. См. «Журнал и
    /// карточки» в CLAUDE.md — значок живёт до релизной версии, которая
    /// закроет переделку атласа, и уходит вместе с ней.
    static func atlasBetaChip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "atlasBetaChip", ru: "Бета", en: "Beta")
    }
    /// Заголовок карточки, открытой тапом по значку.
    static func atlasBetaTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "atlasBetaTitle", ru: "Атлас в бете", en: "Atlas is in beta")
    }
    /// Тело карточки: не «извините за баги», а просьба рассказать, что
    /// заметили. На числа и единицы в этом тексте правило CLAUDE.md не
    /// распространяется — их тут нет ни одного.
    static func atlasBetaBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "atlasBetaBody",
           ru: "Этот экран ещё будет переделываться до релизной версии. На "
           + "ошибки и сырой дизайн пока не обращайте внимания — лучше "
           + "расскажите, что заметили и что предложили бы.",
           en: "This screen will keep changing before the release version. "
           + "Don't mind bugs or rough design for now — tell us what you "
           + "noticed and what you'd suggest instead.")
    }

    /// Свёрнутый лист «Атласа»: «1 910 км открыто · 4 региона».
    ///
    /// Не «8 регионов · 12 890 км · 47 поездок», как до 0.7.0: километры
    /// поездок отвечают на вопрос статистики, а лист атласа — на вопрос
    /// «сколько мира я открыл». Сотый проезд по своей улице не открывает
    /// ничего, и число обязано это показывать (`RevealedLayer.openedKm`).
    ///
    /// - Parameter distance: уже собранное `Measure` расстояние ВМЕСТЕ с
    ///   подписью. Строка, а не число: единицу выбирает человек, и склонять
    ///   милю приходится по этому самому числу.
    ///
    /// **Слово стоит ПЕРЕД числом, подписью через двоеточие.** До 23 сентября
    /// оно стояло после («{distance} открыто»), и с километрами это читалось:
    /// «км» — несклоняемое сокращение. С милями вышло «181 миля открыто» —
    /// увидел владелец на устройстве. Согласовать причастие с числом нельзя
    /// одной строкой: у мили три формы («1 миля», «2 мили», «5 миль»), и у
    /// половины языков своя беда — «181 milla abiertos», «181 mila odkryte».
    /// Подпись с двоеточием ни с чем не согласуется вовсе, и это единственная
    /// форма, верная во всех тринадцати.
    static func mapOpenedSummary(
        _ lang: LanguageManager.Language, distance: String, regions: Int
    ) -> String {
        let pattern = tr(lang, "mapOpenedSummary",
                         ru: "Открыто: {distance}", en: "Opened: {distance}")
        let opened = pattern.replacingOccurrences(of: "{distance}", with: distance)
        let r = "\(groupedNumber(regions, lang)) \(nounRegions(lang, regions))"
        return "\(opened) · \(r)"
    }

    /// «Открыто» — то же слово, что в строке итога, только без числа.
    ///
    /// Читается из ТОЙ ЖЕ строки таблицы, а не заводится своей: два написания
    /// одного слова на одном экране однажды разъедутся, и никто этого не
    /// заметит. Все тринадцать написаны одинаково — «Слово: {distance}», —
    /// поэтому голову строки можно просто отрезать по токену.
    static func mapOpenedLabel(_ lang: LanguageManager.Language) -> String {
        let pattern = tr(lang, "mapOpenedSummary",
                         ru: "Открыто: {distance}", en: "Opened: {distance}")
        let head = pattern.components(separatedBy: "{distance}").first ?? ""
        return head.trimmingCharacters(in: CharacterSet(charactersIn: " :\u{00A0}\u{202F}"))
    }

    // MARK: - Печати и загадки на «Атласе» (0.7.0)

    /// «4 знака» — хвост подписи под «Атласом».
    ///
    /// Своей строки в таблицах у него нет нарочно: число и счётное слово
    /// собираются тем же способом, что «4 региона» строкой выше, — иначе
    /// одиннадцать таблиц пришлось бы учить склонять число.
    static func mapSealsCount(_ lang: LanguageManager.Language, count: Int) -> String {
        "\(groupedNumber(count, lang)) \(nounSeals(lang, count))"
    }

    /// «2 загадки рядом» — вторая половина того же хвоста.
    ///
    /// «Рядом» — отдельной строкой с токеном `{count}`, а не приклеенным
    /// словом: место наречия в предложении у каждого языка своё, а число со
    /// счётным словом уже собрано.
    static func mapRiddlesNear(_ lang: LanguageManager.Language, count: Int) -> String {
        let counted = "\(groupedNumber(count, lang)) \(nounRiddles(lang, count))"
        return tr(lang, "mapRiddlesNear", ru: "{count} рядом", en: "{count} nearby")
            .replacingOccurrences(of: "{count}", with: counted)
    }

    /// Строка под «?» на тумане, пока бандла загадок нет.
    ///
    /// Настоящая строка у каждой загадки СВОЯ и приезжает по её типу
    /// («Где-то в этом круге дорога упирается в море»); эта — общий ответ на
    /// тот же вопрос, и её место займёт `riddleLine(type:)` вместе с бандлом.
    static func mapRiddleHintLine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mapRiddleHintLine",
           ru: "Где-то в этом круге спрятана загадка",
           en: "Somewhere in this circle a riddle is hiding")
    }

    /// Вид находки словом: им подписана карточка печати и её же слышит
    /// VoiceOver.
    static func sealKind(_ lang: LanguageManager.Language, kind: DiscoveryKind) -> String {
        switch kind {
        case .secret:    return tr(lang, "sealKindSecret", ru: "секрет", en: "secret")
        case .riddle:    return tr(lang, "sealKindRiddle", ru: "загадка", en: "riddle")
        case .milestone: return tr(lang, "sealKindMilestone", ru: "веха", en: "milestone")
        }
    }

    /// «Печать: загадка» — то, что VoiceOver читает с медальона на карте.
    ///
    /// Вид подставляется токеном: одиннадцать таблиц получают ГОТОВУЮ строку,
    /// и интерполяция внутри `tr` до них не доедет.
    static func sealAccessibility(_ lang: LanguageManager.Language, kind: DiscoveryKind) -> String {
        tr(lang, "sealAccessibility", ru: "Печать: {kind}", en: "Seal: {kind}")
            .replacingOccurrences(of: "{kind}", with: sealKind(lang, kind: kind))
    }

    // MARK: - Журнал первооткрывателя (0.7.0)

    /// Первая группа развёрнутого листа: что открыто.
    ///
    /// То же слово, что у блока на экране итогов, но своим ключом: там это
    /// заголовок карточки одной поездки, здесь — шапка группы В ВЕРХНЕМ
    /// РЕГИСТРЕ, и одна строка на два места однажды разъехалась бы по форме.
    static func journalOpenedSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journalOpenedSection", ru: "ОТКРЫТО", en: "OPENED")
    }

    /// «НАХОДКИ · 7» — вторая группа.
    ///
    /// Число приклеивается тем же способом, что у «ПОЕЗДКИ ЗДЕСЬ · 60»:
    /// счётного слова рядом нет, и склонять таблицам нечего.
    static func journalFindsSection(_ lang: LanguageManager.Language, count: Int) -> String {
        let head = tr(lang, "journalFindsSectionHead", ru: "НАХОДКИ", en: "FINDS")
        return count > 0 ? "\(head) · \(groupedNumber(count, lang))" : head
    }

    /// Пустая группа находок: печатей ещё нет, но они бывают.
    static func journalNoFindsYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journalNoFindsYet",
           ru: "Пока ничего не найдено — находки приходят с дорогой",
           en: "Nothing found yet — finds come with the road")
    }

    /// Третья группа: круги подсказок, те же, что на карте.
    static func journalRiddlesSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journalRiddlesSection", ru: "ЗАГАДКИ РЯДОМ", en: "RIDDLES NEARBY")
    }

    /// «120 км до круга» — от открытой территории до КРАЯ круга.
    ///
    /// Расстояние приходит УЖЕ НАПЕЧАТАННЫМ (`Measure`), токеном `{distance}`:
    /// единицу выбирает человек, а одиннадцать таблиц получают готовую строку —
    /// живая интерполяция внутри `ru:`/`en:` до них не доедет.
    static func journalRiddleDistance(
        _ lang: LanguageManager.Language, distance: String
    ) -> String {
        tr(lang, "journalRiddleDistance",
           ru: "{distance} до круга", en: "{distance} to the circle")
            .replacingOccurrences(of: "{distance}", with: distance)
    }

    // MARK: - Карточка находки (0.7.0)

    /// «нашли 7 человек · первым — Илья» — счётчик первооткрывателей.
    ///
    /// Показывается ТОЛЬКО при Cloud Sync и только при живом `finders`: без
    /// облака счётчика не существует, и ноль вместо «не спрашивали» был бы
    /// враньём. Число и имя приходят токенами: одиннадцать таблиц получают
    /// готовую строку, живая интерполяция внутри `ru:`/`en:` до них не доедет.
    /// Счётное слово — через `nounPeople`, а не `if .ru`.
    static func cardFoundBy(
        _ lang: LanguageManager.Language, count: Int, name: String
    ) -> String {
        let people = "\(groupedNumber(count, lang)) \(nounPeople(lang, count))"
        return tr(lang, "cardFoundBy",
                  ru: "нашли {count} · первым — {name}",
                  en: "found by {count} · first was {name}")
            .replacingOccurrences(of: "{count}", with: people)
            .replacingOccurrences(of: "{name}", with: name)
    }

    /// Имя первого, когда его профиль закрыт: он «кто-то», а не пустое место.
    static func cardFirstSomeone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cardFirstSomeone", ru: "кто-то", en: "someone")
    }

    /// «решена проездом 12.09» — когда загадка засчиталась на треке.
    static func cardSolvedOn(_ lang: LanguageManager.Language, date: String) -> String {
        tr(lang, "cardSolvedOn", ru: "решена проездом {date}", en: "solved on a drive {date}")
            .replacingOccurrences(of: "{date}", with: date)
    }

    /// «решается проездом» — карточка НЕрешённой загадки (`RiddleHintCard`).
    ///
    /// Настоящее время, а не прошедшее: это правило игры, а не событие.
    /// Единственная строка карточки, которая отвечает на вопрос «а что мне с
    /// этим делать» — искать точку пальцем по карте не нужно, достаточно
    /// проехать мимо.
    static func cardSolvedByDriving(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cardSolvedByDriving", ru: "решается проездом", en: "solved by driving past")
    }

    /// Кнопка карточки, открытой из журнала: увезти камеру к печати.
    static func cardOnMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cardOnMap", ru: "На карте", en: "Show on map")
    }

    /// Заглушка вместо истории секрета — ТОЛЬКО в Debug (см.
    /// `DiscoveryCardModel.story`). Переведена на все тринадцать ради
    /// паритета ключей: таблицы сверяются целиком, и ключ без строки уронил бы
    /// `LocalizationTests` независимо от конфигурации сборки.
    static func cardStoryPending(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cardStoryPending",
           ru: "История появится с обновлением",
           en: "The story arrives with an update")
    }

    // MARK: - Постер «Поделиться» (0.7.0)

    /// Подпись на постере «Атласа»: «Атлас · 1 910 км открыто · 4 знака».
    ///
    /// Название экрана берётся из `myMapTitle` — той же строки, что стоит в
    /// шапке: два написания одного слова читались бы как два разных места.
    /// Расстояние приходит УЖЕ НАПЕЧАТАННЫМ (`Measure`), токеном
    /// `{distance}`, — единицу выбирает человек, и вписать её в текст значило
    /// бы соврать на мильном телефоне.
    ///
    /// Ноль знаков НЕ печатается: «0 знаков» на картинке, которой делятся, —
    /// это объявление отсутствия механики тому, у кого её ещё нет. То же
    /// правило, что у подписи под «Атласом» (`MyMapView.openedSummary`).
    static func posterCaption(
        _ lang: LanguageManager.Language, distance: String, seals: Int
    ) -> String {
        // Слово ПЕРЕД числом, подписью через двоеточие — по той же причине,
        // что и у `mapOpenedSummary`: «181 миля открыто» на постере, которым
        // делятся, живёт дольше, чем на экране.
        let opened = tr(lang, "posterCaption",
                        ru: "Открыто: {distance}", en: "Opened: {distance}")
            .replacingOccurrences(of: "{distance}", with: distance)
        var line = "\(myMapTitle(lang)) · \(opened)"
        if seals > 0 { line += " · " + mapSealsCount(lang, count: seals) }
        return line
    }

    /// Пока снимается карта и собирается постер.
    ///
    /// Секунда-две ожидания — это плитки карты, которые качаются из сети.
    /// Молчащая кнопка за это время читается как сломанная («Отклик в момент
    /// КАСАНИЯ», раздел «Нажатие обязано отвечать»).
    static func shareRendering(_ lang: LanguageManager.Language) -> String {
        tr(lang, "shareRendering", ru: "Готовим снимок…", en: "Preparing the picture…")
    }

    /// Заголовок блока на экране итогов: что эта поездка открыла на карте.
    static func revealedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "revealedTitle", ru: "Открыто", en: "Revealed")
    }

    /// «42 км нового пути» — первая часть строки блока «Открыто».
    ///
    /// Расстояние приходит УЖЕ НАПЕЧАТАННЫМ (`Measure`), токеном `{km}`:
    /// единицу выбирает человек, и вписать её в текст значило бы соврать на
    /// мильном телефоне. Одиннадцать таблиц получают готовую строку — живая
    /// интерполяция внутри `ru:`/`en:` до них не доедет.
    static func revealedNewPath(_ lang: LanguageManager.Language, km: String) -> String {
        tr(lang, "revealedNewPath", ru: "{km} нового пути", en: "{km} of new road")
            .replacingOccurrences(of: "{km}", with: km)
    }
    /// Подпись региона в списке открытого: «с мая 2026».
    ///
    /// Месяц — РОДИТЕЛЬНЫЙ падеж (`StatsPeriodFormat.monthYearGenitive`), а не
    /// `monthYear`: тот построен на `LLLL`, то есть на standalone-форме, и
    /// после предлога даёт «с май 2026» / «з травень 2026» / «od maj 2026».
    /// Проект ловил ровно это в «В гараже с апрель 2026 г.» — третьей копии
    /// формата не заводим, зовём ту же функцию.
    ///
    /// Казахский ряд поэтому не «{date} бастап»: послелог требует исходного
    /// падежа («мамырдан бастап»), которого ICU не отдаёт, — там строка
    /// «Алғаш рет: {date}», не требующая склонения вовсе.
    ///
    /// Дата приходит датой, а не строкой; подстановка — токеном `{date}`:
    /// одиннадцать таблиц получают ГОТОВУЮ строку, и интерполяция внутри `tr`
    /// до них не доедет.
    static func mapRegionSince(_ lang: LanguageManager.Language, date: Date) -> String {
        tr(lang, "mapRegionSince", ru: "с {date}", en: "since {date}")
            .replacingOccurrences(
                of: "{date}", with: StatsPeriodFormat.monthYearGenitive(date, lang))
    }
    /// «км проехано» / «миль проехано» — подпись под цифрой на «Моей карте».
    static func mapKmDriven(_ lang: LanguageManager.Language, unit: DistanceUnit) -> String {
        let u = unitDistanceShort(lang, unit: unit, value: 100, fractionDigits: 0)
        switch lang {
        case .ru: return "\(u) проехано"
        case .en: return "\(u) driven"
        case .de: return "\(u) gefahren"
        case .es: return "\(u) recorridos"
        case .fr: return "\(u) parcourus"
        case .it: return "\(u) percorsi"
        case .pl: return "\(u) przejechane"
        case .pt: return "\(u) percorridos"
        case .id: return "\(u) ditempuh"
        case .tr: return "\(u) gidildi"
        case .fil: return "\(u) na nabiyahe"
        case .uk: return "\(u) проїхано"
        case .kk: return "\(u) жүрілді"
        }
    }
    /// «9 из 44» — the region's opened cities over its whole list.
    static func mapCitiesOfTotal(
        _ lang: LanguageManager.Language, opened: Int, total: Int
    ) -> String {
        "\(opened) \(ofWord(lang)) \(total)"
    }

    /// The «N ИЗ M» joiner, shared by every «x of y» line.
    static func ofWord(_ lang: LanguageManager.Language) -> String {
        switch lang {
        case .ru: return "из"
        case .en: return "of"
        case .de: return "von"
        case .es: return "de"
        case .fr: return "sur"
        case .it: return "di"
        case .pl: return "z"
        case .id: return "dari"
        case .tr: return "/"
        case .fil: return "sa"
        case .uk: return "з"
        case .kk: return "/"
        case .pt: return "de"
        }
    }
    /// Всегда точка, на любом языке — решение владельца от 11 сентября 2026.
    ///
    /// Само правило и причина, по которой его нельзя вернуть к правилам локали,
    /// записаны в `UnitNumber.decimalSeparator(code:)`. Здесь — только дверь для
    /// экранов: по ту сторону границы процесса `AppStrings` не существует, а
    /// печатать число локскрин обязан теми же символами.
    static func decimalSeparator(_ lang: LanguageManager.Language) -> String {
        UnitNumber.decimalSeparator(code: lang.rawValue)
    }
    /// Подсказка под карточкой региона.
    ///
    /// Города из неё ушли вместе со списком городов и кольцами покрытия
    /// (0.7.0, спека §5): строка, обещающая то, чего за жестом больше нет, —
    /// это не мелочь копирайтинга, а неверный экран.
    static func mapPullHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mapPullHint",
           ru: "Потяните вверх — поездки",
           en: "Pull up — trips")
    }
    // mapCitiesSection удалена в 0.7.0 вместе со списком городов на карточке
    // региона: колец покрытия и процентов на «Атласе» больше нет.
    static func mapTripsSection(_ lang: LanguageManager.Language, count: Int) -> String {
        "\(tr(lang, "mapTripsSectionHead", ru: "ПОЕЗДКИ ЗДЕСЬ", en: "TRIPS HERE")) · \(count)"
    }
    static func mapOpenTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mapOpenTrip", ru: "Открыть поездку", en: "Open trip")
    }
    /// Tapping a road you have driven many times: every trip that used it.
    static func mapRoadTrips(_ lang: LanguageManager.Language, count: Int) -> String {
        let t = "\(count) \(nounTrips(lang, count))"
        switch lang {
        case .ru: return "\(t) по этой дороге"
        case .en: return "\(t) on this road"
        case .de: return "\(t) auf dieser Straße"
        case .es: return "\(t) por esta carretera"
        case .fr: return "\(t) sur cette route"
        case .it: return "\(t) su questa strada"
        case .pl: return "\(t) na tej drodze"
        case .id: return "\(t) di jalan ini"
        case .tr: return "bu yolda \(t)"
        case .fil: return "\(t) sa kalsadang ito"
        case .uk: return "\(t) цією дорогою"
        case .kk: return "осы жолда \(t)"
        case .pt: return "\(t) nesta estrada"
        }
    }
    static func mapRoadPullHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mapRoadPullHint", ru: "Потяните вверх — все поездки", en: "Pull up — all of them")
    }
    /// Endpoints of the selected route. Voice-over only — on screen they are
    /// the same green-start / white-finish dots the share poster uses.
    static func mapRouteStart(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mapRouteStart", ru: "Начало поездки", en: "Trip start")
    }
    static func mapRouteFinish(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mapRouteFinish", ru: "Конец поездки", en: "Trip finish")
    }
    /// «май 2026» / «May 2026».
    static func monthYear(_ lang: LanguageManager.Language, _ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = lang.locale
        formatter.setLocalizedDateFormatFromTemplate("LLLL yyyy")
        return formatter.string(from: date)
    }
    /// Locale-aware thousands grouping («12 890» in RU, «12,890» in EN).
    ///
    /// Таблица форматтеров уехала в `UnitNumber` (`TripTrackShared`), и это не
    /// перестановка ради чистоты: ровно эти разряды обязан напечатать виджет
    /// на локскрине, а `AppStrings` в его таргет не компилируется. До 0.6.7
    /// виджет разрядов не ставил вовсе — «1240» против «1 240» в приложении.
    static func groupedNumber(_ value: Int, _ lang: LanguageManager.Language) -> String {
        UnitNumber.grouped(value, code: lang.rawValue)
    }
    /// Bare genitive plate labels («8 регионов», «24 города» etc.).
    static func regionsGenitive(_ lang: LanguageManager.Language, count: Int) -> String {
        nounRegions(lang, count)
    }
    static func citiesGenitive(_ lang: LanguageManager.Language, count: Int) -> String {
        nounCities(lang, count)
    }
    static func tripsGenitive(_ lang: LanguageManager.Language, count: Int) -> String {
        nounTrips(lang, count)
    }
    static func emptyMapTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "emptyMapTitle", ru: "Карта пока пустая", en: "The map is still empty")
    }
    static func emptyMapSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "emptyMapSubtitle",
           ru: "Запишите первую поездку — и здесь засветится ваш след",
           en: "Record your first trip — your trail will light up here")
    }

    /// Sign-out warning copy when the user has public trips on the server.
    /// Russian needs full plural agreement: 1 → "публичная поездка", 2-4 →
    /// "публичные поездки", 5+ → "публичных поездок", with the verb form
    /// matching ("она" vs "они"). The "11-14" carve-out is the standard
    /// Slavic exception (11 takes the genitive plural). Copy avoids the word
    /// "удалить" — "Hide public" describes the user-visible effect; the
    /// implementation detail (server DELETE + local mark private) is
    /// invisible to them and doesn't touch private trips or local data.
    static func publishedTripsSignOutMessage(_ lang: LanguageManager.Language, count: Int) -> String {
        let tail: String
        let head: String
        switch lang {
        case .ru:
            let noun = plural(lang, count,
                              one: "публичная поездка",
                              few: "публичные поездки",
                              many: "публичных поездок")
            let verb = plural(lang, count,
                              one: "Она останется в ленте",
                              many: "Они останутся в ленте")
            head = "В общей ленте у Вас \(count) \(noun). \(verb) после выхода, если Вы их не скроете."
            tail = "Приватные поездки и локальные данные не затрагиваются — Вы сможете снова войти и продолжить."
        case .en:
            let noun = plural(lang, count, one: "public trip", many: "public trips")
            let pron = plural(lang, count,
                              one: "It will stay in the feed",
                              many: "They will stay in the feed")
            head = "You have \(count) \(noun) in the social feed. \(pron) after sign out unless you hide them."
            tail = "Private trips and local data are not affected — you can sign back in anytime."
        case .de:
            let noun = plural(lang, count, one: "öffentliche Fahrt", many: "öffentliche Fahrten")
            let pron = plural(lang, count,
                              one: "Sie bleibt im Feed",
                              many: "Sie bleiben im Feed")
            head = "Sie haben \(count) \(noun) im gemeinsamen Feed. \(pron) auch nach dem Abmelden, wenn Sie sie nicht verbergen."
            tail = "Private Fahrten und lokale Daten sind nicht betroffen — Sie können sich jederzeit wieder anmelden."
        case .es:
            let noun = plural(lang, count, one: "viaje público", many: "viajes públicos")
            let pron = plural(lang, count,
                              one: "Seguirá en el feed",
                              many: "Seguirán en el feed")
            head = "Tienes \(count) \(noun) en el feed común. \(pron) tras cerrar sesión, salvo que los ocultes."
            tail = "Los viajes privados y los datos locales no se ven afectados: puedes volver a entrar cuando quieras."
        case .fr:
            let noun = plural(lang, count, one: "trajet public", many: "trajets publics")
            let pron = plural(lang, count,
                              one: "Il restera dans le fil",
                              many: "Ils resteront dans le fil")
            head = "Vous avez \(count) \(noun) dans le fil commun. \(pron) après la déconnexion, sauf si vous les masquez."
            tail = "Les trajets privés et les données locales ne sont pas touchés — vous pourrez vous reconnecter quand vous voudrez."
        case .it:
            let noun = plural(lang, count, one: "viaggio pubblico", many: "viaggi pubblici")
            let pron = plural(lang, count,
                              one: "Resterà nel feed",
                              many: "Resteranno nel feed")
            head = "Hai \(count) \(noun) nel feed comune. \(pron) anche dopo l'uscita, se non li nascondi."
            tail = "I viaggi privati e i dati locali non vengono toccati — puoi rientrare quando vuoi."
        case .pl:
            let noun = plural(lang, count,
                              one: "publiczną trasę",
                              few: "publiczne trasy",
                              many: "publicznych tras")
            let pron = plural(lang, count,
                              one: "Zostanie na tablicy",
                              many: "Zostaną na tablicy")
            head = "Masz \(count) \(noun) na wspólnej tablicy. \(pron) po wylogowaniu, jeśli ich nie ukryjesz."
            tail = "Prywatne trasy i dane lokalne pozostają nietknięte — możesz zalogować się ponownie w każdej chwili."
        case .id:
            let noun = plural(lang, count, one: "perjalanan publik", many: "perjalanan publik")
            let pron = "Perjalanan itu akan tetap di feed"
            head = "Kamu punya \(count) \(noun) di feed bersama. \(pron) setelah keluar, kecuali kamu sembunyikan."
            tail = "Perjalanan privat dan data di perangkat tidak terpengaruh — kamu bisa masuk lagi kapan saja."
        case .tr:
            let noun = "herkese açık gezi"
            let pron = plural(lang, count, one: "Çıkış yaptıktan sonra akışta kalır",
                              many: "Çıkış yaptıktan sonra akışta kalırlar")
            head = "Ortak akışta \(count) \(noun) var. \(pron), gizlemezsen."
            tail = "Özel geziler ve cihazdaki veriler etkilenmez — istediğin zaman tekrar giriş yapabilirsin."
        case .fil:
            let noun = plural(lang, count, one: "pampublikong biyahe", many: "pampublikong biyahe")
            let pron = plural(lang, count, one: "Mananatili ito sa feed", many: "Mananatili sila sa feed")
            head = "May \(count) \(noun) ka sa panlahatang feed. \(pron) pagkatapos mag-sign out, maliban kung itatago mo."
            tail = "Hindi apektado ang mga pribadong biyahe at ang datos sa device — puwede kang mag-sign in ulit anumang oras."
        case .uk:
            let noun = plural(lang, count,
                              one: "публічна поїздка",
                              few: "публічні поїздки",
                              many: "публічних поїздок")
            let verb = plural(lang, count,
                              one: "Вона залишиться у стрічці",
                              many: "Вони залишаться у стрічці")
            head = "У спільній стрічці у Вас \(count) \(noun). \(verb) після виходу, якщо Ви їх не сховаєте."
            tail = "Приватні поїздки та локальні дані не зачіпаються — Ви зможете знову увійти й продовжити."
        case .kk:
            let noun = "ашық сапар"
            let pron = "Олар шыққаннан кейін де таспада қалады"
            head = "Ортақ таспада сізде \(count) \(noun) бар. \(pron), егер жасырмасаңыз."
            tail = "Жеке сапарлар мен құрылғыдағы деректер өзгермейді — қалаған кезде қайта кіре аласыз."
        case .pt:
            let noun = plural(lang, count, one: "viagem pública", many: "viagens públicas")
            let pron = plural(lang, count, one: "Ela continuará no feed", many: "Elas continuarão no feed")
            head = "Você tem \(count) \(noun) no feed comum. \(pron) depois de sair, a menos que você as esconda."
            tail = "Viagens privadas e dados locais não são afetados — você pode entrar de novo quando quiser."
        }
        return "\(head)\n\n\(tail)"
    }
    static func exploredPercent(_ lang: LanguageManager.Language, percent: String, place: String) -> String {
        switch lang {
        case .ru: return "\(percent)% от \(place) исследовано"
        case .en: return "\(percent)% of \(place) explored"
        case .de: return "\(percent) % von \(place) erkundet"
        case .es: return "\(percent) % de \(place) explorado"
        case .fr: return "\(percent) % de \(place) exploré"
        case .it: return "\(percent)% di \(place) esplorato"
        case .pl: return "\(percent)% \(place) odkryte"
        case .id: return "\(percent)% dari \(place) dijelajahi"
        case .tr: return "\(place) bölgesinin %\(percent) kadarı keşfedildi"
        case .fil: return "\(percent)% ng \(place) ang natuklasan"
        case .uk: return "\(percent)% від \(place) досліджено"
        case .kk: return "\(place) аймағының \(percent)%-ы игерілді"
        case .pt: return "\(percent)% de \(place) explorado"
        }
    }
    static func tiles(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tiles", ru: "участков", en: "tiles")
    }

    // MARK: - GPS
    static func gpsAccuracyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "gpsAccuracyTitle", ru: "Точность GPS", en: "GPS Accuracy")
    }
    static func gpsAccuracyBody(_ lang: LanguageManager.Language, current: String) -> String {
        let head = tr(lang, "gpsAccuracyCurrent", ru: "Текущая точность", en: "Current accuracy")
        let good = tr(lang, "gpsAccuracyGood", ru: "отличная", en: "excellent")
        let fair = tr(lang, "gpsAccuracyFair", ru: "средняя", en: "moderate")
        let note = tr(lang, "gpsAccuracyNote",
                      ru: "Влияет на точность записи маршрута. На открытой местности точность выше.",
                      en: "Affects route recording precision. Open areas provide better accuracy.")
        let unit = lang == .ru ? "м" : "m"
        return "\(head): \(current)\n\n🟢 ≤10\(unit) — \(good)\n🟠 >10\(unit) — \(fair)\n\n\(note)"
    }

    // MARK: - Trip Detail
    static func tripTitlePlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripTitlePlaceholder", ru: "Название поездки", en: "Trip title")
    }

    // MARK: - Trip Detail poster (0.6.0)
    static func reliveTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reliveTrip", ru: "Прожить заново", en: "Relive")
    }
    static func watchTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "watchTrip", ru: "Смотреть поездку", en: "Watch trip")
    }
    static func detailsSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "detailsSection", ru: "Детали", en: "Details")
    }
    static func elevationProfile(_ lang: LanguageManager.Language) -> String {
        tr(lang, "elevationProfile", ru: "Профиль высоты", en: "Elevation profile")
    }
    static func speedSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "speedSection", ru: "Скорость", en: "Speed")
    }
    static func movingAndStops(_ lang: LanguageManager.Language) -> String {
        tr(lang, "movingAndStops", ru: "Движение", en: "Movement")
    }
    static func movingDot(_ lang: LanguageManager.Language, _ value: String) -> String {
        "\(statMoving(lang)) · \(value)"
    }
    /// «Стоянки» read as car parks. This is the time the trip was standing
    /// still — at lights, in traffic, waiting at a barrier — so it is named
    /// as the plain opposite of «В движении».
    static func stopsDot(_ lang: LanguageManager.Language, _ value: String) -> String {
        "\(statStops(lang)) · \(value)"
    }
    /// Detail-context header for the trip notes ("Описание"). `notes` stays
    /// for legacy call sites.
    static func descriptionSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "descriptionSection", ru: "Описание", en: "Description")
    }
    static func tripAchievements(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripAchievements", ru: "Достижения поездки", en: "Trip achievements")
    }
    static func reactionsTitleN(_ lang: LanguageManager.Language, _ n: Int) -> String {
        "\(chipReactions(lang)) · \(n)"
    }
    // Detail stat-grid short labels. Detail-scoped cases: the onboarding set
    // maps «Расход»→"Fuel" for the mock card, which would collide with the
    // fuel-volume vs fuel-cost split the detail grid needs.
    static func statMoving(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statMoving", ru: "В движении", en: "Moving")
    }
    static func statStops(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statStops", ru: "Без движения", en: "Stopped")
    }
    static func statAvg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statAvg", ru: "Средняя", en: "Avg")
    }
    static func statMax(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statMax", ru: "Макс", en: "Max")
    }
    static func statFuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statFuel", ru: "Топливо", en: "Fuel")
    }
    /// Подпись плитки ДЕНЕГ на экране поездки.
    ///
    /// Было «Расход», и до 0.8.3 это читалось: соседняя плитка называлась
    /// «Топливо», и пара «Топливо · Расход» не спорила сама с собой. С
    /// появлением «Электричества» плиток стало три, и «Расход» рядом с
    /// литрами и киловатт-часами стал значить не деньги, а потребление. Слово
    /// поменяно у трёх языков, где оно двусмысленно (ru, uk, kk); у остальных
    /// там с самого начала стоит «стоимость» (Kosten, Coût, Koszt).
    static func statCost(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statCost", ru: "Стоимость", en: "Cost")
    }
    static func chartAltitudeLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "chartAltitudeLabel", ru: "ВЫСОТА", en: "ALTITUDE")
    }
    static func chartSpeedLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "chartSpeedLabel", ru: "КМ/Ч", en: "KM/H")
    }
    static func chartMaxElev(_ lang: LanguageManager.Language, max: String, gain: String) -> String {
        "\(shortMax(lang)) \(max) · ↑ \(gain)"
    }

    /// Lowercase «макс» / «max» for chart captions — the all-caps `maxShort`
    /// belongs to stat tiles and shouts inside a caption.
    static func shortMax(_ lang: LanguageManager.Language) -> String {
        tr(lang, "shortMax", ru: "макс", en: "max")
    }

    /// Lowercase «ср» / «avg», same reason.
    static func shortAvg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "shortAvg", ru: "ср", en: "avg")
    }
    static func chartMaxAvg(_ lang: LanguageManager.Language, max: String, avg: String) -> String {
        "\(shortMax(lang)) \(max) · \(shortAvg(lang)) \(avg)"
    }
    static func privacyOnlyMe(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyOnlyMe", ru: "Только для меня", en: "Only me")
    }
    static func privacyPublic(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyPublic", ru: "Видна всем", en: "Public")
    }
    static func share(_ lang: LanguageManager.Language) -> String {
        tr(lang, "share", ru: "Поделиться", en: "Share")
    }
    static func noReactionsYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noReactionsYet", ru: "Пока никто не отреагировал", en: "No reactions yet")
    }
    // levelShort deleted — the app-wide LVL convention is the hardcoded
    // "LVL n" pixel-font tag; the last caller migrated to it.

    // MARK: - Discussion (0.6.0)
    //
    // The product calls this ОБСУЖДЕНИЕ, not «комментарии» — a trip is a story
    // people talk about, and the word «комментарий» never appears in the UI.
    // The function names keep the old spelling so the diff stays readable.
    static func commentsTitleN(_ lang: LanguageManager.Language, _ n: Int) -> String {
        "\(comments(lang)) · \(n)"
    }
    static func commentPlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commentPlaceholder", ru: "Написать в обсуждение…", en: "Write in the discussion…")
    }
    /// Centred pill under the teaser: «Всё обсуждение · 12 ›».
    static func discussionSeeAllPill(_ lang: LanguageManager.Language, _ n: Int) -> String {
        "\(tr(lang, "discussionSeeAllPillHead", ru: "Всё обсуждение", en: "Whole discussion")) · \(n)"
    }
    /// Zero state — the card stays, the invitation changes.
    static func writeFirstMessage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "writeFirstMessage",
           ru: "Написать первое сообщение…",
           en: "Write the first message…")
    }
    static func send(_ lang: LanguageManager.Language) -> String {
        tr(lang, "send", ru: "Отправить", en: "Send")
    }
    static func showMoreComments(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showMoreComments", ru: "Показать ещё", en: "Show more")
    }
    static func deleteCommentConfirm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteCommentConfirm", ru: "Удалить комментарий?", en: "Delete comment?")
    }
    static func commentPostFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commentPostFailed",
           ru: "Не удалось отправить комментарий",
           en: "Couldn't post the comment")
    }
    static func commentDeleteFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commentDeleteFailed",
           ru: "Не удалось удалить комментарий",
           en: "Couldn't delete the comment")
    }
    static func signInPromptComment(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptComment",
           ru: "Войдите, чтобы комментировать",
           en: "Sign in to comment")
    }
    // Relative comment age — compact «2 ч» / "2 h" style (Figma «· 2 ч»).
    static func relTimeNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "relTimeNow", ru: "сейчас", en: "now")
    }
    static func relTimeMinutes(_ lang: LanguageManager.Language, _ n: Int) -> String {
        "\(n) \(minutesUnitShort(lang))"
    }
    static func relTimeHours(_ lang: LanguageManager.Language, _ n: Int) -> String {
        "\(n) \(hoursUnitShort(lang))"
    }
    static func relTimeDays(_ lang: LanguageManager.Language, _ n: Int) -> String {
        "\(n) \(tr(lang, "daysUnitShort", ru: "д", en: "d"))"
    }

    // MARK: - Publish flow (0.6.0)
    static func publishTripTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishTripTitle", ru: "Опубликовать поездку?", en: "Publish trip?")
    }
    static func publishAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishAction", ru: "Опубликовать", en: "Publish")
    }
    static func publishOptionalDescLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishOptionalDescLabel",
           ru: "ОПИСАНИЕ · НЕОБЯЗАТЕЛЬНО",
           en: "DESCRIPTION · OPTIONAL")
    }
    static func publishDescPlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishDescPlaceholder",
           ru: "Расскажите о поездке: дорога, погода, остановки…",
           en: "What was the trip like? Roads, weather, stops…")
    }
    static func publishing(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishing", ru: "Публикуется…", en: "Publishing…")
    }
    static func publishFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishFailed", ru: "Не удалось опубликовать", en: "Couldn't publish")
    }
    /// Не «нет связи»: карточка показывается и при ошибке сервера. И не
    /// «повторим автоматически» без оговорки — автоповтор ограничен
    /// (`SyncQueue.maxRetries`), поэтому кнопка рядом названа прямо.
    static func publishFailedBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishFailedBody",
           ru: "Не получилось отправить. Поездка пока видна только вам — попробуем ещё раз или нажмите «Повторить».",
           en: "Couldn't send it. The trip is only visible to you for now — we'll try again, or tap Retry.")
    }
    static func retry(_ lang: LanguageManager.Language) -> String {
        tr(lang, "retry", ru: "Повторить", en: "Retry")
    }
    static func tripLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripLoadFailed", ru: "Не удалось загрузить поездку", en: "Couldn't load the trip")
    }
    static func tripLoadFailedBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripLoadFailedBody",
           ru: "Проверьте подключение к интернету и попробуйте ещё раз",
           en: "Check your internet connection and try again")
    }
    /// Someone else's trip that has been taken out of the feed. Deliberately
    /// says what happened rather than «не удалось загрузить»: nothing failed,
    /// the author simply closed it, and offering «попробовать снова» for that
    /// is an invitation to retry something that will never change.
    /// The thread could not be read at all — as opposed to a thread that is
    /// simply empty. Saying «пока никто ничего не написал» over a heading that
    /// counts five messages is the app contradicting itself out loud.
    static func discussionUnavailable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discussionUnavailable",
           ru: "Не удалось загрузить обсуждение",
           en: "Couldn't load the discussion")
    }
    /// A thread kept on the device after the trip left the server.
    /// Companions shown from the device's copy of a trip the server no longer
    /// holds. No «повторить» beside it — there is nothing to retry against.
    static func companionsSavedCopy(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsSavedCopy",
           ru: "Сохранено на устройстве — поездка не на сервере",
           en: "Saved on this device — the trip is not on the server")
    }
    /// Своя поездка, которой нет на сервере и чьей копии обсуждения нет на
    /// телефоне. «Сохранённая копия» здесь была бы неправдой: поездка на
    /// сервере не была никогда. Слова — те же, что у попутчиков на этом же
    /// экране (`companionsPublishFirstHint`): одно условие, одна формулировка.
    static func discussionNeedsCloud(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discussionNeedsCloud",
           ru: "Чтобы обсуждать поездку, она должна быть в облаке или в ленте",
           en: "To discuss the trip, it needs to be in the cloud or in the feed")
    }
    static func discussionArchived(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discussionArchived",
           ru: "Сохранённая копия обсуждения — поездка больше не на сервере",
           en: "A saved copy — this trip is no longer on the server")
    }
    static func tripPrivateTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripPrivateTitle", ru: "Поездка закрыта", en: "This trip is private")
    }
    static func tripPrivateBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripPrivateBody",
           ru: "Автор сделал её приватной — теперь её видит только он.",
           en: "The author made it private — only they can see it now.")
    }
    static func tryAgain(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tryAgain", ru: "Попробовать снова", en: "Try again")
    }

    // MARK: - UX Actions
    static func undo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "undo", ru: "Отменить", en: "Undo")
    }
    static func tripDeleted(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripDeleted", ru: "Поездка удалена", en: "Trip deleted")
    }
    static func photoDeleted(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoDeleted", ru: "Фото удалено", en: "Photo deleted")
    }
    static func deletePhoto(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deletePhoto", ru: "Удалить фото?", en: "Delete photo?")
    }
    static func delete(_ lang: LanguageManager.Language) -> String {
        tr(lang, "delete", ru: "Удалить", en: "Delete")
    }
    /// Пункт меню «…» — команда. Вопрос «Удалить поездку?» задаёт диалог,
    /// который этот пункт открывает; до 0.8.9 оба брали `deleteTrip`, и меню
    /// спрашивало само.
    static func deleteTripAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteTripAction", ru: "Удалить поездку", en: "Delete trip")
    }
    static func deleteTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteTrip", ru: "Удалить поездку?", en: "Delete trip?")
    }
    static func cancel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cancel", ru: "Отмена", en: "Cancel")
    }
    static func noResults(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noResults", ru: "Ничего не найдено", en: "No results")
    }
    static func tryOtherFilters(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tryOtherFilters", ru: "Попробуйте другие фильтры", en: "Try different filters")
    }
    static func timeToRide(_ lang: LanguageManager.Language) -> String {
        tr(lang, "timeToRide", ru: "Время в путь!", en: "Time to ride!")
    }
    static func recordAndBuild(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordAndBuild",
           ru: "Записывайте поездки и создавайте свою историю дорог",
           en: "Record trips and build your road story")
    }

    // MARK: - Links
    static func writeAuthor(_ lang: LanguageManager.Language) -> String {
        tr(lang, "writeAuthor", ru: "Написать автору", en: "Contact author")
    }
    static func bugsAndIdeas(_ lang: LanguageManager.Language) -> String {
        tr(lang, "bugsAndIdeas", ru: "Баги, идеи, предложения", en: "Bugs, ideas, suggestions")
    }
    static func telegramChannel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "telegramChannel", ru: "Telegram-канал", en: "Telegram channel")
    }
    static func telegramChannelSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "telegramChannelSub",
           ru: "Разработка TripTrack в реальном времени",
           en: "TripTrack development in real time")
    }
    static func githubSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "githubSub", ru: "Открытый исходный код", en: "Open-source project")
    }
    static func youtubeSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "youtubeSub", ru: "Видео о разработке", en: "Development videos")
    }

    // MARK: - Photos & Notes
    static func notes(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notes", ru: "Заметки", en: "Notes")
    }
    static func addNotes(_ lang: LanguageManager.Language) -> String {
        tr(lang, "addNotes", ru: "Добавить заметку...", en: "Add a note...")
    }
    /// Discoverable empty-state CTA on the owner's own trip detail.
    static func addNotesCTA(_ lang: LanguageManager.Language) -> String {
        tr(lang, "addNotesCTA", ru: "Добавьте описание поездки", en: "Add a trip description")
    }
    static func addPhotos(_ lang: LanguageManager.Language) -> String {
        tr(lang, "addPhotos", ru: "Добавить фото", en: "Add photos")
    }

    // MARK: - Auto-record
    static func autoRecord(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecord", ru: "Автозапись", en: "Auto-record")
    }
    static func autoRecordMode(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordMode", ru: "Режим", en: "Mode")
    }
    static func autoRecordOff(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordOff", ru: "Выкл", en: "Off")
    }
    static func autoRecordOn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordOn", ru: "Вкл", en: "On")
    }
    static func autoRecordRemind(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordRemind", ru: "Напоминание", en: "Remind")
    }
    static func autoRecordAuto(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordAuto", ru: "Авто", en: "Auto")
    }
    static func myDevices(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myDevices", ru: "Мои устройства", en: "My devices")
    }
    static func addDevice(_ lang: LanguageManager.Language) -> String {
        tr(lang, "addDevice", ru: "Добавить устройство", en: "Add device")
    }
    static func linkStereo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "linkStereo", ru: "Привязать магнитолу", en: "Link car stereo")
    }
    static func enterDeviceName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "enterDeviceName", ru: "Введите имя устройства", en: "Enter device name")
    }
    static func enterDeviceNameHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "enterDeviceNameHint",
           ru: "Откройте Настройки → Bluetooth на iPhone и скопируйте имя магнитолы",
           en: "Open Settings → Bluetooth on your iPhone and copy the stereo name")
    }
    static func save(_ lang: LanguageManager.Language) -> String {
        tr(lang, "save", ru: "Сохранить", en: "Save")
    }
    static func nearbyDevices(_ lang: LanguageManager.Language) -> String {
        tr(lang, "nearbyDevices", ru: "Устройства рядом", en: "Nearby devices")
    }
    /// В режиме «Движение или магнитола» автостарт идёт и по датчику движения
    /// (`AutoTripService.handleAutomotiveDetected`): человек должен знать, что
    /// запись начнётся и в такси, и в чужой машине.
    static func autoRecordDescription(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordDescription",
           ru: "Запись начнётся сама, когда телефон заметит поездку на машине или подключится к магнитоле",
           en: "Recording starts by itself when the phone senses a drive or connects to the car stereo")
    }
    static func autoRecordTriggerSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordTriggerSection", ru: "Когда начинать", en: "When to start")
    }
    static func autoRecordTriggerMotion(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordTriggerMotion", ru: "Движение или магнитола", en: "Motion or stereo")
    }
    static func autoRecordTriggerStereo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordTriggerStereo", ru: "Только магнитола", en: "Stereo only")
    }
    static func autoRecordTriggerMotionCaption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordTriggerMotionCaption",
           ru: "Датчик движения срабатывает и в такси, и когда вы пассажир",
           en: "The motion sensor also fires in a taxi or when you ride as a passenger")
    }
    static func autoRecordTriggerStereoCaption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordTriggerStereoCaption",
           ru: "Запись начнётся, только когда телефон подключится к привязанной магнитоле или CarPlay",
           en: "Recording starts only when the phone connects to a linked stereo or CarPlay")
    }
    static func autoRecordTriggerNeedsStereo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordTriggerNeedsStereo",
           ru: "Чтобы выбрать «Только магнитола», привяжите магнитолу выше",
           en: "Link a stereo above to choose “Stereo only”")
    }
    static func autoRecordTriggerStereoMissing(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordTriggerStereoMissing",
           ru: "Магнитола не привязана, автозапись не начнётся",
           en: "No stereo linked, so auto-record won't start")
    }
    static func autoRecordStereoOnlyDescription(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoRecordStereoOnlyDescription",
           ru: "Запись начнётся сама, когда телефон подключится к привязанной магнитоле",
           en: "Recording starts by itself when the phone connects to a linked stereo")
    }
    /// С 0.8.1 «Напоминание» не ждёт нажатия: запись идёт сразу, черновиком
    /// (`AutoTripService`, `startRecording(confirmation: .draft)`). Прежний
    /// текст обещал уведомление с кнопкой — то есть «без меня не запишется».
    static func remindModeDescription(_ lang: LanguageManager.Language) -> String {
        tr(lang, "remindModeDescription",
           ru: "Запись начнётся сама как черновик, а в конце спросим, ваша ли поездка",
           en: "Records a draft by itself, then asks at the end whether the trip was yours")
    }
    static func autoModeDescription(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoModeDescription",
           ru: "Запись начинается сразу, без касания телефона",
           en: "Recording starts immediately, no phone interaction needed")
    }
    /// Таймаут действует только на короткие поездки: от 500 м и 3 минут
    /// поездка завершается сразу (`AutoTripPolicy.onBluetoothDisconnect`).
    static func autoStopDescription(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoStopDescription",
           ru: "После отключения магнитолы обычная поездка завершается сразу, а совсем короткая — через это время",
           en: "When the stereo disconnects, a normal trip ends right away and a very short one after this delay")
    }
    static func autoStopTimeout(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoStopTimeout", ru: "Автозавершение", en: "Auto-stop")
    }
    static func autoStopMinutes(_ lang: LanguageManager.Language, minutes: Int) -> String {
        "\(minutes) \(minutesUnitShort(lang))"
    }
    static func scanningDevices(_ lang: LanguageManager.Language) -> String {
        tr(lang, "scanningDevices", ru: "Поиск устройств...", en: "Scanning for devices...")
    }
    static func scanHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "scanHint",
           ru: "Убедитесь, что вы в машине и магнитола включена",
           en: "Make sure you're in the car with the stereo on")
    }
    static func noDevicesFound(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noDevicesFound", ru: "Устройства не найдены", en: "No devices found")
    }
    static func currentAudioOutput(_ lang: LanguageManager.Language) -> String {
        tr(lang, "currentAudioOutput", ru: "Текущий аудиовыход", en: "Current audio output")
    }
    static func bluetoothRequired(_ lang: LanguageManager.Language) -> String {
        tr(lang, "bluetoothRequired",
           ru: "Для автозаписи нужен доступ к Bluetooth",
           en: "Auto-record requires Bluetooth access")
    }
    static func notificationsRequired(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationsRequired",
           ru: "Для напоминаний нужны уведомления",
           en: "Notifications are required for reminders")
    }
    static func openSettings(_ lang: LanguageManager.Language) -> String {
        tr(lang, "openSettings", ru: "Открыть настройки", en: "Open Settings")
    }

    // MARK: - Auto-record Notifications
    static func notifTripStartTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifTripStartTitle",
           ru: "Похоже, вы в машине",
           en: "Looks like you're in the car")
    }
    static func notifTripStartBody(_ lang: LanguageManager.Language, deviceName: String) -> String {
        switch lang {
        case .ru: return "Подключено к \(deviceName). Начать запись?"
        case .en: return "Connected to \(deviceName). Start recording?"
        case .de: return "Mit \(deviceName) verbunden. Aufnahme starten?"
        case .es: return "Conectado a \(deviceName). ¿Empezar a grabar?"
        case .fr: return "Connecté à \(deviceName). Démarrer l'enregistrement ?"
        case .it: return "Connesso a \(deviceName). Avviare la registrazione?"
        case .pl: return "Połączono z \(deviceName). Zacząć nagrywanie?"
        case .id: return "Terhubung ke \(deviceName). Mulai merekam?"
        case .tr: return "\(deviceName) bağlandı. Kayıt başlasın mı?"
        case .fil: return "Nakakonekta sa \(deviceName). Simulan ang pag-record?"
        case .uk: return "Підключено до \(deviceName). Почати запис?"
        case .kk: return "\(deviceName) құрылғысына қосылды. Жазуды бастау керек пе?"
        case .pt: return "Conectado a \(deviceName). Começar a gravar?"
        }
    }
    static func notifTripStartAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifTripStartAction", ru: "Начать запись", en: "Start Recording")
    }
    static func notifSkipAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifSkipAction", ru: "Пропустить", en: "Skip")
    }
    // MARK: - Отметки на маршруте (0.6.5)

    /// Раздел на экране поездки.
    static func checkpointsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointsTitle", ru: "Отметки", en: "Checkpoints")
    }
    /// Лента на экране поездки: старт, отметки, снимки, финиш — по порядку.
    static func tripMomentsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripMomentsTitle", ru: "Моменты", en: "Moments")
    }
    static func momentStart(_ lang: LanguageManager.Language) -> String {
        tr(lang, "momentStart", ru: "Старт", en: "Start")
    }
    static func momentFinish(_ lang: LanguageManager.Language) -> String {
        tr(lang, "momentFinish", ru: "Финиш", en: "Finish")
    }
    /// У стопки снимков без отметки: снимок становится обложкой новой отметки.
    static func momentNamePlace(_ lang: LanguageManager.Language) -> String {
        tr(lang, "momentNamePlace", ru: "Назвать место", en: "Name this place")
    }
    /// Одна отметка — из неё же собирается имя по умолчанию: «Отметка 2».
    static func checkpointWord(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointWord", ru: "Отметка", en: "Checkpoint")
    }
    static func checkpointDefaultName(_ lang: LanguageManager.Language, number: Int) -> String {
        "\(checkpointWord(lang)) \(number)"
    }
    static func checkpointAdd(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointAdd", ru: "Поставить отметку", en: "Add checkpoint")
    }
    /// Главное число отметки: сколько прошло от старта поездки до неё.
    static func checkpointFromStart(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointFromStart", ru: "От старта", en: "From start")
    }
    /// Второе число: сколько заняло от предыдущей отметки.
    static func checkpointLeg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointLeg", ru: "Отрезок", en: "Leg")
    }
    static func checkpointNamePlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointNamePlaceholder", ru: "Например, море", en: "For example, the sea")
    }
    static func checkpointDelete(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointDelete", ru: "Удалить отметку", en: "Delete checkpoint")
    }
    static func checkpointAttachPhoto(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointAttachPhoto", ru: "Прикрепить фото", en: "Attach photo")
    }
    static func checkpointEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointEmpty", ru: "Отметок пока нет", en: "No checkpoints yet")
    }
    static func checkpointEmptyHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointEmptyHint",
           ru: "Нажмите на маршрут, чтобы отметить место и узнать, сколько до него",
           en: "Tap the route to mark a place and see how long it took to get there")
    }
    /// Дорога «туда и обратно» рисуется по одним улицам, и палец попадает в оба
    /// проезда. Выбрать за человека нельзя: это разные ответы на его вопрос.
    static func checkpointChoosePass(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointChoosePass", ru: "Какой проезд?", en: "Which pass?")
    }
    /// Снимки, снятые рядом с отметкой по времени или месту, — связь выведена сама.
    static func checkpointPhotosNearby(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointPhotosNearby", ru: "Снимки отметки", en: "Checkpoint photos")
    }
    static func checkpointPhotosOther(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointPhotosOther", ru: "Добавить из поездки", en: "Add from this trip")
    }
    /// Подпись на снимке-обложке в редакторе отметки.
    static func checkpointCover(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointCover", ru: "Обложка", en: "Cover")
    }
    /// Из просмотрщика фото: сделать место съёмки отметкой.
    static func checkpointMarkPlace(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointMarkPlace", ru: "Отметить это место", en: "Mark this place")
    }
    static func checkpointChoosePassHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "checkpointChoosePassHint",
           ru: "Здесь вы проезжали несколько раз",
           en: "You drove past here more than once")
    }

    // MARK: - Сегменты (0.6.8)

    /// Кнопка в листе отметки — второй вход в создание сегмента, переключает
    /// лист во вторую стадию (список остальных отметок).
    static func segmentTo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "segmentTo", ru: "Отрезок до…", en: "Leg to…")
    }
    /// Заголовок второй стадии того же листа.
    static func segmentPickTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "segmentPickTitle", ru: "До какой отметки?", en: "Which checkpoint?")
    }
    static func segmentNameField(_ lang: LanguageManager.Language) -> String {
        tr(lang, "segmentNameField", ru: "Название отрезка", en: "Leg name")
    }
    static func segmentDelete(_ lang: LanguageManager.Language) -> String {
        tr(lang, "segmentDelete", ru: "Удалить отрезок", en: "Delete leg")
    }
    static func segmentCreated(_ lang: LanguageManager.Language) -> String {
        tr(lang, "segmentCreated", ru: "Отрезок добавлен", en: "Leg added")
    }
    /// «Вы ехали этот отрезок 3 раза: 4:58, 5:12, 5:40» — история по проездам
    /// обеих отметок, когда они стали местами (`SegmentHistory`).
    ///
    /// Отклонение от брифа только в форме: `{count}` и `{times}` — плейсхолдеры
    /// `{placeholder}`, подставляются ПОСЛЕ `tr()`, как у `journeyPublishIntro`.
    /// `{count}` собирается здесь же из `n` и `nounTimes(lang, n)`, `times` —
    /// готовая строка часов (`SegmentHistory.clock`, через запятую собирает
    /// экран). Живая интерполяция внутри `ru:`/`en:` потеряла бы оба значения
    /// на остальных одиннадцати языках — `tr()` для них читает готовую строку
    /// из таблицы.
    static func segmentHistory(_ lang: LanguageManager.Language, count: Int, times: String) -> String {
        tr(lang, "segmentHistory",
           ru: "Вы ехали этот отрезок {count}: {times}",
           en: "You drove this leg {count}: {times}")
            .replacingOccurrences(of: "{count}", with: "\(count) \(nounTimes(lang, count))")
            .replacingOccurrences(of: "{times}", with: times)
    }
    /// Заголовок подтверждения удаления — как `deleteVehicleConfirm`.
    static func segmentDeleteConfirm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "segmentDeleteConfirm", ru: "Удалить отрезок?", en: "Delete this leg?")
    }

    // MARK: - Путешествие (0.6.6)

    static func journeyWord(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyWord", ru: "Путешествие", en: "Journey")
    }
    static func journeysTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeysTitle", ru: "Путешествия", en: "Journeys")
    }
    /// CTA у выделенных соседних поездок на экране «Мои».
    static func journeyCombine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyCombine", ru: "Объединить в путешествие", en: "Combine into a journey")
    }
    static func journeyOpen(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyOpen", ru: "Открыть путешествие", en: "Open journey")
    }
    static func journeyCreate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyCreate", ru: "Создать путешествие", en: "Create journey")
    }
    /// Заголовок листа сборки. Не «Объединить в путешествие» (это пункт меню,
    /// с которого сюда приходят): открыв лист, человек уже согласился — здесь
    /// он собирает, а не решает заново.
    static func journeyComposeTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyComposeTitle", ru: "Собрать путешествие", en: "Build a journey")
    }
    /// Подсказка над списком. Прежняя («Снимите лишние») описывала работу,
    /// которую лист сам себе создал, отметив всё подряд; эта называет вопрос,
    /// на который отвечают галочки.
    static func journeyComposeHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyComposeHint",
           ru: "Отметьте поездки, которые были одной дорогой",
           en: "Tick the trips that were one road")
    }
    /// Подпись у той поездки, с которой лист открыли.
    static func journeyComposeAnchor(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyComposeAnchor", ru: "Эта поездка", en: "This trip")
    }
    static func journeyTitlePlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyTitlePlaceholder", ru: "Например: Грузия 2026", en: "For example: Georgia 2026")
    }
    /// Переключатель группировки плеч в путешествии.
    static func journeyByDays(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyByDays", ru: "По дням", en: "By day")
    }
    /// Заголовок дня внутри путешествия: «День 1», «День 2»…
    static func journeyDay(_ lang: LanguageManager.Language, _ n: Int) -> String {
        String(format: tr(lang, "journeyDay", ru: "День %d", en: "Day %d"), n)
    }
    /// Диапазон дней, когда несколько сгруппированы вместе: «Дни 3–5».
    static func journeyDays(_ lang: LanguageManager.Language, from: Int, to: Int) -> String {
        String(format: tr(lang, "journeyDays", ru: "Дни %d–%d", en: "Days %d–%d"), from, to)
    }
    /// Ярлык у плеча без выезда из города — вместо расстояния и времени в пути.
    static func journeyAroundTown(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyAroundTown", ru: "по городу", en: "around town")
    }
    /// Второе число в подписи карточки: «6 поездок · 2 по городу».
    ///
    /// Первое число — плечи дороги, местные поездки в него не входят
    /// (`legCount`). Без этой строки подпись врала вычитанием: человек видел
    /// «6 поездок» там, где записей было восемь, и не понимал, куда делись две.
    static func journeyAroundTownCount(_ lang: LanguageManager.Language, count: Int) -> String {
        String(format: tr(lang, "journeyAroundTownCount",
                          ru: "%d по городу", en: "%d around town"), count)
    }
    /// Заголовок свёрнутой стоянки, когда имени места ещё нет: кэш геокодера
    /// холодный или координата в него не попала. Раньше сюда падало «по
    /// городу» — то же самое, что и в строке под заголовком, дважды подряд.
    static func journeyStayFallback(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyStayFallback", ru: "Стоянка", en: "Stay")
    }
    static func journeyDurationLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyDurationLabel", ru: "Длительность", en: "Duration")
    }
    static func journeyDistanceLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyDistanceLabel", ru: "Дистанция", en: "Distance")
    }
    /// Счётчик плеч в карточке итогов — число берётся из `nounTrips`, не отсюда.
    static func journeyLegsLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyLegsLabel", ru: "Плеч", en: "Legs")
    }
    static func journeyDrivingLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyDrivingLabel", ru: "В пути", en: "Driving")
    }
    static func journeyEdit(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyEdit", ru: "Изменить путешествие", en: "Edit journey")
    }
    /// Под выбором дат: «3 поездки в этих датах».
    static func journeyInDates(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyInDates", ru: "в этих датах", en: "in these dates")
    }
    static func journeyDatesEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyDatesEmpty", ru: "В этих датах нет поездок", en: "No trips in these dates")
    }
    static func journeyDates(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyDates", ru: "Даты", en: "Dates")
    }
    static func journeyCover(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyCover", ru: "Обложка", en: "Cover")
    }
    static func journeyRemoveLeg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyRemoveLeg", ru: "Убрать из путешествия", en: "Remove from journey")
    }
    /// В подтверждении «Убрать из путешествия». Говорит обе половины правды:
    /// сама поездка никуда не денется, а вернуть её обратно есть чем — полка
    /// «Убранные поездки» в листе правки. До 0.6.6 здесь стояло «вернуть её
    /// будет нечем», и это было правдой: `excludedTripIds` только рос.
    static func journeyRemoveLegHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyRemoveLegHint",
           ru: "Поездка останется в истории, а вернуть её можно в «Изменить путешествие»",
           en: "The trip stays in your history; you can put it back in Edit journey")
    }
    /// Заголовок полки убранных плеч в листе правки.
    static func journeyRemovedLegs(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyRemovedLegs", ru: "Убранные поездки", en: "Removed trips")
    }
    /// Подпись на карточке убранного плеча: нажатие возвращает его в окно.
    static func journeyReturnLeg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyReturnLeg", ru: "Вернуть", en: "Put back")
    }
    static func journeyDelete(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyDelete", ru: "Удалить путешествие", en: "Delete journey")
    }
    /// Под кнопкой удаления: плечи — свои поездки, они не пропадают вместе с обёрткой.
    static func journeyDeleteHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyDeleteHint", ru: "Поездки останутся", en: "Trips will stay")
    }
    static func journeyOverlaps(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyOverlaps",
           ru: "Эти даты уже заняты другим путешествием",
           en: "These dates belong to another journey")
    }
    static func journeyEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyEmptyTitle", ru: "Пока пусто", en: "Nothing yet")
    }
    static func journeyAddFromTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyAddFromTrip", ru: "Добавить поездку", en: "Add a trip")
    }
    /// Тост после создания: лист уже закрылся, и подтвердить, что оно
    /// случилось, больше нечем.
    static func journeyCreated(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyCreated", ru: "Путешествие создано", en: "Journey created")
    }

    // MARK: - Подсказка путешествия (0.6.6)

    /// Заголовок карточки-подсказки. «Похоже», а не «Это»: правило считает по
    /// ночёвкам и иногда ошибается, и карточка не должна звучать увереннее,
    /// чем она есть.
    static func journeySuggestTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeySuggestTitle", ru: "Похоже на путешествие", en: "Looks like a journey")
    }
    static func journeySuggestCombine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeySuggestCombine", ru: "Объединить", en: "Combine")
    }
    /// «Не сейчас», а не «Нет»: карточка уходит, но человек ничего не терял —
    /// эти же поездки он соберёт руками.
    static func journeyNotNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyNotNow", ru: "Не сейчас", en: "Not now")
    }

    // MARK: - Публикация путешествия (0.6.8)

    /// «…» на экране путешествия — зеркало `publishAction` у поездки.
    static func journeyPublish(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyPublish", ru: "Опубликовать путешествие", en: "Publish journey")
    }
    static func journeyHide(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyHide", ru: "Скрыть путешествие", en: "Hide journey")
    }
    /// Заголовок листа публикации (S5).
    static func journeyPublishTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyPublishTitle", ru: "Опубликовать путешествие", en: "Publish journey")
    }
    /// «Путешествие «Грузия» станет видно другим. Вместе с ним откроется всё,
    /// что сейчас приватно.» Имя — без кавычек, кавычки в строке.
    ///
    /// Абзац НЕ согласован с числом плеч нарочно: приватное плечо бывает одно
    /// («откроются эти поездки» на одной поездке — ошибка на всех тринадцати
    /// языках), а бывает и ни одного — лист показывает этот абзац и тогда,
    /// когда все плечи уже публичны.
    ///
    /// Отклонение от брифа: имя вставляется плейсхолдером `{title}` ПОСЛЕ
    /// `tr()` (как `placeTowards`), а не живой интерполяцией
    /// `\(title)` внутри `ru:`/`en:` — `tr()` для остальных одиннадцати
    /// языков читает ГОТОВУЮ строку из таблицы и не умеет получать `title` в
    /// момент вызова; интерполяция внутри аргументов `tr()` молча теряла бы
    /// имя путешествия на любом языке, кроме русского и английского.
    static func journeyPublishIntro(_ lang: LanguageManager.Language, title: String) -> String {
        tr(lang, "journeyPublishIntro",
           ru: "Путешествие «{title}» станет видно другим. Вместе с ним откроется всё, что сейчас приватно.",
           en: "“{title}” will be visible to others. Everything in it that is private now opens with it.")
            .replacingOccurrences(of: "{title}", with: title)
    }
    /// Подпись у плеча в листе: «12 сен · 480 км · сейчас приватная» — дата и
    /// расстояние экран собирает сам, здесь только хвост.
    static func journeyLegPrivateNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyLegPrivateNow", ru: "сейчас приватная", en: "private now")
    }
    /// «Уже публично: 2 поездки — без изменений.»
    ///
    /// Отклонение от брифа: плейсхолдер `{trips}` несёт уже готовую пару
    /// «число + склонённое слово» (`nounTrips`), а не голое `count` — в
    /// брифе `nounTrips(lang, count)` стоял БЕЗ числа перед собой, и строка
    /// печатала бы «Ещё поездки путешествия…» без количества ни на одном
    /// языке. Число нужно посчитать ДО `tr()` по той же причине, что и
    /// `title` выше: перевод не может сам решить между «2 поездки» и «5
    /// поездок».
    ///
    /// Форма — подпись с двоеточием, БЕЗ согласования с числом. Прежняя фраза
    /// («Ещё {trips} путешествия уже публичные — они не меняются») ломалась на
    /// одном плече на всех проверенных языках: глагол и местоимение стояли во
    /// множественном, а число подставлялось. Плечо бывает одно, и подставить
    /// в готовую фразу правильную форму глагола перевод не может.
    static func journeyPublishAlreadyPublic(_ lang: LanguageManager.Language, count: Int) -> String {
        let trips = "\(count) \(nounTrips(lang, count))"
        return tr(lang, "journeyPublishAlreadyPublic",
           ru: "Уже публично: {trips} — без изменений.",
           en: "Already public: {trips} — unchanged.")
            .replacingOccurrences(of: "{trips}", with: trips)
    }
    /// Кнопка: считает ТОЛЬКО открываемые поездки (макет S5). Тот же
    /// `{trips}`-плейсхолдер, что у `journeyPublishAlreadyPublic`, и по той
    /// же причине.
    static func journeyPublishButton(_ lang: LanguageManager.Language, count: Int) -> String {
        let trips = "\(count) \(nounTrips(lang, count))"
        return tr(lang, "journeyPublishButton",
           ru: "Опубликовать {trips}", en: "Publish {trips}")
            .replacingOccurrences(of: "{trips}", with: trips)
    }
    /// Все плечи уже публичные — открывать нечего, кнопка без числа.
    static func journeyPublishButtonNoLegs(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyPublishButtonNoLegs", ru: "Опубликовать", en: "Publish")
    }
    static func journeyHideTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyHideTitle", ru: "Скрыть путешествие?", en: "Hide journey?")
    }
    /// Обратное несимметрично — и человеку это говорится прямо.
    static func journeyHideMessage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyHideMessage",
           ru: "Другие перестанут видеть путешествие. Его поездки останутся такими, какие они сейчас.",
           en: "Others will stop seeing the journey. Its trips stay as they are now.")
    }
    /// Тост после подтверждения в листе S5 — тот же приём, что `tripHiddenToast`
    /// у поездки.
    static func journeyPublished(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyPublished", ru: "Путешествие опубликовано", en: "Journey published")
    }
    /// Строка в подтверждении «сделать поездку приватной», когда поездка —
    /// плечо публичного путешествия. Тот же `{title}`-приём, что у
    /// `journeyPublishIntro`.
    static func tripPrivateLegOfPublicJourney(_ lang: LanguageManager.Language, title: String) -> String {
        tr(lang, "tripPrivateLegOfPublicJourney",
           ru: "Эта поездка — плечо публичного путешествия «{title}». Оно будет показано без неё.",
           en: "This trip is a leg of the public journey “{title}”. The journey will be shown without it.")
            .replacingOccurrences(of: "{title}", with: title)
    }
    /// Строка на карточке плеча в ленте (S7): «Часть путешествия «Грузия»».
    static func journeyPartOf(_ lang: LanguageManager.Language, title: String) -> String {
        tr(lang, "journeyPartOf", ru: "Часть путешествия «{title}»", en: "Part of “{title}”")
            .replacingOccurrences(of: "{title}", with: title)
    }
    /// Подпись плитки у чужого путешествия (S6): приватные плечи автора не
    /// считаются и не упоминаются.
    static func journeyPublicLegsLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyPublicLegsLabel", ru: "плеч · публичных", en: "legs · public")
    }
    /// Заглушка `PublicJourneyView` (S6) — путешествие скрыли, удалили, или
    /// запрос не дошёл. Один ответ на все три причины, как у
    /// `publicVehicleUnavailable`: сообщение не обязано отличать «спрятано» от
    /// «не смогли спросить».
    static func journeyUnavailable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "journeyUnavailable",
           ru: "Путешествие недоступно.",
           en: "This journey isn't available.")
    }

    /// Вопрос про дом задаётся ОДИН раз: без дома подсказок нет вовсе.
    static func homeQuestionTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeQuestionTitle", ru: "Это ваш дом?", en: "Is this your home?")
    }
    static func homeQuestionHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeQuestionHint",
           ru: "Так приложение поймёт, где начинаются путешествия",
           en: "So the app knows where journeys begin")
    }
    static func homeYes(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeYes", ru: "Да, это дом", en: "Yes, that's home")
    }
    static func homeNo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeNo", ru: "Нет", en: "No")
    }

    static func notifTripStopTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifTripStopTitle", ru: "Поездка закончена?", en: "Trip finished?")
    }
    enum TripStopReason {
        case bluetooth
        case inactivity
    }
    /// `minutes == nil` — спрашиваем, но сами не завершаем. Хвост про
    /// автозавершение тогда был бы обещанием, которого код не держит: ровно
    /// такое обещание и разорвало человеку поездку в сентябре 2026.
    static func notifTripStopBody(_ lang: LanguageManager.Language, minutes: Int?, reason: TripStopReason) -> String {
        let cause: String
        switch reason {
        case .bluetooth:
            cause = tr(lang, "notifStopCauseBluetooth",
                       ru: "Bluetooth отключился.", en: "Bluetooth disconnected.")
        case .inactivity:
            cause = tr(lang, "notifStopCauseInactivity",
                       ru: "Машина не движется.", en: "Vehicle isn't moving.")
        }
        guard let minutes else {
            let ask: String
            switch lang {
            case .ru: ask = "Завершить запись?"
            case .en: ask = "Stop recording?"
            case .de: ask = "Aufzeichnung beenden?"
            case .es: ask = "¿Detener la grabación?"
            case .fr: ask = "Arrêter l'enregistrement ?"
            case .it: ask = "Interrompere la registrazione?"
            case .pl: ask = "Zakończyć nagrywanie?"
            case .id: ask = "Hentikan perekaman?"
            case .tr: ask = "Kayıt durdurulsun mu?"
            case .fil: ask = "Ihinto ang pag-record?"
            case .uk: ask = "Завершити запис?"
            case .kk: ask = "Жазуды аяқтау керек пе?"
            case .pt: ask = "Parar a gravação?"
            }
            return "\(cause) \(ask)"
        }

        let mins = "\(minutes) \(minutesUnitShort(lang))"
        let tail: String
        switch lang {
        case .ru: tail = "Автозавершение через \(mins)"
        case .en: tail = "Auto-stop in \(mins)"
        case .de: tail = "Automatisches Ende in \(mins)"
        case .es: tail = "Fin automático en \(mins)"
        case .fr: tail = "Arrêt automatique dans \(mins)"
        case .it: tail = "Chiusura automatica tra \(mins)"
        case .pl: tail = "Automatyczne zakończenie za \(mins)"
        case .id: tail = "Berhenti otomatis dalam \(mins)"
        case .tr: tail = "\(mins) içinde otomatik olarak bitecek"
        case .fil: tail = "Awtomatikong titigil sa loob ng \(mins)"
        case .uk: tail = "Автозавершення через \(mins)"
        case .kk: tail = "\(mins) кейін автоматты аяқталады"
        case .pt: tail = "Encerramento automático em \(mins)"
        }
        return "\(cause) \(tail)"
    }
    static func notifStopNowAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifStopNowAction", ru: "Завершить сейчас", en: "Stop Now")
    }
    static func notifContinueAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifContinueAction", ru: "Продолжить", en: "Continue")
    }
    static func notifAutoStartTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifAutoStartTitle", ru: "Запись началась", en: "Recording started")
    }
    static func notifAutoStartBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifAutoStartBody",
           ru: "TripTrack автоматически начал запись",
           en: "TripTrack automatically started recording")
    }
    /// Canon 510:119 — saving the share card needs somewhere to save it to.
    static func photoAccessAlertTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoAccessAlertTitle",
           ru: "Разрешите доступ к Фото",
           en: "Allow access to Photos")
    }
    static func photoAccessAlertBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoAccessAlertBody",
           ru: "Чтобы сохранить карточку поездки в Фото, откройте доступ в Настройках.",
           en: "To save the trip card to Photos, allow access in Settings.")
    }
    static func close(_ lang: LanguageManager.Language) -> String {
        tr(lang, "close", ru: "Закрыть", en: "Close")
    }
    /// «Получен 14 мая 2026 · Дача и обратно» (Figma 117:1582). The trip is
    /// what makes the date mean anything, so it joins the line when we know it.
    /// The tail of «Получено 15 раз · последний 9 августа 2026» — lowercase
    /// on purpose, it continues a sentence rather than starting one.
    static func badgeLastEarned(_ lang: LanguageManager.Language, date: Date) -> String {
        let day = longDate(date, lang)
        switch lang {
        case .ru: return "последний \(day)"
        case .en: return "last on \(day)"
        case .de: return "zuletzt am \(day)"
        case .es: return "el último el \(day)"
        case .fr: return "le dernier le \(day)"
        case .it: return "l'ultimo il \(day)"
        case .pl: return "ostatni \(day)"
        case .id: return "terakhir \(day)"
        case .tr: return "son olarak \(day)"
        case .fil: return "huling \(day)"
        case .uk: return "останній \(day)"
        case .kk: return "соңғысы \(day)"
        case .pt: return "o último em \(day)"
        }
    }

    /// «14 мая 2026» in whatever the language writes a long date as — the
    /// template, not a hand-written `dateFormat`, so German gets «14. Mai
    /// 2026» and English «May 14, 2026» instead of a Russian day-first order.
    static func longDate(_ date: Date, _ lang: LanguageManager.Language) -> String {
        let f = DateFormatter()
        f.locale = lang.locale
        f.setLocalizedDateFormatFromTemplate("d MMMM yyyy")
        return f.string(from: date)
    }
    static func badgeEarnedOn(
        _ lang: LanguageManager.Language,
        date: Date,
        tripTitle: String?
    ) -> String {
        let prefix = tr(lang, "badgeEarnedOnPrefix", ru: "Получен", en: "Earned")
        var line = "\(prefix) \(longDate(date, lang))"
        if let tripTitle, !tripTitle.isEmpty {
            line += " · \(tripTitle)"
        }
        return line
    }
    static func noCommentsYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noCommentsYet",
           ru: "Пока никто ничего не написал.",
           en: "Nobody has written anything yet.")
    }
    static func addReaction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "addReaction", ru: "Поставить реакцию", en: "Add a reaction")
    }

    // MARK: - Locked social sections on a private trip (Figma 545:499)

    static func publishForReactionsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishForReactionsTitle",
           ru: "Опубликуйте, чтобы получить реакции",
           en: "Publish to get reactions")
    }
    static func publishForReactionsBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishForReactionsBody",
           ru: "Появятся, когда поездка станет публичной",
           en: "They appear once the trip is public")
    }
    static func publishForCommentsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishForCommentsTitle",
           ru: "Опубликуйте, чтобы открыть обсуждение",
           en: "Publish to open the discussion")
    }
    static func publishForCommentsBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishForCommentsBody",
           ru: "Обсуждение доступно на публичных поездках",
           en: "The discussion lives on public trips")
    }

    // MARK: - Photo picker (Figma 117:587)

    static func choosePhotosTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "choosePhotosTitle", ru: "Выберите фото", en: "Choose photos")
    }
    /// Просмотр снимка по долгому нажатию в выборе фото (0.9.6).
    static func photoPickerSelect(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoPickerSelect", ru: "Выбрать", en: "Select")
    }
    static func photoPickerDeselect(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoPickerDeselect", ru: "Убрать из выбранных", en: "Deselect")
    }
    static func photoPickerPreview(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoPickerPreview", ru: "Посмотреть крупно", en: "View larger")
    }
    static func managePhotoAccess(_ lang: LanguageManager.Language) -> String {
        tr(lang, "managePhotoAccess", ru: "Показать больше фото…", en: "Show more photos…")
    }
    static func noPhotosInLibrary(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noPhotosInLibrary",
           ru: "В медиатеке нет фотографий",
           en: "No photos in your library")
    }
    static func photoAccessDenied(_ lang: LanguageManager.Language) -> String {
        tr(lang, "photoAccessDenied",
           ru: "Нет доступа к фотографиям. Разрешите его в Настройках, чтобы добавить снимки к поездке.",
           en: "No access to photos. Allow it in Settings to attach photos to a trip.")
    }

    /// Where along the route a chart sample sits: «212-й км» / «km 212».
    /// «212-й км» или «212-я миля» — подпись под точкой графика.
    ///
    /// Дверь одна, а слов два, и слова живут в РАЗНЫХ функциях: «миля» в
    /// русском и украинском женского рода, и порядковое при ней меняет
    /// окончание («212-й км», но «212-я миля»). Подстановкой одного слова
    /// вместо другого это не чинится, поэтому вторая таблица написана целиком,
    /// а не вторым аргументом к первой.
    ///
    /// Вход километровый: график строится по накопленным километрам маршрута
    /// (`DetailChartPoint.x`), как и весь трек. Перевод — здесь, у показа.
    static func chartDistanceMark(
        _ lang: LanguageManager.Language, unit: DistanceUnit, km: Double
    ) -> String {
        switch unit {
        case .km:    return chartKmMark(lang, km: km)
        case .miles: return chartMileMark(lang, miles: km * 1000 / DistanceUnit.metresPerMile)
        }
    }

    /// «212-я миля».
    ///
    /// Символ `mi` стоит ровно там, где метрическая таблица рядом ставит
    /// символ `km`, а склоняемое слово — там, где она ставит «км» кириллицей:
    /// в русском, украинском и казахском. Придумывать девяти языкам
    /// существительное «миля» там, где у них и «километр» сокращён, значило бы
    /// выдумать девять переводов, которых никто не проверял.
    static func chartMileMark(_ lang: LanguageManager.Language, miles: Double) -> String {
        let n = max(0, Int(miles.rounded()))
        switch lang {
        case .ru: return "\(n)-я миля"
        case .en: return "mi \(n)"
        case .de: return "mi \(n)"
        case .es: return "mi \(n)"
        case .fr: return "mi \(n)"
        case .it: return "mi \(n)"
        case .pl: return "\(n). mi"
        case .id: return "mi \(n)"
        case .tr: return "\(n). mi"
        case .fil: return "mi \(n)"
        case .uk: return "\(n)-\(ukrainianOrdinalFeminine(n)) миля"
        case .kk: return "\(n)-миля"
        case .pt: return "mi \(n)"
        }
    }

    /// Наращение украинского порядкового ЖЕНСКОГО рода: «1-ша», «2-га»,
    /// «3-тя», «7-ма», «40-ва», «1000-на», у остальных «-та».
    ///
    /// В русском такой функции нет и не нужно: все женские порядковые
    /// оканчиваются на «-ая/-яя», поэтому «212-я» верно для любого числа. В
    /// украинском форм пять, и выбирает их ПОСЛЕДНЕЕ слово числительного:
    /// «двісті двадцять перша» — «221-ша», «двісті двадцять друга» —
    /// «222-га». Фиксированное «-та», стоявшее здесь при рождении мильной
    /// таблицы, верно только для окончаний 4, 5, 6, 9 и для 11–19.
    ///
    /// Единственный вызывающий — `chartMileMark`. Километровая отметка рядом
    /// наращения не требует: «км» мужского рода, и «-й» подходит всем.
    private static func ukrainianOrdinalFeminine(_ n: Int) -> String {
        let value = abs(n)
        // Одинадцята … дев'ятнадцята — все на «-та», и последняя цифра тут
        // ничего не решает: «111-та», а не «111-ша».
        if (11...19).contains(value % 100) { return "та" }
        switch value % 10 {
        case 1: return "ша"   // перша
        case 2: return "га"   // друга
        case 3: return "тя"   // третя
        case 7, 8: return "ма" // сьома, восьма
        case 0:
            // Круглые числа идут не по цифре, а по слову: сорокова и тисячна
            // выпадают из общего «-та».
            if value % 100 == 40 { return "ва" }
            if value != 0, value % 1000 == 0 { return "на" }
            return value == 0 ? "ва" : "та" // нульова / десята, сота
        default: return "та"  // четверта, п'ята, шоста, дев'ята
        }
    }

    static func chartKmMark(_ lang: LanguageManager.Language, km: Double) -> String {
        let n = max(0, Int(km.rounded()))
        switch lang {
        case .ru: return "\(n)-й км"
        case .en: return "km \(n)"
        case .de: return "km \(n)"
        case .es: return "km \(n)"
        case .fr: return "km \(n)"
        case .it: return "km \(n)"
        case .pl: return "\(n). km"
        case .id: return "km \(n)"
        case .tr: return "\(n). km"
        case .fil: return "km \(n)"
        case .uk: return "\(n)-й км"
        case .kk: return "\(n)-км"
        case .pt: return "km \(n)"
        }
    }

    // MARK: - Trip edit sheet (Figma 543:119)

    static func editTripTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "editTripTitle", ru: "Редактировать поездку", en: "Edit trip")
    }
    static func tripTitleLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripTitleLabel", ru: "Название", en: "Name")
    }
    static func vehicleSectionLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleSectionLabel", ru: "Машина", en: "Car")
    }
    static func accessSectionLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "accessSectionLabel", ru: "Доступ", en: "Access")
    }
    /// Under the access row: what the current state actually means, since
    /// «Видна всем» and «Только вы» each describe half of it.
    static func privacyPublicHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyPublicHint",
           ru: "Публичная — в общей ленте",
           en: "Public — in the shared feed")
    }
    static func privacyOnlyMeHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyOnlyMeHint",
           ru: "Приватная — видите только вы",
           en: "Private — only you can see it")
    }

    /// A trip too short to be worth keeping was deleted on stop. Saying so is
    /// the whole point: the alternative is a recording that silently
    /// evaporates, which reads as data loss rather than as housekeeping.
    static func junkTripDiscarded(_ lang: LanguageManager.Language) -> String {
        tr(lang, "junkTripDiscarded",
           ru: "Поездка не сохранена — слишком короткая",
           en: "Trip not saved — too short")
    }
    static func notifAutoStartFailedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifAutoStartFailedTitle",
           ru: "Запись не началась",
           en: "Recording didn't start")
    }
    /// Names the obstacle when we know it — «что-то пошло не так» is useless
    /// standing at the car, while «нет доступа к геолокации» can be acted on.
    static func notifAutoStartFailedBody(
        _ lang: LanguageManager.Language,
        reason: MapViewModel.StartRefusal?
    ) -> String {
        switch reason {
        case .locationDenied:
            return tr(lang, "notifStartFailedNoGeo",
                      ru: "Нет доступа к геолокации — включите его в Настройках",
                      en: "No location access — turn it on in Settings")
        case .recoveryPending:
            return tr(lang, "notifStartFailedRecovery",
                      ru: "Сначала завершите прошлую поездку — откройте приложение",
                      en: "Finish the previous trip first — open the app")
        case .noFix, .unknown, .none:
            return tr(lang, "notifStartFailedManual",
                      ru: "Откройте приложение и начните поездку вручную",
                      en: "Open the app and start the trip manually")
        }
    }
    static func notifAutoStopTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifAutoStopTitle", ru: "Поездка завершена", en: "Trip completed")
    }
    /// «12,4 км · 23 мин» — тело уведомления об автозавершении.
    ///
    /// Расстояние приезжает сюда УЖЕ С ПОДПИСЬЮ, готовой строкой от `Measure`,
    /// и дописывать единицу здесь нечем и незачем. Так было не всегда: пока
    /// параметр назывался `km:`, а подпись дописывалась вот этой самой
    /// строкой, уведомление печатало мили и подписывало их словом «км» —
    /// поездка в 200 км читалась с локскрина как «124,3 км». Разлучать число
    /// и его подпись нельзя нигде, но на экране блокировки особенно: эту
    /// строку уже не исправить, её можно только удалить.
    static func notifAutoStopSummary(
        _ lang: LanguageManager.Language, distance: String, time: String
    ) -> String {
        "\(distance) · \(time)"
    }
    static func notifAutoStopBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifAutoStopBody", ru: "Автозавершение поездки", en: "Auto-stopping trip")
    }
    /// Черновик начат — тихо, без звука (спека §3.1): человек за рулём.
    static func notifDraftStartedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifDraftStartedTitle", ru: "Пишу поездку", en: "Recording a trip")
    }
    static func notifDraftStartedBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifDraftStartedBody", ru: "В конце спрошу, ваша ли она", en: "I'll ask at the end if it's yours")
    }
    static func notifDraftConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifDraftConfirmTitle", ru: "Поездка записана", en: "Trip recorded")
    }
    /// `{distance}` — уже напечатанное `Measure` расстояние с единицей.
    static func notifDraftConfirmBody(_ lang: LanguageManager.Language, distance: String) -> String {
        tr(lang, "notifDraftConfirmBody", ru: "{distance}. Ваша?", en: "{distance}. Yours?")
            .replacingOccurrences(of: "{distance}", with: distance)
    }
    /// «Моя» — и в уведомлении, и на плашке черновика: одно слово на одно
    /// решение.
    static func draftConfirm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftConfirm", ru: "Моя", en: "Mine")
    }
    static func draftDiscard(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftDiscard", ru: "Удалить", en: "Delete")
    }
    /// Пометка черновика в «Я» (спека §3.3).
    // MARK: - Черновики (0.8.2)

    /// Заголовок раздела на «Я» и шапки списка.
    static func draftsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftsTitle", ru: "Черновики", en: "Drafts")
    }

    /// «Последняя вчера, 18:01» — подпись карточки раздела.
    static func draftsCardLast(_ lang: LanguageManager.Language,
                               date: String, time: String) -> String {
        tr(lang, "draftsCardLast", ru: "Последняя {date}, {time}", en: "Last {date}, {time}")
            .replacingOccurrences(of: "{date}", with: date)
            .replacingOccurrences(of: "{time}", with: time)
    }

    /// «Все мои · 3» — кнопка под списком.
    static func draftsAllMine(_ lang: LanguageManager.Language, count: Int) -> String {
        tr(lang, "draftsAllMine", ru: "Все мои · {count}", en: "All mine · {count}")
            .replacingOccurrences(of: "{count}", with: formattedCount(count, lang: lang))
    }

    /// «Мои · 2» — кнопка режима выбора.
    static func draftsMineCount(_ lang: LanguageManager.Language, count: Int) -> String {
        tr(lang, "draftsMineCount", ru: "Мои · {count}", en: "Mine · {count}")
            .replacingOccurrences(of: "{count}", with: formattedCount(count, lang: lang))
    }

    static func draftsSelect(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftsSelect", ru: "Выбрать", en: "Select")
    }

    static func draftsSelectAll(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftsSelectAll", ru: "Все", en: "All")
    }

    /// «Выбрано 2» — по центру шапки в режиме выбора.
    static func draftsSelectedCount(_ lang: LanguageManager.Language, count: Int) -> String {
        tr(lang, "draftsSelectedCount", ru: "Выбрано {count}", en: "{count} selected")
            .replacingOccurrences(of: "{count}", with: formattedCount(count, lang: lang))
    }

    /// Подпись вкладки «Я», когда на ней горит точка (спека §9): голосовой
    /// доступ обязан сказать то же, что показывает глазу точка.
    static func draftsTabHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftsTabHint",
           ru: "есть новые черновики",
           en: "new drafts waiting")
    }
    static func draftsEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftsEmptyTitle", ru: "Черновиков нет", en: "No drafts")
    }

    static func draftsEmptyBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftsEmptyBody",
           ru: "Поездки, записанные автоматически, появятся здесь",
           en: "Trips recorded automatically will show up here")
    }

    /// «Удалить черновик?» и «Удалить 3 черновика?» — один заголовок на оба
    /// случая: число и форма слова считает `nounDrafts`.
    static func draftsDeleteTitle(_ lang: LanguageManager.Language, count: Int) -> String {
        guard count > 1 else {
            return tr(lang, "draftsDeleteOne", ru: "Удалить черновик?", en: "Delete draft?")
        }
        return tr(lang, "draftsDeleteMany", ru: "Удалить {count} {noun}?", en: "Delete {count} {noun}?")
            .replacingOccurrences(of: "{count}", with: formattedCount(count, lang: lang))
            .replacingOccurrences(of: "{noun}", with: nounDrafts(lang, count))
    }

    /// Отмены в приложении нет — и текст диалога говорит об этом прямо.
    static func draftsDeleteBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftsDeleteBody",
           ru: "Запись поездки исчезнет, вернуть её будет нельзя.",
           en: "The recording will be gone for good.")
    }

    static func draftBannerTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftBannerTitle", ru: "Это ваша поездка?", en: "Is this your trip?")
    }
    /// Объясняет цену молчания: пока не подтверждена, поездки нет ни в атласе,
    /// ни в статистике (спека §3.2).
    static func draftBannerBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftBannerBody",
           ru: "Её записал автотрекинг. Пока вы не подтвердите, её нет ни в атласе, ни в статистике.",
           en: "Auto-tracking recorded it. Until you confirm, it stays out of the Atlas and your stats.")
    }
    /// Метка на экране записи (спека §3.1).
    static func draftRecordingLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "draftRecordingLabel", ru: "Черновик", en: "Draft")
    }
    static func bluetoothAudio(_ lang: LanguageManager.Language) -> String {
        tr(lang, "bluetoothAudio", ru: "Bluetooth-аудио", en: "Bluetooth Audio")
    }
    static func strongSignal(_ lang: LanguageManager.Language) -> String {
        tr(lang, "strongSignal", ru: "Сильный сигнал", en: "Strong signal")
    }
    static func mediumSignal(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mediumSignal", ru: "Средний сигнал", en: "Medium signal")
    }
    static func weakSignal(_ lang: LanguageManager.Language) -> String {
        tr(lang, "weakSignal", ru: "Слабый сигнал", en: "Weak signal")
    }
    static func done(_ lang: LanguageManager.Language) -> String {
        tr(lang, "done", ru: "Готово", en: "Done")
    }
    static func car(_ lang: LanguageManager.Language) -> String {
        tr(lang, "car", ru: "Автомобиль", en: "Car")
    }
    static func added(_ lang: LanguageManager.Language) -> String {
        tr(lang, "added", ru: "Добавлено", en: "Added")
    }
    static func linked(_ lang: LanguageManager.Language) -> String {
        tr(lang, "linked", ru: "Привязано", en: "Linked")
    }

    // MARK: - Auth

    static func guest(_ lang: LanguageManager.Language) -> String {
        tr(lang, "guest", ru: "Гость", en: "Guest")
    }
    static func signInToSync(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInToSync", ru: "Войдите для синхронизации", en: "Sign in to sync trips")
    }
    static func signedIn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signedIn", ru: "Вы вошли", en: "Signed in")
    }
    static func synced(_ lang: LanguageManager.Language) -> String {
        tr(lang, "synced", ru: "Синхронизировано", en: "Synced")
    }
    static func syncComingSoon(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncComingSoon", ru: "Синхронизация скоро", en: "Sync coming soon")
    }
    static func signOut(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signOut", ru: "Выйти", en: "Sign out")
    }
    static func signOutConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signOutConfirmTitle", ru: "Выйти?", en: "Sign out?")
    }
    static func signOutConfirmMessage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signOutConfirmMessage",
           ru: "Ваши поездки останутся на устройстве",
           en: "Your trips will remain on this device")
    }
    static func deleteAccount(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteAccount", ru: "Удалить аккаунт", en: "Delete account")
    }
    /// The settings row. Same words as the canon frame (117:1412 danger row).
    static func deleteAccountTitle(_ lang: LanguageManager.Language) -> String {
        deleteAccount(lang)
    }
    /// «Безвозвратно, везде» is a promise, and the flow behind it keeps it:
    /// the server account AND everything this device holds — see
    /// `LocalDataWipe`.
    /// «Везде» было неправдой: `LocalDataWipe` стирает только этот телефон, на
    /// втором с тем же аккаунтом локальные поездки остаются.
    static func deleteAccountSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteAccountSubtitle", ru: "Безвозвратно: сервер и этот телефон", en: "Permanently: server and this phone")
    }
    static func deleteAccountConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteAccountConfirmTitle", ru: "Удалить аккаунт?", en: "Delete account?")
    }
    /// Names everything that goes, in the order the user would miss it.
    /// A destructive dialog that hedges is worse than none: this one has to
    /// leave nobody surprised afterwards.
    /// Подписку ведёт Apple, а не наш сервер: удаление аккаунта отвязывает
    /// её на сервере, но списания не останавливает (App Review 5.1.1(v)).
    static func deleteAccountConfirmBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteAccountConfirmBody",
           ru: "Аккаунт и всё, что на сервере — поездки, фото, машины, реакции и комментарии — удаляются навсегда. Поездки и фото на этом устройстве тоже будут стёрты. Вернуть это будет нельзя. Подписка PRO через Apple ID сама не отменится — отмените её в настройках App Store.",
           en: "Your account and everything on the server — trips, photos, vehicles, reactions and comments — are deleted for good. The trips and photos on this device are erased too. There is no way back. A PRO subscription through your Apple ID is not cancelled by this — cancel it in your App Store settings.")
    }
    static func deleteAccountConfirmAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteAccountConfirmAction", ru: "Удалить навсегда", en: "Delete forever")
    }
    static func deleteAccountFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteAccountFailed",
           ru: "Не удалось удалить аккаунт. Попробуйте ещё раз.",
           en: "Couldn't delete account. Please try again.")
    }
    static func dangerZone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "dangerZone", ru: "Опасная зона", en: "Danger zone")
    }

    // MARK: - Sync status sheet

    static func syncStatusTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusTitle", ru: "Очередь синхронизации", en: "Sync queue")
    }
    static func syncStatusPendingHeader(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusPendingHeader", ru: "В очереди", en: "Pending")
    }
    static func syncStatusFailedHeader(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusFailedHeader", ru: "Не удалось", en: "Failed")
    }
    static func syncStatusEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusEmpty", ru: "Всё синхронизировано.", en: "Everything is up to date.")
    }
    static func syncStatusRetry(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusRetry", ru: "Повторить сейчас", en: "Retry now")
    }
    static func syncStatusNowLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusNowLabel", ru: "Сейчас", en: "Now")
    }
    static func syncAttemptsLabel(_ count: Int, _ lang: LanguageManager.Language) -> String {
        let word: String
        switch lang {
        case .ru: word = plural(lang, count, one: "попытка", few: "попытки", many: "попыток")
        case .en: word = plural(lang, count, one: "attempt", many: "attempts")
        case .de: word = plural(lang, count, one: "Versuch", many: "Versuche")
        case .es: word = plural(lang, count, one: "intento", many: "intentos")
        case .fr: word = plural(lang, count, one: "tentative", many: "tentatives")
        case .it: word = plural(lang, count, one: "tentativo", many: "tentativi")
        case .pl: word = plural(lang, count, one: "próba", few: "próby", many: "prób")
        case .id: word = "percobaan"
        case .tr: word = "deneme"
        case .fil: word = plural(lang, count, one: "pagsubok", many: "pagsubok")
        case .uk: word = plural(lang, count, one: "спроба", few: "спроби", many: "спроб")
        case .kk: word = "әрекет"
        case .pt: word = plural(lang, count, one: "tentativa", many: "tentativas")
        }
        return "\(count) \(word)"
    }

    // MARK: - Sign-in prompt sheet

    static func signInPromptReact(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptReact", ru: "Войдите, чтобы реагировать", en: "Sign in to react")
    }
    static func signInPromptFollow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptFollow", ru: "Войдите, чтобы подписаться", en: "Sign in to follow")
    }
    static func signInPromptShare(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptShare", ru: "Войдите, чтобы поделиться", en: "Sign in to share")
    }
    static func signInPromptSync(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptSync", ru: "Войдите для синхронизации", en: "Sign in to sync")
    }
    static func signInPromptPublish(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptPublish", ru: "Войдите, чтобы опубликовать", en: "Sign in to publish")
    }
    static func signInPromptCompanions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptCompanions",
           ru: "Войдите, чтобы звать попутчиков",
           en: "Sign in to invite companions")
    }
    static func signInPromptGeneric(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptGeneric", ru: "Войдите в TripTrack", en: "Sign in to TripTrack")
    }
    static func signInPromptSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptSubtitle",
           ru: "Реакции, подписки и публикация — после входа. Ваши поездки остаются на устройстве.",
           en: "Reactions, follows and publishing — after you sign in. Your trips stay on your device.")
    }
    static func signInLoading(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInLoading", ru: "Входим…", en: "Signing in…")
    }
    static func signInErrorRetry(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInErrorRetry",
           ru: "Не удалось войти. Попробуйте ещё раз.",
           en: "Couldn't sign in. Please try again.")
    }
    /// Legal footnote with a tappable Markdown link on the last word.
    static func signInLegalMarkdown(_ lang: LanguageManager.Language, termsURL: String) -> String {
        let terms = "[\(tr(lang, "signInLegalTermsWord", ru: "условиями", en: "terms"))](\(termsURL))"
        switch lang {
        case .ru: return "Продолжая, вы соглашаетесь с \(terms)"
        case .en: return "By continuing, you agree to the \(terms)"
        case .de: return "Wenn Sie fortfahren, stimmen Sie den \(terms) zu"
        case .es: return "Si continúas, aceptas las \(terms)"
        case .fr: return "En continuant, vous acceptez les \(terms)"
        case .it: return "Continuando, accetti i \(terms)"
        case .pl: return "Kontynuując, akceptujesz \(terms)"
        case .id: return "Dengan melanjutkan, Anda menyetujui \(terms)"
        case .tr: return "Devam ederek \(terms) kabul edersiniz"
        case .fil: return "Sa pagpapatuloy, sumasang-ayon ka sa \(terms)"
        case .uk: return "Продовжуючи, ви погоджуєтесь з \(terms)"
        case .kk: return "Жалғастыра отырып, сіз \(terms) қабылдайсыз"
        case .pt: return "Ao continuar, você concorda com os \(terms)"
        }
    }
    /// Один текст на две причины: Apple отказал, или Apple одобрил, а не
    /// принял наш сервер (`auth.lastAuthError`). Прежний «проверьте iCloud»
    /// во втором случае винил человека в нашей ошибке.
    static func signInPromptAppleFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInPromptAppleFailed",
           ru: "Не получилось войти через Apple. Проверьте интернет и вход в Apple ID в настройках и попробуйте ещё раз.",
           en: "Couldn't sign in with Apple. Check your connection and your Apple ID in Settings, then try again.")
    }
    static func signInFailedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInFailedTitle", ru: "Не удалось войти", en: "Sign in failed")
    }
    static func ok(_ lang: LanguageManager.Language) -> String {
        tr(lang, "ok", ru: "ОК", en: "OK")
    }

    // MARK: - Guest mode banners / CTAs

    static func guestFeedBanner(_ lang: LanguageManager.Language) -> String {
        tr(lang, "guestFeedBanner",
           ru: "Войдите, чтобы подписываться и реагировать",
           en: "Sign in to follow and react")
    }
    static func syncCardKicker(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncCardKicker", ru: "СИНХРОНИЗАЦИЯ", en: "SYNC")
    }
    static func syncCardTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncCardTitle",
           ru: "Поездки на всех устройствах",
           en: "Your trips on every device")
    }
    /// Одного входа мало: приватные поездки уходят на сервер только при
    /// включённой синхронизации (`AuthService.performFirstSync`), а кнопка на
    /// карточке — только вход.
    static func syncCardBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncCardBody",
           ru: "Войдите, а потом включите синхронизацию в настройках — тогда история появится на других устройствах. Сейчас все поездки здесь.",
           en: "Sign in, then turn on sync in settings to see your history on other devices. All your trips are here for now.")
    }
    static func syncCardLater(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncCardLater",
           ru: "Можно позже — ничего не потеряется",
           en: "You can do it later — nothing gets lost")
    }
    /// Apple's official SIWA wording (App Review requires it on custom
    /// HIG-styled buttons — AppleSignInButton renders this).
    static func signInWithApple(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInWithApple", ru: "Войти через Apple", en: "Sign in with Apple")
    }
    /// Soft session expiry (AuthService.needsReauth): the server rejected our
    /// refresh token, nothing was wiped, the user just needs a fresh SIWA
    /// pass. Copy must reassure — the 2026-08 incident read as "the app
    /// logged me out and lost my trip", when the data was intact all along.
    static func sessionExpiredTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sessionExpiredTitle",
           ru: "Нужно войти снова",
           en: "Please sign in again")
    }
    static func sessionExpiredBody(_ lang: LanguageManager.Language) -> String {
        // Location-neutral on purpose: on a freshly-restored second device
        // the trips live on the SERVER, and this card can render right under
        // the «no trips yet» empty state — "safe on this phone" would be
        // contradicted on the same screen.
        tr(lang, "sessionExpiredBody",
           ru: "Сессия истекла — такое бывает после долгого офлайна. Ничего не потерялось: войдите — и синхронизация продолжится сама.",
           en: "Your session expired — this can happen after a long time offline. Nothing was lost: sign in and sync will pick up where it left off.")
    }

    // MARK: - Entity / action labels (used by sync status sheet)

    static func entityVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "entityVehicle", ru: "Машина", en: "Vehicle")
    }
    /// Название сущности в листе синка.
    ///
    /// ПОЧЕМУ каждый тип обязан иметь свою строку: пропущенный `case` здесь не
    /// ловится ничем. `LocalizationTests` сверяют ТАБЛИЦЫ друг с другом, а тип
    /// сущности — это switch в коде, ключа под него в таблицах нет вовсе.
    /// Так `.journey` (0.6.6) писался «Journey» на всех тринадцати языках, а
    /// `.vehiclePhoto` (0.6.4) превращался в «Vehiclephoto» — оба через
    /// `default`. `default` остаётся страховкой для типа, который заведут
    /// завтра, но существующие через него проходить не должны.
    static func entityLabel(_ type: String, _ lang: LanguageManager.Language) -> String {
        switch type {
        case "trip":     return tripTitle(lang)
        case "vehicle":  return entityVehicle(lang)
        case "photo":    return photoShort(lang)
        // Своего ключа у фотографии машины нет и не заводится: склейка двух
        // существующих слов через «·» читается в любом языке, а «Фото машины»
        // пришлось бы склонять в тринадцати. Тем же «·» лист отделяет действие.
        case "vehiclePhoto": return "\(entityVehicle(lang)) · \(photoShort(lang))"
        case "journey":  return journeyWord(lang)
        case "settings": return settingsTitle(lang)
        default:         return type.capitalized
        }
    }
    /// Действие в листе синка. Правило то же, что у `entityLabel` выше:
    /// существующие действия через `default` проходить не должны — так
    /// `.unpublish` писался «Unpublish» на всех тринадцати языках.
    static func actionLabel(_ action: String, _ lang: LanguageManager.Language) -> String {
        switch action {
        case "upload": return tr(lang, "actionUpload", ru: "Загрузка", en: "Upload")
        case "update": return tr(lang, "actionUpdate", ru: "Обновление", en: "Update")
        case "delete": return tr(lang, "actionDelete", ru: "Удаление", en: "Delete")
        // Не «удаление»: поездка остаётся на телефоне, уходит только её
        // публичная копия с сервера.
        case "unpublish": return tr(lang, "actionUnpublish", ru: "Снятие с публикации", en: "Unpublishing")
        default:       return action.capitalized
        }
    }

    // MARK: - Garage (v0.6.0 redesign)

    static func vehicleMainLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleMainLabel", ru: "Основная", en: "Main")
    }
    static func myVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myVehicle", ru: "Мой автомобиль", en: "My Vehicle")
    }
    static func renameVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "renameVehicle", ru: "Переименовать", en: "Rename")
    }
    static func deleteVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteVehicle", ru: "Удалить транспорт", en: "Delete vehicle")
    }
    static func deleteVehicleConfirm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteVehicleConfirm", ru: "Удалить транспорт?", en: "Delete this transport?")
    }
    static func makeMainVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "makeMainVehicle", ru: "Сделать основной", en: "Make main")
    }
    static func odometerLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "odometerLabel", ru: "Одометр", en: "Odometer")
    }
    static func avgConsumptionLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avgConsumptionLabel", ru: "Ср. расход", en: "Avg. consumption")
    }
    static func stickersLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stickersLabel", ru: "Стикеры", en: "Stickers")
    }
    static func fuelSectionLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuelSectionLabel", ru: "Расход топлива", en: "Fuel consumption")
    }
    static func fuelCityRow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuelCityRow", ru: "Расход в городе", en: "City consumption")
    }
    static func fuelHighwayRow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuelHighwayRow", ru: "Расход на трассе", en: "Highway consumption")
    }
    static func fuelPriceRow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuelPriceRow", ru: "Цена топлива", en: "Fuel price")
    }
    static func addVehicleTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "addVehicleTitle", ru: "Добавить транспорт", en: "Add transport")
    }
    static func vehicleNameSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleNameSection", ru: "Название", en: "Name")
    }

    // MARK: - Паспорт машины: марка, модель, год (0.6.4)

    /// Заголовок секции. Не «характеристики»: тех. параметры мы сознательно не
    /// собираем — их нечем проверить, и это поле drive2, а не наше.
    static func vehicleWhatSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleWhatSection", ru: "Что за машина", en: "What it is")
    }
    static func vehicleMakeModel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleMakeModel", ru: "Марка и модель", en: "Make and model")
    }
    static func vehicleYear(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleYear", ru: "Год", en: "Year")
    }
    /// «Про неё» — одна строка владельца. Ровно одна: пять абзацев на пустом
    /// гараже это пять пустых абзацев, а весь смысл паспорта в том, что он
    /// заполняется сам.
    /// Подпись под нулевыми кругами. Не «нет данных»: биография не потеряна,
    /// её просто ещё не наездили — и появится она сама.
    static func vehicleBiographyEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleBiographyEmpty",
           ru: "Биография пока пустая. Привяжите поездки к этой машине — карта, регионы и рекорды появятся сами",
           en: "The biography is still empty. Assign trips to this vehicle and the map, regions and records will appear on their own")
    }
    /// Переключатель на экране записи, ДО старта. Отдельная строка от
    /// `tripTransferTitle` («Ехал пассажиром») именно из-за времени: то
    /// подпись к уже записанной поездке, а это заявление о будущей.
    static func passengerToggle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "passengerToggle", ru: "Я пассажир", en: "I'm a passenger")
    }

    /// Заголовок группы «магнитола + автозапись» на экране машины.
    static func vehicleRecordingSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleRecordingSection", ru: "Запись", en: "Recording")
    }

    static func vehicleStateSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleStateSection", ru: "Состояние", en: "Status")
    }
    static func vehicleSoldHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleSoldHint",
           ru: "Биография останется, но новые поездки на неё записываться перестанут. Если машина просто стоит — отмечать её проданной не нужно.",
           en: "The biography stays, but new trips stop being recorded onto it. If the vehicle is simply parked, there is no need to mark it sold.")
    }
    static func vehicleSoldHintOn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleSoldHintOn",
           ru: "Машина отмечена проданной. Верните её, если продажа не состоялась или вы выкупили её обратно.",
           en: "The vehicle is marked as sold. Undo it if the sale fell through or you bought it back.")
    }
    static func vehicleSellConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleSellConfirmTitle", ru: "Отметить проданной?", en: "Mark as sold?")
    }
    static func vehicleSellConfirmBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleSellConfirmBody",
           ru: "Все её поездки останутся на месте. Активной она быть перестанет — новые поездки поедут на другую машину. Отменить можно здесь же.",
           en: "All of its trips stay where they are. It stops being the active vehicle — new trips will go to another one. You can undo this in the same place.")
    }
    static func vehicleMarkSold(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleMarkSold", ru: "Отметить проданной", en: "Mark as sold")
    }
    /// Не «вернуть в гараж»: машина из гаража и не уходила. Отменяется именно
    /// ОТМЕТКА о продаже, и слово должно называть ровно это.
    static func vehicleUnsell(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleUnsell", ru: "Вернуть из проданных", en: "Undo «sold»")
    }
    /// Метка на карточке в гараже. Короткая: место в строке с именем.
    static func vehicleSoldBadge(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleSoldBadge", ru: "Продана", en: "Sold")
    }
    static func vehicleSoldState(_ lang: LanguageManager.Language, when: String) -> String {
        switch lang {
        case .ru:  return "Продана в \(when) · биография закрыта"
        case .en:  return "Sold in \(when) · biography closed"
        case .de:  return "Verkauft im \(when) · Biografie geschlossen"
        case .es:  return "Vendido en \(when) · biografía cerrada"
        case .fr:  return "Vendu en \(when) · biographie close"
        case .it:  return "Venduto in \(when) · biografia chiusa"
        case .pl:  return "Sprzedany w \(when) · biografia zamknięta"
        case .id:  return "Terjual pada \(when) · biografi ditutup"
        case .tr:  return "\(when) tarihinde satıldı · biyografi kapandı"
        case .fil: return "Naibenta noong \(when) · sarado ang biograpiya"
        case .uk:  return "Продана в \(when) · біографія закрита"
        case .kk:  return "\(when) сатылды · өмірбаяны жабық"
        case .pt:  return "Vendido em \(when) · biografia encerrada"
        }
    }
    static func vehiclePrivacyRowHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePrivacyRowHint",
           ru: "Машина, номер, карта и фотографии — четыре отдельных тумблера",
           en: "Vehicle, plate, map and photos — four separate switches")
    }
    static func vehicleWhoSees(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleWhoSees", ru: "Кого пускать", en: "Who gets in")
    }
    static func vehicleShowMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleShowMap", ru: "Показывать карту машины", en: "Show this vehicle's map")
    }
    static func vehicleShowMapHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleShowMapHint",
           ru: "Маршруты этой машины на её странице. Сама машина остаётся видна.",
           en: "This vehicle's routes on its page. The vehicle itself stays visible.")
    }
    static func vehicleShowPhotos(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleShowPhotos", ru: "Показывать фотографии другим", en: "Show photos to others")
    }
    static func vehicleShowPhotosHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleShowPhotosHint",
           ru: "Отдельно от самой машины: во дворе виден и номер, и дом.",
           en: "Separate from the vehicle itself: a photo in your yard shows both the plate and the building.")
    }
    /// Разовый вопрос в момент, когда у машины появляется ПЕРВЫЙ снимок.
    ///
    /// Ось «фотографии» выключена по умолчанию, и без этого вопроса человек
    /// узнавал бы о ней только случайно — то есть добавил бы снимки и не понял,
    /// почему их никто не видит. Спрашиваем ровно один раз на машину и ровно
    /// тогда, когда вопрос осмыслен: показывать пока нечего — нечего и решать.
    static func vehiclePhotoAskTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotoAskTitle",
           ru: "Показывать фотографии этой машины другим?",
           en: "Show this vehicle's photos to others?")
    }
    static func vehiclePhotoAskBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotoAskBody",
           ru: "Во дворе на снимке виден и номер, и дом. Решение меняется в любой момент — «Кого пускать» в редактировании машины.",
           en: "A photo in your yard shows both the plate and the building. You can change this at any time — «Who gets in» in the vehicle's settings.")
    }
    static func vehiclePhotoAskShow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotoAskShow", ru: "Показывать", en: "Show them")
    }
    static func vehiclePhotoAskKeep(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotoAskKeep", ru: "Оставить при себе", en: "Keep private")
    }
    static func vehiclePlateHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePlateHint",
           ru: "По номеру находят имя и адрес владельца — поэтому выключено по умолчанию.",
           en: "A plate is enough to look up the owner's name and address — off by default for that reason.")
    }
    static func vehiclePrivacyFooter(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePrivacyFooter",
           ru: "Выключенное исчезает у других целиком, без плашки «скрыто». Ваши поездки при этом публикуются как обычно — просто без упоминания, на чём они сделаны.",
           en: "What you switch off disappears for other people entirely, with no «hidden» placeholder. Your trips still publish as usual — just without saying what they were made in.")
    }
    /// Пустой гараж и полностью скрытый гараж говорят ОДНО И ТО ЖЕ. Разные
    /// формулировки выдали бы, что человек что-то прячет. Без местоимения
    /// (0.8.9): «он открыл» приписывало пол каждому владельцу профиля.
    static func publicGarageEntrySubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicGarageEntrySubtitle",
           ru: "Открытые машины и где они побывали",
           en: "The vehicles they opened up, and where those have been")
    }
    static func publicGarageEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicGarageEmpty",
           ru: "Здесь пока пусто. Поездки и карта — по-прежнему на месте.",
           en: "Nothing here yet. Their trips and map are where they were.")
    }
    static func publicVehicleUnavailable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicVehicleUnavailable",
           ru: "Эта машина недоступна.",
           en: "This vehicle isn't available.")
    }
    static func publicVehicleSold(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicVehicleSold", ru: "Продана · биография закрыта", en: "Sold · biography closed")
    }
    static func publicRecordsNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicRecordsNote",
           ru: "По публичным поездкам. Приватные в рекорды не попадают — иначе они выдали бы дату и место.",
           en: "From public trips only. Private ones stay out of the records — otherwise they would give away the date and the place.")
    }
    static func publicAboutBy(_ lang: LanguageManager.Language, name: String) -> String {
        switch lang {
        case .ru:  return "\(name) — о своей машине"
        case .uk:  return "\(name) — про свою машину"
        case .kk:  return "\(name) — өз көлігі туралы"
        case .de:  return "\(name) über sein Fahrzeug"
        case .es:  return "\(name) sobre su vehículo"
        case .fr:  return "\(name) à propos de son véhicule"
        case .it:  return "\(name) sul suo veicolo"
        case .pl:  return "\(name) o swoim pojeździe"
        case .tr:  return "\(name) aracı hakkında"
        case .id:  return "\(name) tentang kendaraannya"
        case .fil: return "\(name) tungkol sa sasakyan niya"
        case .pt:  return "\(name) sobre o seu veículo"
        case .en:  return "\(name) on their vehicle"
        }
    }
    static func garageLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageLoadFailed", ru: "Не удалось загрузить гараж", en: "Couldn't load the garage")
    }
    static func garageActive(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageActive", ru: "Активная", en: "Active")
    }
    static func garageActiveHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageActiveHint",
           ru: "Новые поездки записываются на неё.",
           en: "New trips are recorded onto this one.")
    }
    static func garageArchiveHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageArchiveHint",
           ru: "Активна одна машина. Переключить можно когда угодно: новые поездки поедут на выбранную, уже записанные останутся на своих.",
           en: "One vehicle is active at a time. You can switch whenever you like: new trips go to the one you pick, and the ones already recorded stay where they are.")
    }
    /// Заголовок раздела «на них тоже можно писать, просто сейчас активна не они».
    /// Раздел проданных. Отдельный, а не метка в общем списке: разница между
    /// «можно ездить» и «нельзя» не должна быть мелким текстом.
    static func garageSold(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageSold", ru: "Проданные", en: "Sold")
    }
    static func garageSoldHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageSoldHint",
           ru: "Новые поездки на них не пишутся — машина уехала к другому человеку. Всё, что уже записано, остаётся при ней; если продажа сорвалась, её можно снять.",
           en: "New trips are never recorded onto these — the car belongs to someone else now. Everything already recorded stays with it, and if the sale fell through you can undo it.")
    }
    static func garageOthers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageOthers", ru: "Остальные", en: "Others")
    }
    /// Когда активной машины нет вовсе. Прежняя подпись в этом состоянии
    /// утверждала «Активна одна машина» — то есть врала прямо под пустым
    /// местом, где эта машина должна была быть.
    static func garageNoActiveHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageNoActiveHint",
           ru: "Активной машины сейчас нет — новые поездки записываются без транспорта. Откройте машину и выберите «Сделать основной».",
           en: "No vehicle is active right now, so new trips are recorded with no vehicle. Open a vehicle and choose «Make main».")
    }
    static func vehicleAboutFooter(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleAboutFooter", ru: "Одна строка, не бортжурнал", en: "One line, not a logbook")
    }
    static func recordHighest(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordHighest", ru: "Выше всего", en: "Highest")
    }
    /// «6 из 10». Отдельной функцией, потому что «из» — предлог, и на
    /// тринадцати языках это не всегда «X of Y».
    static func outOf(l lang: LanguageManager.Language, have: Int, all: Int) -> String {
        switch lang {
        case .ru:  return "\(have) из \(all)"
        case .uk:  return "\(have) з \(all)"
        case .kk:  return "\(all) ішінен \(have)"
        case .de:  return "\(have) von \(all)"
        case .es:  return "\(have) de \(all)"
        case .fr:  return "\(have) sur \(all)"
        case .it:  return "\(have) su \(all)"
        case .pl:  return "\(have) z \(all)"
        case .tr:  return "\(all) taneden \(have)"
        case .id:  return "\(have) dari \(all)"
        case .fil: return "\(have) sa \(all)"
        case .pt:  return "\(have) de \(all)"
        case .en:  return "\(have) of \(all)"
        }
    }
    static func vehicleTripsShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTripsShort", ru: "Поездки", en: "Trips")
    }
    static func sortByDate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sortByDate", ru: "По дате", en: "By date")
    }
    static func sortByDistance(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sortByDistance", ru: "По длине", en: "By distance")
    }
    static func sortByElevation(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sortByElevation", ru: "По высоте", en: "By elevation")
    }
    /// Почему приватная поездка тут ЕСТЬ, а в чужом гараже её не будет.
    static func vehicleTripsPrivateNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTripsPrivateNote",
           ru: "Приватные поездки — с замком, и видны только вам. В чужом гараже этой машины их нет: ни строки, ни километров, ни высоты.",
           en: "Private trips carry a lock and are visible only to you. In someone else's garage this vehicle has none of them — no row, no kilometres, no elevation.")
    }
    static func vehiclePhotos(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotos", ru: "Фотографии", en: "Photos")
    }
    static func vehiclePhotoMain(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotoMain", ru: "ГЛАВНАЯ", en: "MAIN")
    }
    static func vehiclePhotoMakeMain(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotoMakeMain", ru: "Сделать главной", en: "Make it the main one")
    }
    static func vehiclePhotoActions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotoActions", ru: "Что сделать со снимком?", en: "What to do with this photo?")
    }
    static func vehiclePhotosHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotosHint",
           ru: "Тап открывает снимок — там же можно сделать его главным или удалить. Главный стоит на карточке машины.",
           en: "Tap to open a photo — from there you can make it the main one or delete it. The main photo is the car's face.")
    }
    static func vehiclePhotosEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePhotosEmpty",
           ru: "Пока ни одной фотографии. Первая станет главной — её увидят на карточке машины.",
           en: "No photos yet. The first one becomes the main photo — the face of the car.")
    }
    static func vehicleWhereWas(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleWhereWas", ru: "Где была", en: "Where it has been")
    }
    static func vehicleStickers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleStickers", ru: "Стикеры", en: "Stickers")
    }
    static func vehicleTripsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTripsTitle", ru: "Поездки этой машины", en: "This vehicle's trips")
    }
    static func vehicleAbout(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleAbout", ru: "Про неё", en: "About it")
    }
    static func vehicleAboutPlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleAboutPlaceholder",
           ru: "Одна строка: почему именно она",
           en: "One line: why this one")
    }
    /// Значение пустой строки паспорта. Именно «не указано», а не прочерк:
    /// прочерк читается как «нет и не будет».
    static func vehicleNotSet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleNotSet", ru: "Не указано", en: "Not set")
    }
    static func catalogSearchPlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "catalogSearchPlaceholder", ru: "Марка или модель", en: "Make or model")
    }
    /// Каталог заведомо неполон — 97 марок и 521 модель не покроют всё, что
    /// ездит. Пустой результат не тупик: строку всегда можно вписать руками.
    static func catalogNothingFound(_ lang: LanguageManager.Language) -> String {
        tr(lang, "catalogNothingFound",
           ru: "Ничего не нашлось — впишите своими словами",
           en: "Nothing found — type it in yourself")
    }
    static func catalogOtherModels(_ lang: LanguageManager.Language) -> String {
        tr(lang, "catalogOtherModels", ru: "Другие модели — без характеристик", en: "Other models — without specs")
    }

    static func catalogGeneration(_ lang: LanguageManager.Language) -> String {
        tr(lang, "catalogGeneration", ru: "Поколение", en: "Generation")
    }

    static func catalogVariant(_ lang: LanguageManager.Language) -> String {
        tr(lang, "catalogVariant", ru: "Двигатель и коробка", en: "Engine and gearbox")
    }

    static func catalogUnknownEngine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "catalogUnknownEngine", ru: "Не знаю двигатель", en: "I don’t know the engine")
    }

    static func catalogHasYear(_ lang: LanguageManager.Language, year: Int) -> String {
        tr(lang, "catalogHasYear", ru: "есть {year}", en: "{year} available")
            .replacingOccurrences(of: "{year}", with: String(year))
    }

    static func catalogUseTyped(_ lang: LanguageManager.Language) -> String {
        tr(lang, "catalogUseTyped", ru: "Оставить как есть", en: "Use what I typed")
    }
    static func vehicleNamePlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleNamePlaceholder", ru: "Например, Honda Civic", en: "e.g. Honda Civic")
    }
    static func avatarSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avatarSection", ru: "Аватар", en: "Avatar")
    }

    /// Which silhouette — the shape of the thing, not its paint. Sits above the
    /// colour row in the vehicle form, and is hidden entirely while only one
    /// silhouette exists, so a single tile never poses as a choice.
    static func avatarStyleSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avatarStyleSection", ru: "Тип", en: "Type")
    }

    /// Which paint. Separate from the silhouette so that adding a colour never
    /// costs a drawing and adding a drawing never costs the colours.
    static func avatarColorSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avatarColorSection", ru: "Цвет", en: "Color")
    }

    /// Names for the silhouettes. Nothing draws these as visible text — the
    /// tiles are pictures — but VoiceOver has no picture to read, so without
    /// them the whole row announces as seven identical buttons.
    /// Название цвета — для VoiceOver.
    ///
    /// Восемь кружков в ряд отличаются ТОЛЬКО цветом, а трое из них —
    /// соседние оттенки серого. Незрячему человеку это восемь одинаковых
    /// кнопок без имени, то есть выбрать цвет машины он не может вовсе.
    static func avatarColorName(_ lang: LanguageManager.Language, color: String) -> String {
        switch color {
        case "white":  return tr(lang, "avatarColor_white", ru: "Белый", en: "White")
        case "black":  return tr(lang, "avatarColor_black", ru: "Чёрный", en: "Black")
        case "silver": return tr(lang, "avatarColor_silver", ru: "Серебристый", en: "Silver")
        case "gray":   return tr(lang, "avatarColor_gray", ru: "Серый", en: "Gray")
        case "red":    return tr(lang, "avatarColor_red", ru: "Красный", en: "Red")
        case "blue":   return tr(lang, "avatarColor_blue", ru: "Синий", en: "Blue")
        case "orange": return tr(lang, "avatarColor_orange", ru: "Оранжевый", en: "Orange")
        case "green":  return tr(lang, "avatarColor_green", ru: "Зелёный", en: "Green")
        default:       return color
        }
    }

    static func avatarStyleName(_ lang: LanguageManager.Language, style: String) -> String {
        switch style {
        case "car":         return tr(lang, "avatarStyle_car", ru: "Седан", en: "Sedan")
        case "hatchback":         return tr(lang, "avatarStyle_hatchback", ru: "Хэтчбек", en: "Hatchback")
        case "crossover":         return tr(lang, "avatarStyle_crossover", ru: "Кроссовер", en: "Crossover")
        case "pickup":         return tr(lang, "avatarStyle_pickup", ru: "Пикап", en: "Pickup")
        case "van":         return tr(lang, "avatarStyle_van", ru: "Фургон", en: "Van")
        case "convertible":         return tr(lang, "avatarStyle_convertible", ru: "Кабриолет", en: "Convertible")
        case "sports":         return tr(lang, "avatarStyle_sports", ru: "Спорткар", en: "Sports car")
        case "motorcycle":     return tr(lang, "avatarStyle_motorcycle", ru: "Мотоцикл", en: "Motorcycle")
        case "scooter":        return tr(lang, "avatarStyle_scooter", ru: "Скутер", en: "Scooter")
        case "bicycle":        return tr(lang, "avatarStyle_bicycle", ru: "Велосипед", en: "Bicycle")
        // Не «Седан». Раньше сюда падали мотоциклы, скутеры и велосипеды —
        // три силуэта из десяти, а с приходом справочника это 122 модели из
        // 521, и все они подписывались бы седанами на всех тринадцати языках.
        //
        // Сырой ключ вместо перевода выбран нарочно: он ЗАМЕТНО неправильный
        // (латиница посреди русского интерфейса), тогда как «Седан» был тихо
        // неправильным и прожил так до аудита. Пустую строку не отдаём —
        // отсюда берётся и метка VoiceOver, а немая метка хуже странной.
        // `VehicleAvatarNamingTests` держит инвариант: у каждого силуэта из
        // `VehicleAvatar.styles` есть свой case, и сюда никто не попадает.
        default:               return style
        }
    }
    static func fuelCity(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuelCity", ru: "Город", en: "City")
    }
    static func fuelHighway(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuelHighway", ru: "Трасса", en: "Highway")
    }
    static func mileageSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mileageSection", ru: "Пробег", en: "Mileage")
    }
    static func mileageAutoHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "mileageAutoHint",
           ru: "Начисляется автоматически по поездкам",
           en: "Accrues automatically from your trips")
    }
    static func stereoSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stereoSection", ru: "Магнитола", en: "Stereo")
    }
    static func btOffTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "btOffTitle", ru: "Bluetooth выключен", en: "Bluetooth is off")
    }
    static func btOffChipBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "btOffChipBody",
           ru: "Включите Bluetooth, чтобы запись стартовала по магнитоле.",
           en: "Turn on Bluetooth so recording can start from your stereo.")
    }
    static func btOffSheetBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "btOffSheetBody",
           ru: "Включите Bluetooth в Настройках, чтобы найти магнитолу и привязать её к этому авто.",
           en: "Turn on Bluetooth in Settings to find your stereo and link it to this car.")
    }
    static func settingsButton(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsButton", ru: "Настройки", en: "Settings")
    }
    static func maxVehiclesHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "maxVehiclesHint", ru: "Максимум 5 единиц транспорта", en: "Maximum 5 vehicles")
    }
    /// Trailing action of the «Гараж» section on the Я tab. NOT a count («3
    /// машины»): the house word for the category is «транспорт», which has no
    /// plural form to agree with a number, and «машины» would be wrong for a
    /// moped — the same reason the cap hint says «единиц транспорта».
    static func garageAllVehicles(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageAllVehicles", ru: "Весь транспорт", en: "All vehicles")
    }
    static func unnamedVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "unnamedVehicle", ru: "Без имени", en: "Unnamed")
    }
    /// «В гараже с марта 2024» — стаж МАШИНЫ, отдельно от стажа человека.
    ///
    /// Собирается ЦЕЛИКОМ на каждом языке, а не склейкой «предлог + дата»:
    /// в турецком и казахском предлога нет вовсе, там послелог идёт ПОСЛЕ
    /// даты. Тот же случай уже решён поштучно в `sinceYear` ниже — здесь
    /// повторено сознательно, потому что склейка выглядит работающей ровно до
    /// первого турецкого телефона.
    ///
    /// `when` приходит уже отформатированным (`StatsPeriodFormat.monthYearInline`),
    /// который для русского даёт родительный падеж — «марта», а не «март».
    static func inGarageSince(_ lang: LanguageManager.Language, when: String) -> String {
        switch lang {
        case .ru:  return "В гараже с \(when)"
        case .en:  return "In the garage since \(when)"
        case .de:  return "In der Garage seit \(when)"
        case .es:  return "En el garaje desde \(when)"
        case .fr:  return "Au garage depuis \(when)"
        case .it:  return "In garage da \(when)"
        case .pl:  return "W garażu od \(when)"
        case .id:  return "Di garasi sejak \(when)"
        case .tr:  return "\(when) tarihinden beri garajda"
        case .fil: return "Nasa garahe mula \(when)"
        case .uk:  return "У гаражі з \(when)"
        case .kk:  return "\(when) бастап гаражда"
        case .pt:  return "Na garagem desde \(when)"
        }
    }

    static func sinceYear(_ lang: LanguageManager.Language, year: Int) -> String {
        switch lang {
        case .ru: return "с \(year)"
        case .en: return "since \(year)"
        case .de: return "seit \(year)"
        case .es: return "desde \(year)"
        case .fr: return "depuis \(year)"
        case .it: return "dal \(year)"
        case .pl: return "od \(year)"
        case .id: return "sejak \(year)"
        case .tr: return "\(year) yılından beri"
        case .fil: return "mula \(year)"
        case .uk: return "з \(year)"
        case .kk: return "\(year) жылдан бері"
        case .pt: return "desde \(year)"
        }
    }

    // MARK: - Garage: transport, plates, levels

    static func vehicleTypeSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTypeSection", ru: "Тип транспорта", en: "Transport type")
    }
    static func plateSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plateSection", ru: "Госномер · необязательно", en: "Plate · optional")
    }
    static func platePlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "platePlaceholder", ru: "Например, А 123 ВС 777", en: "e.g. AB 12 CDE")
    }
    static func plateShowToOthers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plateShowToOthers", ru: "Показывать другим", en: "Show to others")
    }
    /// Says who can see it today, not what the toggle does — the toggle's own
    /// label already does that.
    static func plateVisibilityHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plateVisibilityHint",
           ru: "По умолчанию номер видите только вы",
           en: "By default only you can see the plate")
    }
    static func privacySection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacySection", ru: "Приватность", en: "Privacy")
    }
    /// Read out for the lock glyph on a garage card. A state, not a section
    /// heading — VoiceOver announces this in place of the icon.
    static func vehicleHiddenFromOthers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleHiddenFromOthers", ru: "Скрыт от других", en: "Hidden from others")
    }
    static func editVehicleTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "editVehicleTitle", ru: "Редактировать транспорт", en: "Edit transport")
    }
    /// The other half of `plateVisibilityHint`. Leaving the "only you can see
    /// it" line up after the toggle is switched ON reads as reassurance for a
    /// state that no longer holds.
    static func plateVisibilityHintOn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plateVisibilityHintOn",
           ru: "Номер увидят все, кто открывает ваш профиль",
           en: "Anyone who opens your profile will see the plate")
    }
    /// One line, for the empty garage seen from inside the trip picker — the
    /// full-screen empty state's two sentences run long in a sheet.
    static func garageEmptyPickerHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageEmptyPickerHint",
           ru: "Поездка запишется и без транспорта",
           en: "The trip records fine without transport")
    }
    /// Row label for the auto-stop stepper. Distinct from `autoStopTimeout`,
    /// which is the section header directly above it.
    static func autoStopRowLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "autoStopRowLabel", ru: "Завершить через", en: "Stop after")
    }

    // MARK: - Stereo status (vehicle card)

    /// The stereo is linked AND the phone is playing through it right now.
    static func stereoConnectedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stereoConnectedTitle", ru: "Магнитола подключена", en: "Stereo connected")
    }
    static func stereoStartsItself(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stereoStartsItself", ru: "запись стартует сама", en: "recording starts by itself")
    }
    /// Linked, but not connected at this moment — the promise is conditional,
    /// and saying «подключена» when it is not would be a lie the card tells
    /// every time the car is parked.
    static func stereoLinkedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stereoLinkedTitle", ru: "Магнитола привязана", en: "Stereo linked")
    }
    static func stereoStartsOnConnect(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stereoStartsOnConnect",
           ru: "запись стартует при подключении",
           en: "recording starts when it connects")
    }
    static func stereoNotLinkedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stereoNotLinkedTitle", ru: "Магнитола не привязана", en: "No stereo linked")
    }
    static func stereoNotLinkedBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "stereoNotLinkedBody",
           ru: "Привяжите её, чтобы запись стартовала сама.",
           en: "Link one so recording can start by itself.")
    }
    static func showVehicleToggle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showVehicleToggle", ru: "Показывать транспорт", en: "Show transport")
    }
    static func showVehicleHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showVehicleHint",
           ru: "Скрытый транспорт не виден в профиле — его нельзя указать в попутчиках. В публичных поездках транспорт скрыт.",
           en: "Hidden transport does not appear in your profile and cannot be named in companions. It stays hidden on public trips.")
    }
    static func fuelPriceSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fuelPriceSection", ru: "Цена топлива", en: "Fuel price")
    }
    static func fuelPricePerUnit(_ lang: LanguageManager.Language, unit: String) -> String {
        switch lang {
        case .ru: return "Цена за \(unit)"
        case .en: return "Price per \(unit)"
        case .de: return "Preis pro \(unit)"
        case .es: return "Precio por \(unit)"
        case .fr: return "Prix par \(unit)"
        case .it: return "Prezzo al \(unit)"
        case .pl: return "Cena za \(unit)"
        case .id: return "Harga per \(unit)"
        case .tr: return "\(unit) başına fiyat"
        case .fil: return "Presyo bawat \(unit)"
        case .uk: return "Ціна за \(unit)"
        case .kk: return "\(unit) бағасы"
        case .pt: return "Preço por \(unit)"
        }
    }
    static func currencyPickerTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "currencyPickerTitle", ru: "Валюта цены", en: "Price currency")
    }
    static func currencyPickerHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "currencyPickerHint",
           ru: "Валюта цены топлива в этой машине — по умолчанию для все поездок. Другую можно выбрать на экране поездки.",
           en: "The fuel price currency for this vehicle, used by default for its trips. A trip can override it.")
    }

    // Empty garage

    static func garageEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageEmptyTitle", ru: "В Гараже пусто", en: "Your Garage is empty")
    }
    static func garageEmptyBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "garageEmptyBody",
           ru: "Добавьте транспорт — он будет копить уровень с каждой поездкой",
           en: "Add transport — it gains a level with every trip")
    }

    // Delete confirmation

    static func deleteVehicleBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteVehicleBody",
           ru: "Поездки и статистика сохранятся.",
           en: "Trips and statistics are kept.")
    }
    static func vehicleDeletedNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleDeletedNote", ru: "Транспорт удалён", en: "Transport deleted")
    }

    // No-vehicle trips

    static func noVehicleOption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noVehicleOption", ru: "Без транспорта", en: "No transport")
    }

    // Vehicle level info

    static func vehicleLevelTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleLevelTitle", ru: "Уровень машины", en: "Vehicle level")
    }
    /// - Parameter distance: расстояние вместе с подписью, из `Measure`.
    static func vehicleLevelToNext(
        _ lang: LanguageManager.Language, distance: String, level: Int
    ) -> String {
        let d = distance
        switch lang {
        case .ru: return "\(d) до уровня \(level)"
        case .en: return "\(d) to level \(level)"
        case .de: return "\(d) bis Level \(level)"
        case .es: return "\(d) hasta el nivel \(level)"
        case .fr: return "\(d) avant le niveau \(level)"
        case .it: return "\(d) al livello \(level)"
        case .pl: return "\(d) do poziomu \(level)"
        case .id: return "\(d) menuju level \(level)"
        case .tr: return "\(level). seviyeye \(d)"
        case .fil: return "\(d) papuntang level \(level)"
        case .uk: return "\(d) до рівня \(level)"
        case .kk: return "\(level)-деңгейге \(d)"
        case .pt: return "\(d) até o nível \(level)"
        }
    }
    static func vehicleLevelHowGrows(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleLevelHowGrows", ru: "Как растёт", en: "How it grows")
    }
    static func vehicleLevelHowGrowsBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleLevelHowGrowsBody",
           ru: "Единственный источник — километры в записанных поездках на этой машине. Каждый следующий уровень требует больше км, чем предыдущий: первые — за сотни, дальше — за тысячи. Потолка нет.",
           en: "The only source is kilometres from recorded trips on this vehicle. Each level costs more than the last: the first ones take hundreds, later ones thousands. There is no ceiling.")
    }
    static func vehicleLevelAffects(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleLevelAffects", ru: "На что влияет", en: "What it affects")
    }
    static func vehicleLevelAffectsBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleLevelAffectsBody",
           ru: "Ни на что не влияет и ничего не открывает — это стаж машины, её летопись. Виден вам в Гараже; у публичного транспорта его видят другие. Каждые 10 уровней цифра меняет цвет.",
           en: "It affects nothing and unlocks nothing — it is the vehicle's record of service. You see it in the Garage; on public transport others see it too. The number changes colour every 10 levels.")
    }
    static func vehicleLevelColors(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleLevelColors", ru: "Цвета уровней", en: "Level colours")
    }
    static func vehicleLevelAndAbove(_ lang: LanguageManager.Language, level: Int) -> String {
        switch lang {
        case .ru: return "\(level) и выше"
        case .en: return "\(level) and above"
        case .de: return "\(level) und höher"
        case .es: return "\(level) y superiores"
        case .fr: return "\(level) et plus"
        case .it: return "\(level) e oltre"
        case .pl: return "\(level) i wyżej"
        case .id: return "\(level) ke atas"
        case .tr: return "\(level) ve üzeri"
        case .fil: return "\(level) pataas"
        case .uk: return "\(level) і вище"
        case .kk: return "\(level) және жоғары"
        case .pt: return "\(level) e acima"
        }
    }

    // MARK: - Home feed (0.6.0)
    static func feedSegmentFollowing(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedSegmentFollowing", ru: "Подписки", en: "Following")
    }
    static func followingEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followingEmptyTitle", ru: "Пока тихо", en: "Quiet for now")
    }
    static func followingEmptyBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followingEmptyBody",
           ru: "Подпишитесь на людей, и их поездки появятся здесь.",
           en: "Follow people and their trips will show up here.")
    }
    static func followingGuestTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followingGuestTitle", ru: "Лента подписок", en: "Your following feed")
    }
    static func followingGuestBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followingGuestBody",
           ru: "Войдите, чтобы подписываться на людей и видеть их поездки здесь.",
           en: "Sign in to follow people and see their trips here.")
    }
    static func feedEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedEmptyTitle", ru: "Здесь появятся маршруты", en: "Routes will show up here")
    }
    static func feedEmptyBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedEmptyBody",
           ru: "Опубликуйте первую поездку или найдите тех, за кем интересно следить.",
           en: "Publish your first trip or find people worth following.")
    }
    static func findPeople(_ lang: LanguageManager.Language) -> String {
        tr(lang, "findPeople", ru: "Найти людей", en: "Find people")
    }
    /// Short time units for the feed-card metric runs («4 ч 58 мин»).
    static func hoursUnitShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "hoursUnitShort", ru: "ч", en: "h")
    }
    static func minutesUnitShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "minutesUnitShort", ru: "мин", en: "min")
    }
    /// Section title and accessibility label for the discussion.
    static func comments(_ lang: LanguageManager.Language) -> String {
        tr(lang, "comments", ru: "Обсуждение", en: "Discussion")
    }

    // MARK: - Activity inbox (0.6.0)
    static func activityTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "activityTitle", ru: "Активность", en: "Activity")
    }
    static func chipReactions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "chipReactions", ru: "Реакции", en: "Reactions")
    }
    static func chipFollows(_ lang: LanguageManager.Language) -> String {
        tr(lang, "chipFollows", ru: "Подписки", en: "Follows")
    }
    static func chipComments(_ lang: LanguageManager.Language) -> String {
        tr(lang, "chipComments", ru: "Комменты", en: "Comments")
    }
    /// Chip filter label for `achievement` rows.
    static func chipAchievements(_ lang: LanguageManager.Language) -> String {
        tr(lang, "chipAchievements", ru: "Достижения", en: "Achievements")
    }
    static func today(_ lang: LanguageManager.Language) -> String {
        tr(lang, "today", ru: "Сегодня", en: "Today")
    }
    static func yesterday(_ lang: LanguageManager.Language) -> String {
        tr(lang, "yesterday", ru: "Вчера", en: "Yesterday")
    }
    static func earlier(_ lang: LanguageManager.Language) -> String {
        tr(lang, "earlier", ru: "Ранее", en: "Earlier")
    }
    static func noFilteredNotifications(_ lang: LanguageManager.Language) -> String {
        tr(lang, "noFilteredNotifications",
           ru: "Таких уведомлений пока нет",
           en: "No such notifications yet")
    }
    // MARK: - Activity rows (0.6.0)

    /// Second line of a reaction row: what happened, to what. The reaction
    /// itself is drawn as a badge on the avatar, so it is not repeated here.
    static func activityReactedTo(_ lang: LanguageManager.Language, _ trip: String) -> String {
        switch lang {
        case .ru: return "отреагировал на «\(trip)»"
        case .en: return "reacted to “\(trip)”"
        case .de: return "hat auf „\(trip)“ reagiert"
        case .es: return "reaccionó a «\(trip)»"
        case .fr: return "a réagi à « \(trip) »"
        case .it: return "ha reagito a «\(trip)»"
        case .pl: return "zareagował na «\(trip)»"
        case .id: return "bereaksi ke «\(trip)»"
        case .tr: return "«\(trip)» gezisine tepki verdi"
        case .fil: return "nag-react sa «\(trip)»"
        case .uk: return "відреагував на «\(trip)»"
        case .kk: return "«\(trip)» сапарына реакция білдірді"
        case .pt: return "reagiu a «\(trip)»"
        }
    }
    static func activityFollowedYou(_ lang: LanguageManager.Language) -> String {
        tr(lang, "activityFollowedYou", ru: "подписался на вас", en: "started following you")
    }
    /// With the comment text when the server sent it, otherwise the trip.
    static func activityCommented(_ lang: LanguageManager.Language, text: String?, trip: String) -> String {
        if let text, !text.isEmpty {
            switch lang {
            case .ru: return "прокомментировал: «\(text)»"
            case .en: return "commented: “\(text)”"
            case .de: return "hat kommentiert: „\(text)“"
            case .es: return "comentó: «\(text)»"
            case .fr: return "a commenté : « \(text) »"
            case .it: return "ha commentato: «\(text)»"
            case .pl: return "skomentował: «\(text)»"
            case .id: return "berkomentar: «\(text)»"
            case .tr: return "yorum yaptı: «\(text)»"
            case .fil: return "nag-comment: «\(text)»"
            case .uk: return "прокоментував: «\(text)»"
            case .kk: return "пікір қалдырды: «\(text)»"
            case .pt: return "comentou: «\(text)»"
            }
        }
        switch lang {
        case .ru: return "прокомментировал «\(trip)»"
        case .en: return "commented on “\(trip)”"
        case .de: return "hat „\(trip)“ kommentiert"
        case .es: return "comentó «\(trip)»"
        case .fr: return "a commenté « \(trip) »"
        case .it: return "ha commentato «\(trip)»"
        case .pl: return "skomentował «\(trip)»"
        case .id: return "berkomentar di «\(trip)»"
        case .tr: return "«\(trip)» gezisine yorum yaptı"
        case .fil: return "nag-comment sa «\(trip)»"
        case .uk: return "прокоментував «\(trip)»"
        case .kk: return "«\(trip)» сапарына пікір қалдырды"
        case .pt: return "comentou em «\(trip)»"
        }
    }
    /// Fallback object when a trip has no title of its own.
    static func activityYourTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "activityYourTrip", ru: "Вашу поездку", en: "your trip")
    }

    // MARK: - Achievement rows (0.6.0)

    /// Line one of a system-authored `achievement` row. Nobody did this TO
    /// the user, so the name slot is signed by the app rather than falling
    /// back to «Кто-то» the way an actor-less row otherwise would. A brand
    /// name, hence untranslated and language-free — it lives here anyway so
    /// the row keeps every string it draws in one place.
    static let activityAchievementActor = "TripTrack"
    /// Line two when the badge resolved to a known `Badge.all` entry.
    static func activityAchievementUnlocked(
        _ lang: LanguageManager.Language, badge: String
    ) -> String {
        switch lang {
        case .ru: return "Открыто достижение «\(badge)»"
        case .en: return "Achievement unlocked: “\(badge)”"
        case .de: return "Erfolg freigeschaltet: „\(badge)“"
        case .es: return "Logro desbloqueado: «\(badge)»"
        case .fr: return "Succès débloqué : « \(badge) »"
        case .it: return "Traguardo sbloccato: «\(badge)»"
        case .pl: return "Odblokowano osiągnięcie «\(badge)»"
        case .id: return "Pencapaian terbuka: «\(badge)»"
        case .tr: return "Başarım açıldı: «\(badge)»"
        case .fil: return "Na-unlock ang tagumpay: «\(badge)»"
        case .uk: return "Відкрито досягнення «\(badge)»"
        case .kk: return "«\(badge)» жетістігі ашылды"
        case .pt: return "Conquista desbloqueada: «\(badge)»"
        }
    }
    /// Line two when the badge didn't resolve — an id this build doesn't
    /// know yet, or a server that names the badge some other way. Still a
    /// true, readable sentence instead of an empty row.
    static func activityAchievementUnlockedGeneric(_ lang: LanguageManager.Language) -> String {
        tr(lang, "activityAchievementUnlockedGeneric",
           ru: "Открыто новое достижение",
           en: "New achievement unlocked")
    }

    static func followBack(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followBack", ru: "В ответ", en: "Follow back")
    }

    // MARK: - Notification preferences — companions toggle (Fix 6)

    /// `NotificationPreferencesView`'s companions row — title/subtitle,
    /// same shape as its reactions/follows/comments/weekly-recap siblings.
    static func notifyCompanionsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifyCompanionsTitle", ru: "Попутчики", en: "Companions")
    }
    static func notifyCompanionsSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notifyCompanionsSubtitle",
           ru: "Когда вас позовут в поездку или кто-то присоединится к вашей",
           en: "When you're invited on a trip or someone joins yours")
    }

    // MARK: - Companion invite rows (0.6.0)

    /// Chip filter label for `companion_invite` / `companion_accepted` rows.
    static func chipCompanions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "chipCompanions", ru: "Попутчики", en: "Companions")
    }
    /// Decision-row header line — the invite verb, no trip specifics (those
    /// live in the trip-shape line below it, once the preview loads).
    static func companionInviteAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionInviteAction",
           ru: "пригласил вас в поездку",
           en: "invited you on a trip")
    }
    /// `companion_accepted` action line — the OWNER's row: someone joined.
    static func companionAcceptedAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionAcceptedAction",
           ru: "присоединился к вашей поездке",
           en: "joined your trip")
    }
    /// Post-response note replacing the decision controls once the
    /// invitee has accepted this session (or the server already has it
    /// on record).
    static func companionInviteAcceptedNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionInviteAcceptedNote",
           ru: "Вы приняли приглашение",
           en: "You accepted the invite")
    }
    static func companionInviteDeclinedNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionInviteDeclinedNote",
           ru: "Вы отклонили приглашение",
           en: "You declined the invite")
    }
    static func companionAccept(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionAccept", ru: "Принять", en: "Accept")
    }
    static func companionDecline(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionDecline", ru: "Отклонить", en: "Decline")
    }
    static func companionRespondFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionRespondFailed",
           ru: "Не удалось ответить на приглашение",
           en: "Couldn't respond to the invite")
    }
    static func companionInvitePreviewFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionInvitePreviewFailed",
           ru: "Не удалось загрузить приглашение",
           en: "Couldn't load the invite")
    }
    /// Shown when an accepted invite's trip can't be resolved yet from the
    /// companion trips cache (see `NotificationsInboxView.openAcceptedInviteTrip`).
    static func companionTripUnavailable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionTripUnavailable",
           ru: "Поездка пока недоступна",
           en: "Trip isn't available yet")
    }
    /// Fix 2: an invite whose `/companions/invite-preview` fetch confirms
    /// there is no longer a live PENDING row to answer — most commonly
    /// because it was already accepted or declined on ANOTHER device.
    /// Deliberately neutral about which way it went (the client has no
    /// local record of the actual outcome in this case), unlike
    /// `companionInviteAcceptedNote`/`companionInviteDeclinedNote` above.
    static func companionInviteUnavailableNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionInviteUnavailableNote",
           ru: "Приглашение больше не активно",
           en: "This invite is no longer active")
    }

    // MARK: - Discover (0.6.0)
    /// Не «по вашим регионам»: в той же секции бывают «рядом» и «популярные»
    /// (`SuggestionReason`), и у каждой строки своя подпись причины.
    static func suggestedByRegions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "suggestedByRegions",
           ru: "Рекомендуем",
           en: "Suggested")
    }

    /// Rationale line of a suggested-person row (Figma 117:291). The server
    /// sends a machine key, these are its only renderings — an unknown key
    /// draws no line at all (see `SuggestionMatchReason`).
    static func suggestReasonSharedRegion(_ lang: LanguageManager.Language) -> String {
        tr(lang, "suggestReasonSharedRegion",
           ru: "Ездит в ваших краях",
           en: "Drives in your regions")
    }
    static func suggestReasonNearby(_ lang: LanguageManager.Language) -> String {
        tr(lang, "suggestReasonNearby", ru: "Рядом с вами", en: "Near you")
    }
    static func suggestReasonPopular(_ lang: LanguageManager.Language) -> String {
        tr(lang, "suggestReasonPopular", ru: "Популярный водитель", en: "Popular driver")
    }

    // MARK: - Share sheet / report (0.6.0)
    static func copyAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "copyAction", ru: "Копировать", en: "Copy")
    }
    static func reportAnonymousNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportAnonymousNote",
           ru: "Жалобы анонимны — автор не узнает, кто их отправил.",
           en: "Reports are anonymous — the author won't know who sent them.")
    }

    // MARK: - Account & Sync page (0.6.0 Figma frames 1–3)
    // Category rows of the sync sheet reuse existing keys:
    // tripsTab («Поездки»), photos («Фото»), profile («Профиль»), garage («Гараж»).

    static func accountSyncTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "accountSyncTitle", ru: "Аккаунт и синхронизация", en: "Account & Sync")
    }
    static func accountAppleIdLine(_ lang: LanguageManager.Language, email: String) -> String {
        "Apple ID · \(email)"
    }
    static func accountAppleIdOnly(_ lang: LanguageManager.Language) -> String {
        "Apple ID"
    }
    static func sectionSyncLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sectionSyncLabel", ru: "Синхронизация", en: "Sync")
    }
    /// F6: deliberately NOT «iCloud-синхронизация» — sync is the TripTrack EU
    /// server + R2 (per the shipped GDPR consent copy), "iCloud" would be
    /// legally misleading.
    static func cloudSyncTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cloudSyncTitle", ru: "Облачная синхронизация", en: "Cloud sync")
    }
    static func syncUpdatedAgo(_ lang: LanguageManager.Language, _ relative: String) -> String {
        switch lang {
        case .ru: return "Обновлено \(relative)"
        case .en: return "Updated \(relative)"
        case .de: return "Aktualisiert \(relative)"
        case .es: return "Actualizado \(relative)"
        case .fr: return "Mis à jour \(relative)"
        case .it: return "Aggiornato \(relative)"
        case .pl: return "Zaktualizowano \(relative)"
        case .id: return "Diperbarui \(relative)"
        case .tr: return "\(relative) güncellendi"
        case .fil: return "Na-update \(relative)"
        case .uk: return "Оновлено \(relative)"
        case .kk: return "\(relative) жаңартылды"
        case .pt: return "Atualizado \(relative)"
        }
    }
    /// F13 fallback subtitle when there is no lastSyncedAt for the account.
    static func syncStateOn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStateOn", ru: "Включена", en: "On")
    }
    static func syncStateOff(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStateOff", ru: "Выключена", en: "Off")
    }
    static func syncPerItemStatus(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncPerItemStatus", ru: "Статус по объектам", en: "Per-item status")
    }
    static func syncAllDone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncAllDone", ru: "Всё синхронизировано", en: "All synced")
    }
    /// Status-row value: sync globally OFF but the queue still holds ops for
    /// explicitly-public trips — this state must remain reachable (edge #3).
    static func syncOffPublishing(_ lang: LanguageManager.Language, count: Int) -> String {
        let off = syncStateOff(lang)
        let word = tr(lang, "syncPublishingWord", ru: "публикация", en: "publishing")
        return "\(off) · \(word): \(count)"
    }
    static func syncOffState(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncOffState", ru: "Выключено", en: "Disabled")
    }
    static func syncingProgress(_ lang: LanguageManager.Language, done: Int, total: Int) -> String {
        "\(syncingNow(lang)) \(done)/\(total)"
    }
    static func syncingNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncingNow", ru: "Синхронизация…", en: "Syncing…")
    }
    static func syncQueuedCount(_ lang: LanguageManager.Language, count: Int) -> String {
        "\(syncStatusPendingHeader(lang)): \(count)"
    }
    static func sectionPrivacyLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sectionPrivacyLabel", ru: "Приватность", en: "Privacy")
    }
    static func publicProfileTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicProfileTitle", ru: "Публичный профиль", en: "Public profile")
    }
    static func publicProfileSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicProfileSubtitle",
           ru: "Новые поездки приватны по умолчанию",
           en: "New trips are private by default")
    }
    static func blockedUsersShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "blockedUsersShort", ru: "Заблокированные", en: "Blocked")
    }
    static func sectionAccountLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sectionAccountLabel", ru: "Аккаунт", en: "Account")
    }
    static func signOutSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signOutSubtitle",
           ru: "Поездки останутся на устройстве",
           en: "Trips stay on this device")
    }
    static func clearServerTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clearServerTitle", ru: "Очистить данные на сервере", en: "Clear server data")
    }
    static func clearServerSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clearServerSubtitle",
           ru: "Удалить поездки с сервера, оставить на устройстве",
           en: "Remove trips from the server, keep them on device")
    }
    static func clearServerInProgress(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clearServerInProgress", ru: "Очищаем…", en: "Clearing…")
    }
    // Migrated verbatim from the pre-0.6.0 CloudSyncView inline strings —
    // the GDPR just-in-time consent alert (F12: confirmation flows survive).
    static func syncEnableConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncEnableConfirmTitle", ru: "Включить синхронизацию?", en: "Turn on cloud sync?")
    }
    /// GDPR-согласие: «фото с удалёнными метаданными» было неполно — из файла
    /// EXIF вырезается (`R2PhotoStorage`), но `capturedAt`/`exifLatitude`/
    /// `exifLongitude` уходят полями пейлоада (кроме зоны дома).
    static func syncEnableConfirmBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncEnableConfirmBody",
           ru: "Ваши поездки, фото, автомобили и настройки будут загружены на наш сервер в ЕС и доступны на других ваших устройствах. Из файлов фото метаданные удаляются, но время и место съёмки сохраняются отдельно, чтобы ставить снимки на карту. Вы можете отключить в любой момент. Подробнее — в Политике конфиденциальности.",
           en: "Your trips, photos, vehicles and settings will be uploaded to our EU server so you can access them on your other devices. Metadata is stripped from photo files, but the capture time and place are kept separately to place photos on the map. You can turn this off anytime. See our Privacy Policy for details.")
    }
    static func syncEnableConfirmAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncEnableConfirmAction", ru: "Включить", en: "Turn on")
    }
    // Migrated verbatim: wipe-server confirmation.
    static func wipeServerConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "wipeServerConfirmTitle",
           ru: "Очистить данные с сервера?",
           en: "Clear server data?")
    }
    static func wipeServerConfirmBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "wipeServerConfirmBody",
           ru: "Все ваши поездки, фотографии и гараж будут удалены с сервера. Локальные данные сохранятся, вы останетесь в аккаунте.\n\nСинхронизация будет выключена — вы сможете включить её снова, когда захотите.",
           en: "All your trips, photos and garage will be removed from the server. Local data stays on this device, your account is preserved.\n\nCloud sync will be turned off — you can re-enable it anytime.")
    }
    /// Показывается, если часть объектов удалить не удалось (сеть, сервер).
    /// Повтор безопасен: удалённое в выборку второго прохода не попадает.
    static func wipeServerPartial(_ lang: LanguageManager.Language) -> String {
        tr(lang, "wipeServerPartial",
           ru: "Часть данных удалить с сервера не получилось. Проверьте интернет и нажмите «Очистить данные на сервере» ещё раз.",
           en: "Some data couldn't be removed from the server. Check your connection and tap “Clear server data” again.")
    }
    static func wipeServerConfirmAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "wipeServerConfirmAction", ru: "Очистить", en: "Clear")
    }
    // Migrated verbatim: 3-way public-trips sign-out dialog.
    static func signOutPublishedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signOutPublishedTitle",
           ru: "У вас есть публичные поездки",
           en: "You have public trips")
    }
    static func signOutHidePublic(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signOutHidePublic",
           ru: "Скрыть публичные и выйти",
           en: "Hide public and sign out")
    }
    static func signOutKeepPublic(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signOutKeepPublic",
           ru: "Выйти, оставить публичные в ленте",
           en: "Sign out, leave public in feed")
    }
    // Sync sheet (frame 2).
    static func syncSheetTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncSheetTitle", ru: "Синхронизация", en: "Sync")
    }
    static func syncLastAt(_ lang: LanguageManager.Language, _ relative: String) -> String {
        "\(tr(lang, "syncLastAtHead", ru: "Последняя синхронизация", en: "Last sync")): \(relative)"
    }
    static func syncFailedCount(_ lang: LanguageManager.Language, count: Int) -> String {
        "\(tr(lang, "syncFailedCountHead", ru: "Ошибки", en: "Failed")): \(count)"
    }
    // Logs journal (frame 3).
    static func logsJournalTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "logsJournalTitle", ru: "Журнал", en: "Log")
    }
    static func logsSendCTA(_ lang: LanguageManager.Language) -> String {
        tr(lang, "logsSendCTA", ru: "Отправить логи разработчику", en: "Send logs to developer")
    }
    static func logsShareFile(_ lang: LanguageManager.Language) -> String {
        tr(lang, "logsShareFile", ru: "Поделиться файлом", en: "Share file")
    }
    /// F7: truthful caption — the export header embeds account_id and log
    /// lines may contain trip metadata, so no "no personal data" claims.
    static func logsPrivacyCaption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "logsPrivacyCaption",
           ru: "Логи помогают чинить баги. Перед отправкой файл можно просмотреть.",
           en: "Logs help us fix bugs. You can review the file before sending.")
    }
    static func logsEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "logsEmpty", ru: "Записей пока нет", en: "No entries yet")
    }
    static func logsLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "logsLoadFailed", ru: "Не удалось прочитать журнал", en: "Couldn't read the log")
    }
    // Blocked list.
    static func blockedSince(_ lang: LanguageManager.Language, _ date: String) -> String {
        switch lang {
        case .ru: return "Заблокирован \(date)"
        case .en: return "Blocked \(date)"
        case .de: return "Blockiert am \(date)"
        case .es: return "Bloqueado el \(date)"
        case .fr: return "Bloqué le \(date)"
        case .it: return "Bloccato il \(date)"
        case .pl: return "Zablokowany \(date)"
        case .id: return "Diblokir \(date)"
        case .tr: return "\(date) tarihinde engellendi"
        case .fil: return "Na-block noong \(date)"
        case .uk: return "Заблокований \(date)"
        case .kk: return "\(date) бұғатталды"
        case .pt: return "Bloqueado em \(date)"
        }
    }

    // MARK: - Me tab (0.6.0)

    static func meGuestName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meGuestName", ru: "Вы", en: "You")
    }
    /// Header placeholder when a signed-in account has no name yet — a prompt,
    /// not a name. Never printed as an author: see `cardAuthorName`.
    static func meAddYourName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meAddYourName", ru: "Добавьте имя", en: "Add your name")
    }
    static func achievementsSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsSection", ru: "Достижения", en: "Achievements")
    }
    /// Counter next to the section header — bare numbers, the noun lives in
    /// the header itself so the pill stays short on 360pt.
    static func achievementsProgress(
        _ lang: LanguageManager.Language, unlocked: Int, total: Int
    ) -> String {
        "\(unlocked) \(ofWord(lang)) \(total)"
    }
    static func achievementPinned(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementPinned", ru: "Закреплено", en: "Pinned")
    }
    static func achievementsEmpty(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsEmpty", ru: "Пока ничего не открыто", en: "Nothing unlocked yet")
    }
    /// Reassurance, not a call to action — achievements are never granted
    /// by tapping anything, so the hint must not read like a button.
    static func achievementsEmptyHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsEmptyHint",
           ru: "Достижения открываются сами, пока вы ездите",
           en: "Achievements unlock by themselves as you drive")
    }
    /// Same reassurance on SOMEBODY ELSE's profile. Deliberately says nothing
    /// about who the driver is: the app never learns their gender, and «пока
    /// он ездит» would be a guess printed under their name.
    static func achievementsEmptyOtherHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsEmptyOtherHint",
           ru: "Появятся после первых поездок",
           en: "They'll show up after the first drives")
    }
    static func historySection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "historySection", ru: "История", en: "History")
    }
    /// VoiceOver labels for the list/grid toggle — the control is icon-only.
    static func historyModeList(_ lang: LanguageManager.Language) -> String {
        tr(lang, "historyModeList", ru: "Списком", en: "List")
    }
    static func historyModeGrid(_ lang: LanguageManager.Language) -> String {
        tr(lang, "historyModeGrid", ru: "Плиткой", en: "Grid")
    }
    static func calendarClearFilter(_ lang: LanguageManager.Language) -> String {
        tr(lang, "calendarClearFilter", ru: "Сбросить", en: "Clear")
    }
    /// How many trips the picked days hold. Delegates to `tripsCount` so the
    /// RU declension table lives in exactly one place.
    static func calendarFilterActive(_ lang: LanguageManager.Language, count: Int) -> String {
        tripsCount(lang, n: count)
    }
    /// «км всего» / «миль всего» — подпись колонки в профиле.
    /// Подпись без числа рядом (скрытая статистика): форма «много».
    static func statsKmTotal(_ lang: LanguageManager.Language, unit: DistanceUnit) -> String {
        statsKmTotal(lang, unitLabel: unitDistanceShort(lang, unit: unit, value: 100, fractionDigits: 0))
    }

    /// Подпись под показанным числом: единицу склоняет `Measure` по нему же
    /// («1 332 мили всего», а не «1 332 миль»).
    static func statsKmTotal(_ lang: LanguageManager.Language, unitLabel u: String) -> String {
        switch lang {
        case .ru: return "\(u) всего"
        case .en: return "\(u) total"
        case .de: return "\(u) gesamt"
        case .es: return "\(u) en total"
        case .fr: return "\(u) au total"
        case .it: return "\(u) in totale"
        case .pl: return "\(u) łącznie"
        case .pt: return "\(u) no total"
        case .id: return "total \(u)"
        case .tr: return "toplam \(u)"
        case .fil: return "kabuuang \(u)"
        case .uk: return "\(u) усього"
        case .kk: return "барлығы \(u)"
        }
    }
    static func statsRegions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsRegions", ru: "регионов", en: "regions")
    }
    /// «Километры по месяцам» / «Мили по месяцам» — заголовок над графиком.
    ///
    /// Переехал из таблиц в switch, потому что единица тут не приписка в
    /// конце, а СЛОВО ВНУТРИ предложения, и место у него в разных языках
    /// разное: по-русски первое, по-турецки последнее. Склейкой из двух кусков
    /// такое не собирается — собиралось бы «Аylara göre мили».
    ///
    /// Не короткая подпись («км»), а полное слово: заголовок читается как
    /// фраза, и «км по месяцам» в ней выглядит обрывком.
    static func statsKmByMonth(_ lang: LanguageManager.Language, unit: DistanceUnit) -> String {
        let miles = unit == .miles
        switch lang {
        case .ru:  return miles ? "Мили по месяцам" : "Километры по месяцам"
        case .en:  return miles ? "Miles by month" : "Kilometres by month"
        case .de:  return miles ? "Meilen pro Monat" : "Kilometer pro Monat"
        case .es:  return miles ? "Millas por mes" : "Kilómetros por mes"
        case .fr:  return miles ? "Miles par mois" : "Kilomètres par mois"
        case .it:  return miles ? "Miglia per mese" : "Chilometri per mese"
        case .pl:  return miles ? "Mile według miesięcy" : "Kilometry według miesięcy"
        case .id:  return miles ? "Mil per bulan" : "Kilometer per bulan"
        case .tr:  return miles ? "Aylara göre mil" : "Aylara göre kilometre"
        case .fil: return miles ? "Milya kada buwan" : "Kilometro kada buwan"
        case .uk:  return miles ? "Милі за місяцями" : "Кілометри за місяцями"
        case .kk:  return miles ? "Айлар бойынша мильдер" : "Айлар бойынша километрлер"
        case .pt:  return miles ? "Milhas por mês" : "Quilômetros por mês"
        }
    }
    static func statsRecords(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsRecords", ru: "Рекорды", en: "Records")
    }
    static func recordLongest(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordLongest", ru: "Самая длинная", en: "Longest")
    }
    static func recordLongestDay(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordLongestDay", ru: "Дольше всего", en: "Longest day")
    }
    static func recordPerDay(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordPerDay", ru: "за один день", en: "in one day")
    }
    static func recordStreak(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordStreak", ru: "Лучшая серия", en: "Best streak")
    }
    static func recordStreakSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordStreakSub", ru: "подряд", en: "in a row")
    }
    /// «N дней» with proper RU plural agreement (день / дня / дней).
    static func daysCount(_ lang: LanguageManager.Language, n: Int) -> String {
        "\(n) \(nounDays(lang, n))"
    }
    /// «N поездок» with proper RU plural agreement (поездка / поездки / поездок).
    static func tripsCount(_ lang: LanguageManager.Language, n: Int) -> String {
        "\(n) \(nounTrips(lang, n))"
    }
    static func statsEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsEmptyTitle", ru: "Пока нечего показать", en: "Nothing to show yet")
    }
    /// Names what the screen will hold, not what the chart is called — the
    /// empty state promises places and records, which is why people come back.
    static func statsEmptyBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsEmptyBody",
           ru: "Проедьте первую поездку — здесь появятся километры, рекорды и новые места.",
           en: "Take your first drive — kilometres, records and new places will show up here.")
    }
    static func recordTripCta(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordTripCta", ru: "Записать поездку", en: "Record a trip")
    }
    static func settingsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsTitle", ru: "Настройки", en: "Settings")
    }
    /// Globe opt-in row. Deliberately NOT «Публичный профиль» — that exact
    /// label already names the account-visibility toggle in CloudSyncView
    /// (auth.isPublic); two same-named toggles with different semantics
    /// would be a privacy-misleading collision.
    static func settingsPublicProfile(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsPublicProfile",
           ru: "Поездки на глобальной карте",
           en: "Trips on the global map")
    }
    static func settingsNotifications(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsNotifications", ru: "Уведомления", en: "Notifications")
    }

    // MARK: - «Админ» (карточка видна только аккаунту с is_admin)

    /// Заголовок карточки, которую видит ровно один человек — тот, кому флаг
    /// `is_admin` поставили руками в базе. Переводы всё равно нужны все
    /// тринадцать: таблицы обязаны сходиться ключ в ключ, а язык у владельца
    /// свой, как у всех.
    static func adminSectionTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "adminSectionTitle", ru: "Админ", en: "Admin")
    }
    /// Единственная строка карточки. Не «Уведомления о регистрациях» — общий
    /// выключатель «Уведомления» строкой выше про СВОИ события, а этот
    /// тумблер про чужие, и путать их названием нельзя.
    static func adminNotifyNewUsers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "adminNotifyNewUsers", ru: "Новые пользователи", en: "New users")
    }
    /// Тело «?» — что именно произойдёт, а не как называется тумблер.
    static func adminHintNewUsers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "adminHintNewUsers",
           ru: "Пуш, когда в TripTrack регистрируется новый человек",
           en: "A push when someone new signs up for TripTrack")
    }

    // MARK: - «Приватность» (nested screen — PrivacySettingsView)

    /// The row in Настройки, and the title of the screen it opens.
    static func privacyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyTitle", ru: "Приватность", en: "Privacy")
    }
    static func privacyEdgesTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyEdgesTitle", ru: "Начало и конец поездок", en: "Trip start and end")
    }
    static func privacyPlacesSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyPlacesSection", ru: "Места, которые не видны другим", en: "Places others don't see")
    }
    static func privacyEdgeNever(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyEdgeNever", ru: "Не скрывать", en: "Don't hide")
    }
    static func privacyEdge200(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyEdge200", ru: "двор, парковка", en: "yard, parking")
    }
    static func privacyEdge500(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyEdge500", ru: "квартал, стоянка", en: "block, campsite")
    }
    static func privacyEdge1000(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyEdge1000", ru: "надёжнее для кемпинга", en: "safer for camping")
    }
    static func privacyEdgeFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyEdgeFootnote", ru: "Применяется ко всем поездкам, если для поездки не задано своё значение.", en: "Applies to every trip unless that trip has its own value.")
    }
    static func filmingTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "filmingTitle", ru: "Режим съёмки", en: "Filming mode")
    }
    static func filmingSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "filmingSubtitle", ru: "Скрытое не видно и на ваших экранах", en: "Hidden parts also disappear from your screens")
    }
    static func filmingAutoTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "filmingAutoTitle", ru: "Включать при записи экрана", en: "Turn on while recording")
    }
    static func filmingAutoSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "filmingAutoSubtitle", ru: "Сам включится и выключится", en: "Turns itself on and off")
    }
    static func filmingFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "filmingFootnote",
           ru: "В режиме съёмки карты и «Места» показывают поездки без скрытых участков, дома и синей точки. На экране записи точка остаётся.",
           en: "In filming mode, maps and Places hide hidden route sections, home and the blue location dot. The recording screen keeps the dot.")
    }
    static func filmingPreparing(_ lang: LanguageManager.Language) -> String {
        switch lang {
        case .ru: "Готовим режим съёмки"
        case .en: "Preparing filming mode"
        case .de: "Aufnahmemodus wird vorbereitet"
        case .es: "Preparando el modo de grabación"
        case .fr: "Préparation du mode vidéo"
        case .it: "Preparazione della modalità ripresa"
        case .pl: "Przygotowywanie trybu nagrywania"
        case .id: "Menyiapkan mode perekaman"
        case .tr: "Kayıt modu hazırlanıyor"
        case .fil: "Inihahanda ang mode ng pagre-record"
        case .uk: "Готуємо режим зйомки"
        case .kk: "Түсіру режимі дайындалуда"
        case .pt: "Preparando o modo de gravação"
        }
    }
    static func routeHiddenByAuthor(_ lang: LanguageManager.Language) -> String {
        tr(lang, "routeHiddenByAuthor", ru: "Маршрут скрыт автором", en: "The route is hidden by its author")
    }
    /// The row's own subtitle: what is inside, in three words.
    static func privacyRowSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyRowSub", ru: "кто вас видит", en: "who can see you")
    }
    /// Подпись строки «Приватность» с 0.9.6 — что сейчас скрыто, по одному
    /// факту на строку, через « · ». Ни одного факта — прежнее «Кто вас видит».
    static func privacySummaryFilming(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacySummaryFilming", ru: "Режим съёмки включён", en: "Filming mode on")
    }
    static func privacySummaryHome(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacySummaryHome", ru: "Дом скрыт", en: "Home hidden")
    }
    static func privacySummaryEdges(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacySummaryEdges", ru: "Начало и конец скрыты", en: "Start and end hidden")
    }
    static func privacySummaryProfileClosed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacySummaryProfileClosed", ru: "Профиль закрыт", en: "Profile private")
    }
    /// Заголовки групп экрана «Настройки» (0.9.6), как «Черновики» на «Я».
    static func settingsGroupApp(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsGroupApp", ru: "Приложение", en: "App")
    }
    static func settingsGroupAuthor(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsGroupAuthor", ru: "Связь с автором", en: "Contact the author")
    }
    /// Tighter than `settingsHintPublicProfile`, which stays as the «?» body:
    /// a subtitle has one line to say what the switch does.
    static func privacyPublicProfileSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyPublicProfileSub",
           ru: "Другие смогут открыть вашу страницу",
           en: "Other drivers can open your page")
    }
    /// Says what the switch ACTUALLY controls. The server field behind it is a
    /// notification flag — turning it off does not stop anyone from tagging
    /// you, and the copy must not imply that it does.
    static func privacyCompanionSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyCompanionSub",
           ru: "Уведомлять, когда вас отмечают попутчиком",
           en: "Notify me when someone tags me as a companion")
    }
    /// Under the card. The one promise none of the three switches can break.
    /// Принявший приглашение попутчик видит и приватную поездку
    /// (`TripAccessService.resolveTripAccess` на сервере: роль `companion`
    /// проверяется раньше `isPrivate`). «Не видит никто» было неправдой.
    static func privacyFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyFootnote",
           ru: "Приватную поездку видите только вы и попутчики, которых вы пригласили. Эти переключатели её не открывают.",
           en: "A private trip is seen only by you and companions you invited. None of these switches change that.")
    }
    static func settingsInbox(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsInbox", ru: "Входящие", en: "Inbox")
    }
    static func settingsUnits(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsUnits", ru: "Единицы", en: "Units")
    }
    static func themeSystem(_ lang: LanguageManager.Language) -> String {
        tr(lang, "themeSystem", ru: "Системная", en: "System")
    }
    static func settingsAvgSpeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsAvgSpeed", ru: "Средняя скорость", en: "Average speed")
    }
    static func settingsAccountSync(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsAccountSync", ru: "Аккаунт и синхронизация", en: "Account & sync")
    }
    static func settingsShareProfile(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsShareProfile", ru: "Поделиться профилем", en: "Share profile")
    }
    static func settingsSendLogs(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsSendLogs", ru: "Отправить логи", en: "Send debug logs")
    }
    /// Subtitle under «Отправить логи», which now sits in the card with the two
    /// author links: the logs are the attachment to that letter, and the line
    /// says what they are FOR rather than what they are.
    static func settingsSendLogsSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsSendLogsSub", ru: "если что-то сломалось", en: "when something breaks")
    }
    /// The nested screen that holds «Единицы» and «Средняя скорость» — named
    /// for what it contains, not «Прочее»: a row called «Другое» teaches
    /// nothing about whether the answer is behind it.
    static func settingsAppPrefs(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsAppPrefs", ru: "Единицы и формат", en: "Units & format")
    }
    /// Footnote under that screen's single card, in the same voice as the
    /// picker footnotes it opens.
    static func appPrefsFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "appPrefsFootnote",
           ru: "Как приложение считает и показывает цифры. На запись поездок это не влияет.",
           en: "How the app counts and shows numbers. Trip recording is unaffected.")
    }
    static func settingsProfileBackground(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsProfileBackground", ru: "Фон профиля", en: "Profile background")
    }
    static func rankProgressTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "rankProgressTitle", ru: "Уровень водителя", en: "Driver level")
    }
    static func awards(_ lang: LanguageManager.Language) -> String {
        tr(lang, "awards", ru: "Награды", en: "Awards")
    }
    static func nameEditorTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "nameEditorTitle", ru: "Имя", en: "Name")
    }
    static func nameHelper(_ lang: LanguageManager.Language, max: Int) -> String {
        switch lang {
        case .ru: return "Так вас увидят в ленте и профиле. До \(max) символов."
        case .en: return "This is how you'll appear in the feed and profile. Up to \(max) characters."
        case .de: return "So erscheinen Sie im Feed und im Profil. Bis zu \(max) Zeichen."
        case .es: return "Así aparecerás en el feed y en el perfil. Hasta \(max) caracteres."
        case .fr: return "C'est ainsi que vous apparaîtrez dans le fil et le profil. Jusqu'à \(max) caractères."
        case .it: return "È così che comparirai nel feed e nel profilo. Fino a \(max) caratteri."
        case .pl: return "Tak zobaczą Cię na tablicy i w profilu. Do \(max) znaków."
        case .id: return "Begini kamu akan tampil di feed dan profil. Maksimal \(max) karakter."
        case .tr: return "Akışta ve profilde böyle görüneceksin. En fazla \(max) karakter."
        case .fil: return "Ganito ka lalabas sa feed at profile. Hanggang \(max) na karakter."
        case .uk: return "Так вас побачать у стрічці та профілі. До \(max) символів."
        case .kk: return "Таспада және профильде осылай көрінесіз. \(max) таңбаға дейін."
        case .pt: return "É assim que você vai aparecer no feed e no perfil. Até \(max) caracteres."
        }
    }
    /// «342 подписчика» with RU plural agreement (подписчик / подписчика / подписчиков).
    static func followersCount(_ lang: LanguageManager.Language, n: Int) -> String {
        "\(n) \(followersCaption(lang, n: n))"
    }
    /// «128 подписок» with RU plural agreement (подписка / подписки / подписок).
    static func followingCountLabel(_ lang: LanguageManager.Language, n: Int) -> String {
        "\(n) \(followingCaption(lang, n: n))"
    }
    /// Листать дальше можно: `cappedAppend` на глубине 3 подменяет верхний
    /// экран. Ограничен только путь назад — прежний текст обещал тупик.
    static func followDepthNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followDepthNote",
           ru: "«Назад» вернёт не дальше чем на 3 экрана",
           en: "Back returns up to 3 screens")
    }

    // MARK: - Audit-fix additions (0.6.0 post-release pass)

    /// «14 дней подряд» / "14 day streak" — trip-complete streak row.
    static func streakDaysInARow(_ lang: LanguageManager.Language, n: Int) -> String {
        let d = daysCount(lang, n: n)
        switch lang {
        case .ru: return "\(d) подряд"
        case .en: return "\(n) day streak"
        case .de: return "\(d) in Folge"
        case .es: return "\(d) seguidos"
        case .fr: return "\(d) d'affilée"
        case .it: return "\(d) di fila"
        case .pl: return "\(d) z rzędu"
        case .id: return "\(d) berturut-turut"
        case .tr: return "üst üste \(d)"
        case .fil: return "\(d) na sunod-sunod"
        case .uk: return "\(d) поспіль"
        case .kk: return "қатарынан \(d)"
        case .pt: return "\(d) seguidos"
        }
    }
    static func repeatRouteTimes(_ lang: LanguageManager.Language, n: Int) -> String {
        switch lang {
        case .ru: return "Похожих поездок в истории: \(n)"
        case .en: return "Similar recorded trips: \(n)"
        case .de: return "Ähnliche aufgezeichnete Fahrten: \(n)"
        case .es: return "Viajes similares registrados: \(n)"
        case .fr: return "Trajets similaires enregistrés : \(n)"
        case .it: return "Viaggi simili registrati: \(n)"
        case .pl: return "Podobne zapisane przejazdy: \(n)"
        case .id: return "Perjalanan serupa yang tercatat: \(n)"
        case .tr: return "Kaydedilen benzer geziler: \(n)"
        case .fil: return "Mga katulad na naitalang biyahe: \(n)"
        case .uk: return "Схожих поїздок в історії: \(n)"
        case .kk: return "Тарихтағы ұқсас сапарлар: \(n)"
        case .pt: return "Viagens semelhantes registradas: \(n)"
        }
    }
    /// «Без авто» — shorter than noVehicle's «Без машины» (idle-HUD chip).
    static func moreActions(_ lang: LanguageManager.Language) -> String {
        tr(lang, "moreActions", ru: "Ещё", en: "More")
    }
    static func openRouteMapA11y(_ lang: LanguageManager.Language) -> String {
        tr(lang, "openRouteMapA11y", ru: "Открыть карту маршрута", en: "Open route map")
    }
    /// Строка-действие на карточке предпросмотра снимка под булавкой карты:
    /// карточка отвечает «что это за кадр», а эта строка — «а целиком?».
    static func openPhotoAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "openPhotoAction", ru: "Открыть снимок", en: "Open photo")
    }
    /// VoiceOver HINT (verb phrase) for the poster title button.
    static func editTitleA11y(_ lang: LanguageManager.Language) -> String {
        tr(lang, "editTitleA11y", ru: "Изменяет название поездки", en: "Edits the trip title")
    }
    static func blockedListLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "blockedListLoadFailed",
           ru: "Не удалось загрузить список",
           en: "Couldn't load the list")
    }
    /// Caption WITHOUT the number — the counter renders it separately.
    static func followersCaption(_ lang: LanguageManager.Language, n: Int) -> String {
        switch lang {
        case .ru: return plural(lang, n, one: "подписчик", few: "подписчика", many: "подписчиков")
        case .en: return plural(lang, n, one: "follower", many: "followers")
        case .de: return plural(lang, n, one: "Follower", many: "Follower")
        case .es: return plural(lang, n, one: "seguidor", many: "seguidores")
        case .fr: return plural(lang, n, one: "abonné", many: "abonnés")
        case .it: return plural(lang, n, one: "follower", many: "follower")
        case .pl: return plural(lang, n, one: "obserwujący", few: "obserwujących", many: "obserwujących")
        case .id: return "pengikut"
        case .tr: return "takipçi"
        case .fil: return "tagasunod"
        case .uk: return plural(lang, n, one: "підписник", few: "підписники", many: "підписників")
        case .kk: return "жазылушы"
        case .pt: return plural(lang, n, one: "seguidor", many: "seguidores")
        }
    }
    static func followingCaption(_ lang: LanguageManager.Language, n: Int) -> String {
        switch lang {
        case .ru: return plural(lang, n, one: "подписка", few: "подписки", many: "подписок")
        case .en: return "following"
        case .de: return "gefolgt"
        case .es: return "siguiendo"
        case .fr: return "abonnements"
        case .it: return "seguiti"
        case .pl: return "obserwowanych"
        case .id: return "diikuti"
        case .tr: return "takip edilen"
        case .fil: return "sinusundan"
        case .uk: return plural(lang, n, one: "підписка", few: "підписки", many: "підписок")
        case .kk: return "жазылым"
        case .pt: return "seguindo"
        }
    }
    // MARK: - Share sheet (0.6.0)

    // MARK: - Comment replies (0.6.0)

    /// Owner «…» entries on a feed card (canon).
    static func edit(_ lang: LanguageManager.Language) -> String {
        tr(lang, "edit", ru: "Редактировать", en: "Edit")
    }
    static func makePrivateAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "makePrivateAction", ru: "Сделать приватной", en: "Make private")
    }

    // Canon alert copy (Figma «Лента · Алерт · точно приватной? / точно
    // удалить?»): plain question, one line of consequence, «Нет» / «Да, …».
    // Undo toasts after the alert (canon «после "Да" в алерте»).
    static func tripHiddenToast(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripHiddenToast", ru: "Поездка скрыта из ленты", en: "Trip hidden from the feed")
    }
    static func tripDeletedToast(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripDeletedToast", ru: "Поездка удалена", en: "Trip deleted")
    }
    static func undoAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "undoAction", ru: "Отменить", en: "Undo")
    }

    static func hideFromFeedAlertTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "hideFromFeedAlertTitle", ru: "Точно скрыть из ленты?", en: "Hide from the feed?")
    }
    /// Действие ставит `isPrivate = true`: при синхронизации поездка остаётся
    /// на сервере и видна приглашённым попутчикам — «только в дневнике» было
    /// неправдой.
    static func hideFromFeedAlertBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "hideFromFeedAlertBody",
           ru: "Её не будет в общей ленте и в вашем профиле.",
           en: "It leaves the public feed and your profile.")
    }
    static func hideFromFeedAlertConfirm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "hideFromFeedAlertConfirm", ru: "Да, скрыть", en: "Yes, hide")
    }
    static func deleteTripAlertTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteTripAlertTitle", ru: "Точно удалить поездку?", en: "Delete this trip?")
    }
    static func deleteTripAlertBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteTripAlertBody",
           ru: "Маршрут, фото и статистика исчезнут из вашего дневника.",
           en: "Its route, photos and stats disappear from your diary.")
    }
    static func deleteTripAlertConfirm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "deleteTripAlertConfirm", ru: "Да, удалить", en: "Yes, delete")
    }
    static func no(_ lang: LanguageManager.Language) -> String {
        tr(lang, "no", ru: "Нет", en: "No")
    }

    static func makePrivateConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "makePrivateConfirmTitle",
           ru: "Сделать поездку приватной?",
           en: "Make this trip private?")
    }

    /// Header link on the detail preview → full thread.
    static func commentsSeeAll(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commentsSeeAll", ru: "Все", en: "All")
    }
    static func commentReply(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commentReply", ru: "Ответить", en: "Reply")
    }
    static func commentReplyingTo(_ lang: LanguageManager.Language, _ name: String) -> String {
        switch lang {
        case .ru: return "В ответ \(name)"
        case .en: return "Replying to \(name)"
        case .de: return "Antwort an \(name)"
        case .es: return "Respondiendo a \(name)"
        case .fr: return "En réponse à \(name)"
        case .it: return "In risposta a \(name)"
        case .pl: return "Odpowiedź do \(name)"
        case .id: return "Membalas \(name)"
        case .tr: return "\(name) kişisine yanıt"
        case .fil: return "Sumasagot kay \(name)"
        case .uk: return "У відповідь \(name)"
        case .kk: return "\(name) жауап ретінде"
        case .pt: return "Respondendo a \(name)"
        }
    }

    /// Short sign-in label for chrome (feed header pill, guest states).
    static func signInShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "signInShort", ru: "Войти", en: "Sign in")
    }

    static func shareTripTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "shareTripTitle", ru: "Поделиться поездкой", en: "Share trip")
    }
    /// Sits under the preview: says what the card is FOR, so the formats
    /// above it read as choices rather than settings.
    static func shareCardCaption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "shareCardCaption",
           ru: "Готовая карточка — в чат, пост или сторис",
           en: "Ready-made card — for a chat, a post or a story")
    }
    static func shareCopyLink(_ lang: LanguageManager.Language) -> String {
        tr(lang, "shareCopyLink", ru: "Копировать", en: "Copy")
    }

    /// VoiceOver label for the circular close button on sheet headers.
    static func closeSheet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "closeSheet", ru: "Закрыть", en: "Close")
    }
    static func reportProfileAction(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportProfileAction", ru: "Пожаловаться", en: "Report")
    }
    /// «…» menu entry on a public profile — toggles with the block state.
    static func blockProfileAction(
        _ lang: LanguageManager.Language, isBlocked: Bool
    ) -> String {
        isBlocked ? blockProfileUnblock(lang) : blockProfileBlock(lang)
    }
    static func blockProfileUnblock(_ lang: LanguageManager.Language) -> String {
        tr(lang, "blockProfileUnblock", ru: "Разблокировать", en: "Unblock")
    }
    static func blockProfileBlock(_ lang: LanguageManager.Language) -> String {
        tr(lang, "blockProfileBlock", ru: "Заблокировать", en: "Block")
    }
    /// The confirmation the «…» row raises. Its button reuses
    /// `blockProfileAction` above — one verb, named once.
    static func blockProfileConfirmTitle(
        _ lang: LanguageManager.Language, isBlocked: Bool
    ) -> String {
        isBlocked
            ? tr(lang, "blockProfileConfirmTitleUnblock",
                 ru: "Разблокировать пользователя?", en: "Unblock this user?")
            : tr(lang, "blockProfileConfirmTitleBlock",
                 ru: "Заблокировать пользователя?", en: "Block this user?")
    }
    static func blockProfileConfirmBody(
        _ lang: LanguageManager.Language, isBlocked: Bool
    ) -> String {
        isBlocked
            ? tr(lang, "blockProfileConfirmBodyUnblock",
                 ru: "Пользователь снова сможет видеть ваши публичные поездки и подписываться на вас.",
                 en: "This user will again be able to see your public trips and follow you.")
            : tr(lang, "blockProfileConfirmBodyBlock",
                 ru: "Пользователь не увидит ваш контент, а его поездки не появятся в вашей ленте. Вы оба автоматически отписываетесь друг от друга.",
                 en: "This user won't see your content, and their trips won't appear in your feed. Any follows between you will be removed.")
    }
    /// «…» menu entry on a public profile — puts the profile URL on the
    /// pasteboard. The share row above it reuses `settingsShareProfile`.
    static func copyProfileLink(_ lang: LanguageManager.Language) -> String {
        tr(lang, "copyProfileLink", ru: "Скопировать ссылку", en: "Copy link")
    }
    /// Toast that answers the copy — the pasteboard itself says nothing.
    static func profileLinkCopied(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileLinkCopied", ru: "Ссылка скопирована", en: "Link copied")
    }
    /// Long-press on the name in a profile. The name — not the @handle: the
    /// handle is still device-local, so it is the name that Поиск can find.
    static func profileNameCopied(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileNameCopied", ru: "Имя скопировано", en: "Name copied")
    }
    /// Comment-create throttle (10/min server-side).
    static func commentRateLimited(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commentRateLimited",
           ru: "Слишком много комментариев — подождите минуту",
           en: "Too many comments — wait a minute")
    }

    // MARK: - Companions

    static func companionsSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsSection", ru: "Попутчики", en: "Companions")
    }
    static func companionsAddPrompt(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsAddPrompt", ru: "Добавить попутчиков", en: "Add companions")
    }
    static func companionsEmptyHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsEmptyHint", ru: "Кто ехал с вами?", en: "Who rode with you?")
    }
    /// Fix 2: own trip, not yet on the server — the invite row is shown
    /// disabled (not a button) with this hint instead of the ordinary
    /// `companionsEmptyHint`, because inviting isn't possible yet either.
    /// Условие — поездка на сервере (`isOnServer`), а не публичность: приватную
    /// поездку в облаке тоже можно делить с попутчиками. «Опубликуйте» толкало
    /// открыть поездку всем без нужды.
    static func companionsPublishFirstHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsPublishFirstHint",
           ru: "Чтобы звать попутчиков, поездка должна быть в облаке",
           en: "To invite companions, the trip needs to be in the cloud")
    }
    /// The OTHER reason the invite row can't act yet, and the one that used
    /// to be misreported as `companionsPublishFirstHint`: a signed-out
    /// viewer on their own trip — which may well be published already, so
    /// telling them to publish it is both wrong and a dead end. Unlike the
    /// publish hint, this row IS tappable: it opens the sign-in sheet.
    static func companionsSignInHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsSignInHint",
           ru: "Войдите, чтобы звать попутчиков",
           en: "Sign in to invite companions")
    }
    /// «Позвать» — opens the (Task 3) candidate picker. Same word for both
    /// the empty-state row and the smaller CTA appended after an existing
    /// roster.
    static func companionsInvite(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsInvite", ru: "Позвать", en: "Invite")
    }
    /// The note a roster row carries while the invite is unanswered.
    static func companionsWaiting(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsWaiting", ru: "ждёт", en: "Pending")
    }
    /// Declined rows reach the OWNER's roster only. They used to be told
    /// apart by dimming alone, which says "different" without saying how —
    /// on the roster screen, where the owner goes specifically to see who
    /// answered what, the row says it outright.
    static func companionsDeclinedNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsDeclinedNote", ru: "отказался", en: "Declined")
    }
    /// A companion with no display name — an account that never set one.
    static func companionsNoName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsNoName", ru: "Без имени", en: "No name")
    }

    // MARK: - Companions summary plaque (trip detail)

    /// The plaque's second line when at least one companion accepted, on
    /// the viewer's OWN trip.
    static func companionsRodeWithYou(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsRodeWithYou", ru: "Ездили вместе с вами", en: "Rode along with you")
    }
    /// Same line on someone else's trip — the viewer isn't the driver, so
    /// "с вами" would be a lie for a stranger and only accidentally true
    /// for a companion.
    static func companionsRodeTogether(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsRodeTogether", ru: "Ездили вместе", en: "Rode along")
    }
    /// The plaque's second line when NOBODY has accepted yet and the
    /// invites are still out.
    static func companionsAwaitingReply(
        _ count: Int, _ lang: LanguageManager.Language
    ) -> String {
        switch lang {
        case .ru: return plural(lang, count, one: "Ждём ответа", many: "Ждём ответов")
        case .en: return plural(lang, count, one: "Waiting for a reply", many: "Waiting for replies")
        case .de: return plural(lang, count, one: "Warten auf eine Antwort", many: "Warten auf Antworten")
        case .es: return plural(lang, count, one: "Esperando respuesta", many: "Esperando respuestas")
        case .fr: return plural(lang, count, one: "En attente d'une réponse", many: "En attente de réponses")
        case .it: return plural(lang, count, one: "In attesa di una risposta", many: "In attesa di risposte")
        case .pl: return plural(lang, count, one: "Czekamy na odpowiedź", many: "Czekamy na odpowiedzi")
        case .id: return "Menunggu jawaban"
        case .tr: return plural(lang, count, one: "Yanıt bekleniyor", many: "Yanıtlar bekleniyor")
        case .fil: return "Naghihintay ng sagot"
        case .uk: return plural(lang, count, one: "Чекаємо відповіді", many: "Чекаємо відповідей")
        case .kk: return "Жауап күтудеміз"
        case .pt: return plural(lang, count, one: "Aguardando resposta", many: "Aguardando respostas")
        }
    }
    /// Appended after `companionsRodeWithYou` when some accepted and others
    /// haven't answered — the accepted names are what the plaque shows, so
    /// without this the pending invites would be invisible until the roster
    /// screen is opened.
    static func companionsPendingSuffix(
        _ count: Int, _ lang: LanguageManager.Language
    ) -> String {
        switch lang {
        case .ru: return count == 1 ? "ещё один ждёт" : "ещё \(count) ждут"
        case .en: return count == 1 ? "1 more pending" : "\(count) more pending"
        case .de: return count == 1 ? "1 weitere offen" : "\(count) weitere offen"
        case .es: return count == 1 ? "1 más pendiente" : "\(count) más pendientes"
        case .fr: return count == 1 ? "1 autre en attente" : "\(count) autres en attente"
        case .it: return count == 1 ? "1 altro in attesa" : "\(count) altri in attesa"
        case .pl: return count == 1 ? "jeszcze 1 czeka" : "jeszcze \(count) czeka"
        case .id: return "\(count) lagi menunggu"
        case .tr: return "\(count) kişi daha bekliyor"
        case .fil: return "\(count) pa ang naghihintay"
        case .uk: return count == 1 ? "ще один чекає" : "ще \(count) чекають"
        case .kk: return "тағы \(count) күтуде"
        case .pt: return count == 1 ? "mais 1 aguardando" : "mais \(count) aguardando"
        }
    }
    /// The plaque's second line when every invite was declined — owner-only
    /// by construction (declined rows never leave the server for anyone
    /// else).
    static func companionsAllDeclined(
        _ count: Int, _ lang: LanguageManager.Language
    ) -> String {
        switch lang {
        case .ru: return plural(lang, count, one: "Отказался", many: "Отказались")
        case .en: return "Declined the invite"
        case .de: return "Einladung abgelehnt"
        case .es: return "Rechazaron la invitación"
        case .fr: return "Ont refusé l'invitation"
        case .it: return "Hanno rifiutato l'invito"
        case .pl: return "Odrzucili zaproszenie"
        case .id: return "Menolak undangan"
        case .tr: return "Daveti reddetti"
        case .fil: return "Tinanggihan ang imbitasyon"
        case .uk: return plural(lang, count, one: "Відмовився", many: "Відмовились")
        case .kk: return "Шақыруды қабылдамады"
        case .pt: return "Recusaram o convite"
        }
    }
    /// Tail of the names line when more people are on the trip than the
    /// plaque spells out: «Аня К., Дмитрий П. и ещё 2».
    static func companionsAndMore(
        _ count: Int, _ lang: LanguageManager.Language
    ) -> String {
        switch lang {
        case .ru: return "и ещё \(count)"
        case .en: return "and \(count) more"
        case .de: return "und \(count) weitere"
        case .es: return "y \(count) más"
        case .fr: return "et \(count) de plus"
        case .it: return "e altri \(count)"
        case .pl: return "i jeszcze \(count)"
        case .id: return "dan \(count) lagi"
        case .tr: return "ve \(count) kişi daha"
        case .fil: return "at \(count) pa"
        case .uk: return "і ще \(count)"
        case .kk: return "және тағы \(count)"
        case .pt: return "e mais \(count)"
        }
    }
    static func companionsLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsLoadFailed",
           ru: "Не удалось загрузить попутчиков",
           en: "Couldn't load companions")
    }
    /// Task 7: shown alongside a cached roster (`Trip.companions`) on the
    /// viewer's own trip when today's `/companions/list` refresh failed —
    /// real rows ARE on screen, so this is deliberately quieter than
    /// `companionsLoadFailed`'s error phrasing, just flagging that they
    /// might be out of date.
    static func companionsCachedNotice(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsCachedNotice",
           ru: "Нет сети — может быть неактуально",
           en: "Offline — may be out of date")
    }
    /// Confirmation after picking photos. The system picker opens on a
    /// library that already holds everything you added before, so without a
    /// receipt afterwards there is nothing to tell "added" from "looked at
    /// the same photos again".
    static func photosAdded(_ count: Int, _ lang: LanguageManager.Language) -> String {
        let p = photosCount(lang, n: count)
        switch lang {
        case .ru: return "Добавлено \(p)"
        case .en: return "\(p) added"
        case .de: return "\(p) hinzugefügt"
        case .es: return "\(p) añadidas"
        case .fr: return "\(p) ajoutées"
        case .it: return "\(p) aggiunte"
        case .pl: return "Dodano \(p)"
        case .id: return "\(p) ditambahkan"
        case .tr: return "\(p) eklendi"
        case .fil: return "Naidagdag ang \(p)"
        case .uk: return "Додано \(p)"
        case .kk: return "\(p) қосылды"
        case .pt: return "\(p) adicionadas"
        }
    }
    static func companionsRemoveFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsRemoveFailed",
           ru: "Не удалось убрать попутчика",
           en: "Couldn't remove companion")
    }
    /// Task 6: a companion's photo pick failed to reach the server at all
    /// (the required thumbnail part never landed). Shown as an error
    /// toast; the photo strip itself is left untouched (see
    /// `CompanionPhotoUploadController`'s doc comment).
    static func companionPhotoUploadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionPhotoUploadFailed",
           ru: "Не удалось загрузить фото",
           en: "Couldn't upload photo")
    }
    /// Task 6: a companion's photo DID land (its thumbnail is on the
    /// server and it's visible on the trip) but the full-quality original
    /// didn't. Deliberately NOT phrased as a failure — the photo is there.
    static func companionPhotoUploadDegraded(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionPhotoUploadDegraded",
           ru: "Фото добавлено, но в уменьшенном качестве",
           en: "Photo added, but at reduced quality")
    }
    /// Task 6, review fix: a companion picked SEVERAL photos and only some
    /// landed — the rest were genuinely attempted and failed, not silently
    /// skipped. `succeeded`/`total` name exactly how many, so this can
    /// never be read as a flat failure when photos actually did get added.
    static func companionPhotoUploadPartial(_ succeeded: Int, _ total: Int, _ lang: LanguageManager.Language) -> String {
        let ratio = "\(succeeded) \(ofWord(lang)) \(total) \(nounPhotos(lang, total))"
        switch lang {
        case .ru: return "Добавлено \(ratio)"
        case .en: return "\(ratio) added"
        case .de: return "\(ratio) hinzugefügt"
        case .es: return "\(ratio) añadidas"
        case .fr: return "\(ratio) ajoutées"
        case .it: return "\(ratio) aggiunte"
        case .pl: return "Dodano \(ratio)"
        case .id: return "\(ratio) ditambahkan"
        case .tr: return "\(ratio) eklendi"
        case .fil: return "Naidagdag ang \(ratio)"
        case .uk: return "Додано \(ratio)"
        case .kk: return "\(ratio) қосылды"
        case .pt: return "\(ratio) adicionadas"
        }
    }
    /// Task 6, review fix: the upload itself succeeded (at least one photo
    /// landed on the server), but the follow-up refresh of the trip's
    /// photo list failed — a distinct, separate network call. The strip
    /// keeps showing whatever it showed before this attempt (see
    /// `TripDetailView.uploadCompanionPhotos`); this says why the newly
    /// added photo isn't visible YET, not that the upload failed.
    static func companionPhotoReloadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionPhotoReloadFailed",
           ru: "Фото загружено, но список не обновился. Загляните на поездку позже",
           en: "Photo uploaded, but the list didn't refresh. Check back on this trip later")
    }
    /// Fix 1: the trip owner tried to delete a companion's remote-only
    /// photo (no local row — `/photos/delete` failed). The optimistic
    /// removal from the strip is rolled back alongside this toast.
    static func companionPhotoDeleteFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionPhotoDeleteFailed",
           ru: "Не удалось удалить фото",
           en: "Couldn't delete photo")
    }
    static func companionsRemoveConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsRemoveConfirmTitle", ru: "Убрать попутчика?", en: "Remove companion?")
    }
    /// The confirmation dialog's destructive button AND the row's own
    /// remove control — deliberately NOT `delete`: a companion is being
    /// taken off the trip, not destroyed, and the dialog's own title
    /// already says «Убрать».
    static func companionsRemove(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsRemove", ru: "Убрать", en: "Remove")
    }
    /// Fix 3: a companion's own affordance for leaving someone else's
    /// trip — the «…» popover item, the confirmation dialog's title (used
    /// as a question, mirroring `deleteTrip`'s reuse pattern for its own
    /// confirmation) and its destructive button.
    static func companionsLeaveTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsLeaveTrip", ru: "Покинуть поездку", en: "Leave trip")
    }
    static func companionsLeaveConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsLeaveConfirmTitle", ru: "Покинуть эту поездку?", en: "Leave this trip?")
    }
    static func companionsLeaveFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsLeaveFailed",
           ru: "Не удалось покинуть поездку",
           en: "Couldn't leave the trip")
    }

    // MARK: - Companions picker (Task 3)

    /// `CompanionsPickerSheet`'s own header — deliberately not reusing
    /// `companionsInvite` ("Позвать"), which is the CTA that OPENS this
    /// sheet, not what the sheet itself is titled.
    static func companionsPickerTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsPickerTitle", ru: "Пригласить попутчика", en: "Invite a companion")
    }
    static func companionsSearchPlaceholder(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsSearchPlaceholder",
           ru: "Поиск по подпискам",
           en: "Search who you follow")
    }
    /// The picker's loaded-and-empty state — states the actual rule rather
    /// than implying the request is broken.
    static func companionsCandidatesEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsCandidatesEmptyTitle", ru: "Некого позвать", en: "No one to invite")
    }
    static func companionsCandidatesEmptyHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsCandidatesEmptyHint",
           ru: "Позвать можно только тех, на кого вы подписаны.",
           en: "You can only invite people you follow.")
    }
    static func companionsCandidatesLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsCandidatesLoadFailed",
           ru: "Не удалось загрузить список",
           en: "Couldn't load the list")
    }
    static func companionsInviteFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsInviteFailed", ru: "Не удалось позвать", en: "Couldn't invite")
    }
    /// The row state right after a successful (optimistic) tap — kept
    /// lowercase to match `companionsWaiting`'s «ждёт» styling.
    static func companionsInvited(_ lang: LanguageManager.Language) -> String {
        tr(lang, "companionsInvited", ru: "приглашён", en: "Invited")
    }

    // MARK: - «Со мной» profile section (Task 5)

    /// Section header. Reuses `ProfileTripRow` — same row `historySection`
    /// draws for the user's own trips — but each row names the driver, the
    /// one fact that tells this section apart from «История».
    static func withMeSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "withMeSection", ru: "Со мной", en: "With me")
    }
    static func withMeLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "withMeLoadFailed", ru: "Не удалось загрузить поездки", en: "Couldn't load trips")
    }
    /// The driver-name fallback for a «Со мной» row. Same copy as the four
    /// pre-existing inline `displayName ?? (lang == .ru ? "Без имени" :
    /// "No name")` spots (`TripCompanionsSection.swift`,
    /// `CompanionsPickerSheet.swift`, `TripDetailView.swift` ×2) — this task
    /// only owns `WithMeSection`'s copy of that pattern (review finding),
    /// not a sweep of the pre-existing ones.
    static func withMeDriverNoName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "withMeDriverNoName", ru: "Без имени", en: "No name")
    }

    // MARK: - Achievements screens (0.6.0)

    /// Navigation title of the full achievements screen. Same copy as the
    /// profile section header — aliased rather than duplicated so the two
    /// can never drift apart mid-navigation.
    static func achievementsTitle(_ lang: LanguageManager.Language) -> String {
        achievementsSection(lang)
    }
    /// The screen's own counter, which — unlike the profile pill — has room
    /// for the verb. Built on `achievementsProgress` so «из»/«of» is written
    /// once; `AppStrings.` qualifies `unlocked` past the Int parameter.
    static func achievementsOpenedOf(
        _ lang: LanguageManager.Language, unlocked: Int, total: Int
    ) -> String {
        let progress = achievementsProgress(lang, unlocked: unlocked, total: total)
        return "\(progress) \(AppStrings.unlocked(lang))"
    }
    static func achievementsCollectHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsCollectHint",
           ru: "Соберите коллекцию дорожных достижений",
           en: "Collect the road achievement set")
    }
    static func achievementsFilterAll(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsFilterAll", ru: "Все", en: "All")
    }
    static func achievementsFilterUnlocked(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsFilterUnlocked", ru: "Открытые", en: "Unlocked")
    }
    static func achievementsFilterSecret(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsFilterSecret", ru: "Секретные", en: "Secret")
    }
    /// Stand-in title of a hidden badge. Typographic, so it is identical in
    /// both languages; the parameter keeps the call site uniform with every
    /// other title on the screen.
    static func achievementsSecretTitle(_ lang: LanguageManager.Language) -> String {
        "? ? ?"
    }
    static func achievementsSecretCaption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementsSecretCaption", ru: "Секретное", en: "Secret")
    }
    /// Global rarity line. `percent` is the bare number already formatted for
    /// the locale («0,4» in RU, "0.4" in EN) — the caller owns the separator,
    /// this owns the sign and the wording around it.
    static func achievementsEarnedBy(
        _ lang: LanguageManager.Language, percent: String
    ) -> String {
        switch lang {
        case .ru: return "Получили \(percent)%"
        case .en: return "Earned by \(percent)%"
        case .de: return "Von \(percent) % erreicht"
        case .es: return "Lo tiene el \(percent) %"
        case .fr: return "Obtenu par \(percent) %"
        case .it: return "Ottenuto dal \(percent)%"
        case .pl: return "Zdobyło \(percent)%"
        case .id: return "Diperoleh \(percent)%"
        case .tr: return "%\(percent) kişide var"
        case .fil: return "Nakuha ng \(percent)%"
        case .uk: return "Отримали \(percent)%"
        case .kk: return "\(percent)% алды"
        case .pt: return "Conquistado por \(percent)%"
        }
    }
    /// Hero chips: «Легендарных 1». RU needs the genitive plural, which
    /// `BadgeRarity.titleRu()` (feminine singular, «Легендарная») can't give,
    /// so the declined forms live here with the rest of the copy. EN reuses
    /// the enum's own titles, including "Special" for `.exclusive`.
    static func achievementsRarityCount(
        _ lang: LanguageManager.Language, rarity: BadgeRarity, count: Int
    ) -> String {
        guard lang == .ru else { return "\(rarity.title(lang)) \(count)" }
        // Russian counts the rarity in the genitive plural: «Редких 3».
        let word: String
        switch rarity {
        case .common:    word = "Обычных"
        case .uncommon:  word = "Необычных"
        case .rare:      word = "Редких"
        case .epic:      word = "Эпических"
        case .legendary: word = "Легендарных"
        case .exclusive: word = "Особых"
        }
        return "\(word) \(count)"
    }
    /// The DETAIL screen is about one award — canon titles all four of its
    /// states in the singular, against the plural of the list behind it.
    static func achievementDetailTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementDetailTitle", ru: "Достижение", en: "Achievement")
    }
    static func achievementPin(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementPin", ru: "Закрепить", en: "Pin")
    }
    static func achievementUnpin(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementUnpin", ru: "Открепить", en: "Unpin")
    }
    static func achievementPinConfirmTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementPinConfirmTitle",
           ru: "Закрепить достижение?",
           en: "Pin this achievement?")
    }
    /// Says who sees it, because pinning is the one achievement action with a
    /// consequence outside the owner's own screen.
    /// Закрепление живёт только на этом телефоне (`SettingsManager.pinnedBadgeId`,
    /// `UserDefaults`) и на сервер не уходит: чужой профиль показывает
    /// серверный `recentBadges`. Прежнее «увидят все» было неправдой.
    static func achievementPinConfirmBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "achievementPinConfirmBody",
           ru: "Оно будет первым на вашем экране «Я».",
           en: "It goes to the top of your Me tab.")
    }
    /// Progress toward a locked badge. Pure assembly — `current`, `target` and
    /// `unit` all arrive formatted, so the separator and the unit are the
    /// caller's; the language parameter keeps the call site uniform.
    static func achievementLockedProgress(
        _ lang: LanguageManager.Language, current: String, target: String, unit: String
    ) -> String {
        "\(current) / \(target) \(unit)"
    }

    // MARK: - «Мой профиль» hub (0.6.0, Figma 1687:119)

    static func myProfileTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileTitle", ru: "Мой профиль", en: "My profile")
    }
    static func myProfileChangeAvatar(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileChangeAvatar", ru: "Сменить аватар", en: "Change avatar")
    }
    /// The grid has no Done button — say so, or the tap reads as unsaved.
    static func myProfileAvatarHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileAvatarHint",
           ru: "Тап по эмодзи — аватар сохранится сразу",
           en: "Tap an emoji — saved right away")
    }
    /// The hub rows deliberately carry the same word as the editor each one
    /// opens, so the four below forward to the editor titles instead of
    /// keeping a second copy of the copy.
    static func myProfileRowName(_ lang: LanguageManager.Language) -> String {
        nameEditorTitle(lang)
    }
    static func myProfileRowUsername(_ lang: LanguageManager.Language) -> String {
        usernameTitle(lang)
    }
    static func myProfileRowAbout(_ lang: LanguageManager.Language) -> String {
        aboutTitle(lang)
    }
    static func myProfileRowLevel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileRowLevel", ru: "Уровень", en: "Level")
    }
    static func myProfileRowCountry(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileRowCountry", ru: "Страна", en: "Country")
    }
    /// Bottom row of the hub — opens the public profile as strangers see it.
    static func myProfileRowPreview(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileRowPreview", ru: "Как видят другие", en: "How others see you")
    }
    /// Shown under the avatar grid ONLY to someone still wearing an emoji that
    /// the curated set no longer offers. It is the one moment the fact matters:
    /// the grid is open, and the next tap is irreversible.
    static func myProfileAvatarRetired(
        _ lang: LanguageManager.Language, emoji: String
    ) -> String {
        switch lang {
        case .ru: return "\(emoji) — из набора, которого больше нет. Смените — вернуть уже не получится."
        case .en: return "\(emoji) is from a set that no longer exists. Change it and it is gone for good."
        case .de: return "\(emoji) stammt aus einem Set, das es nicht mehr gibt. Wenn Sie wechseln, ist es für immer weg."
        case .es: return "\(emoji) es de un set que ya no existe. Si lo cambias, no habrá vuelta atrás."
        case .fr: return "\(emoji) vient d'un lot qui n'existe plus. Si vous en changez, il est perdu pour de bon."
        case .it: return "\(emoji) viene da un set che non esiste più. Se lo cambi, non torna indietro."
        case .pl: return "\(emoji) pochodzi z zestawu, którego już nie ma. Zmienisz — nie odzyskasz."
        case .id: return "\(emoji) berasal dari set yang sudah tidak ada. Kalau diganti, tidak bisa kembali."
        case .tr: return "\(emoji) artık var olmayan bir setten. Değiştirirsen bir daha geri gelmez."
        case .fil: return "Ang \(emoji) ay mula sa set na wala na. Kapag pinalitan mo, hindi na ito mababalik."
        case .uk: return "\(emoji) — з набору, якого більше немає. Зміните — повернути вже не вийде."
        case .kk: return "\(emoji) — енді жоқ жинақтан. Ауыстырсаңыз, қайтару мүмкін болмайды."
        case .pt: return "\(emoji) é de um conjunto que não existe mais. Se trocar, não dá para voltar."
        }
    }
    static func myProfileRowStats(_ lang: LanguageManager.Language) -> String {
        stats(lang)
    }
    static func myProfileUsernameUnset(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileUsernameUnset", ru: "Задать юзернейм", en: "Set a username")
    }
    static func myProfileAboutUnset(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myProfileAboutUnset", ru: "Рассказать о себе", en: "Say something")
    }
    /// «47 поездок · 2 430 км». `km` arrives grouped for the locale — the
    /// caller owns the separator, this owns the unit and the trip plural.
    static func myProfileStatsSummary(
        _ lang: LanguageManager.Language, trips: Int, distance: String
    ) -> String {
        "\(tripsCount(lang, n: trips)) · \(distance)"
    }

    // MARK: - Username editor (0.6.0, Figma 1833:6714)

    static func usernameTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameTitle", ru: "Юзернейм", en: "Username")
    }
    /// Имя, «о себе» и страна — только локально (`SettingsManager`, комментарий
    /// «All three are LOCAL ONLY»): сервер их не принимает, уникальность не
    /// проверяется. Прежние подсказки обещали, что их видят другие.
    static func usernameHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameHint",
           ru: "Пока хранится только на этом телефоне и другим не видно. Латиница, цифры и «.», «_». 3–20 символов.",
           en: "Stored on this phone only for now — others can't see it. Latin letters, digits, «.» and «_». 3–20 characters.")
    }
    static func usernameFree(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameFree", ru: "Свободно", en: "Available")
    }
    static func usernameTaken(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameTaken", ru: "Уже занято", en: "Already taken")
    }
    static func usernameTooShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameTooShort", ru: "Слишком коротко", en: "Too short")
    }
    static func usernameInvalidChars(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameInvalidChars",
           ru: "Только латиница, цифры, «.» и «_»",
           en: "Latin letters, digits, «.» and «_» only")
    }
    /// Replaces `usernameHint` under the field when the name is taken, so it
    /// has to repeat the ask — the rules line is gone at that moment.
    static func usernameTakenHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameTakenHint",
           ru: "Это имя уже использует другой водитель. Попробуйте другое.",
           en: "Another driver already uses this handle. Try another.")
    }
    /// The lookup failed, not the name — never blame the input here.
    static func usernameCheckFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "usernameCheckFailed",
           ru: "Не удалось проверить — попробуйте ещё раз",
           en: "Couldn't check — try again")
    }

    // MARK: - About editor (0.6.0, Figma 1873:6873)

    /// «О приложении» already owns `about(_:)` — this is the profile bio.
    static func aboutTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "aboutTitle", ru: "О себе", en: "About")
    }
    static func aboutHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "aboutHint",
           ru: "Пока видно только вам. До 140 символов.",
           en: "Only you can see it for now. Up to 140 characters.")
    }

    // MARK: - Country picker (0.6.0, Figma 675:119)

    static func countryTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "countryTitle", ru: "Страна", en: "Country")
    }
    static func countryHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "countryHint",
           ru: "Необязательно. Пока флаг видите только вы.",
           en: "Optional. For now only you can see the flag.")
    }
    static func countrySectionAll(_ lang: LanguageManager.Language) -> String {
        tr(lang, "countrySectionAll", ru: "СТРАНЫ", en: "COUNTRIES")
    }
    static func countryNone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "countryNone", ru: "Не указывать", en: "Not set")
    }
    static func countryWorld(_ lang: LanguageManager.Language) -> String {
        tr(lang, "countryWorld", ru: "Весь мир", en: "Whole world")
    }
    static func countryNeutral(_ lang: LanguageManager.Language) -> String {
        tr(lang, "countryNeutral", ru: "Нейтральный флаг", en: "Neutral flag")
    }

    // MARK: - Levels screen (0.6.0, Figma 888:3848)

    /// The pushed screen behind the LVL pill. «Уровень водителя»
    /// (`rankProgressTitle`) still names the sheet it grew out of; this is the
    /// screen title, plural, because it now lists every rank.
    static func levelsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsTitle", ru: "Уровни", en: "Levels")
    }
    /// Rank position is 1-based over `DriverRank.allCases`, not the enum index.
    static func levelsRankOf(_ lang: LanguageManager.Language, rank: Int, total: Int, level: Int) -> String {
        let rankWord = tr(lang, "levelsRankWord", ru: "Ранг", en: "Rank")
        let levelWord = tr(lang, "levelsLevelWord", ru: "уровень", en: "level")
        return "\(rankWord) \(rank) \(ofWord(lang)) \(total) · \(levelWord) \(level)"
    }
    /// Both halves arrive pre-grouped («6 100»), so the digits are already
    /// localised by the caller's formatter and the frame never varies by language.
    static func levelsXpProgress(_ lang: LanguageManager.Language, current: String, target: String) -> String {
        "\(current) / \(target) XP"
    }
    static func levelsToNextLevel(_ lang: LanguageManager.Language, level: Int) -> String {
        switch lang {
        case .ru: return "до \(level) уровня"
        case .en: return "to level \(level)"
        case .de: return "bis Level \(level)"
        case .es: return "hasta el nivel \(level)"
        case .fr: return "avant le niveau \(level)"
        case .it: return "al livello \(level)"
        case .pl: return "do poziomu \(level)"
        case .id: return "menuju level \(level)"
        case .tr: return "\(level). seviyeye"
        case .fil: return "papuntang level \(level)"
        case .uk: return "до \(level) рівня"
        case .kk: return "\(level)-деңгейге дейін"
        case .pt: return "até o nível \(level)"
        }
    }
    /// `rank` is an already-localised `DriverRank.title(_:)`.
    static func levelsNextRank(_ lang: LanguageManager.Language, rank: String, level: Int) -> String {
        let tail = "\(rank) · \(levelsRankRangePrefix(lang)) \(level)"
        switch lang {
        case .ru: return "Дальше — \(tail)"
        case .en: return "Next — \(tail)"
        case .de: return "Als Nächstes — \(tail)"
        case .es: return "Siguiente — \(tail)"
        case .fr: return "Ensuite — \(tail)"
        case .it: return "Poi — \(tail)"
        case .pl: return "Dalej — \(tail)"
        case .id: return "Berikutnya — \(tail)"
        case .tr: return "Sırada — \(tail)"
        case .fil: return "Susunod — \(tail)"
        case .uk: return "Далі — \(tail)"
        case .kk: return "Келесі — \(tail)"
        case .pt: return "A seguir — \(tail)"
        }
    }

    /// «ур.» / «lv.» — the abbreviated level marker used in rank ranges.
    static func levelsRankRangePrefix(_ lang: LanguageManager.Language) -> String {
        switch lang {
        case .ru: return "ур."
        case .en: return "lv."
        case .de: return "Lv."
        case .es: return "niv."
        case .fr: return "niv."
        case .it: return "liv."
        case .pl: return "poz."
        case .id: return "lvl"
        case .tr: return "sv."
        case .fil: return "lvl"
        case .uk: return "рів."
        case .kk: return "дең."
        case .pt: return "nív."
        }
    }
    static func levelsHowToEarn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsHowToEarn", ru: "Как получать опыт", en: "How to earn XP")
    }
    static func levelsAllRanks(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsAllRanks", ru: "Все ранги", en: "All ranks")
    }
    /// Canon draws this uppercase inside the pill — apply `.textCase(.uppercase)`
    /// at the call site rather than shouting in the catalogue.
    static func levelsCurrentMarker(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsCurrentMarker", ru: "сейчас", en: "now")
    }
    /// `to` is nil for the open-ended top rank («ур. 100+»).
    static func levelsRankRange(_ lang: LanguageManager.Language, from: Int, to: Int?) -> String {
        let prefix = levelsRankRangePrefix(lang)
        guard let to else { return "\(prefix) \(from)+" }
        return "\(prefix) \(from)–\(to)"
    }
    // The four XP rules. Badges carry only digits and symbols, so they read the
    // same in both languages — the `lang` parameter keeps the call sites uniform.
    /// Max level: there is no target left, so the bar's left-hand readout
    /// switches from «6 100 / 6 600 XP» to a plain lifetime total.
    static func levelsXpTotal(_ lang: LanguageManager.Language, xp: String) -> String {
        switch lang {
        case .ru: return "\(xp) XP всего"
        case .en: return "\(xp) XP total"
        case .de: return "\(xp) XP insgesamt"
        case .es: return "\(xp) XP en total"
        case .fr: return "\(xp) XP au total"
        case .it: return "\(xp) XP in totale"
        case .pl: return "\(xp) XP łącznie"
        case .id: return "\(xp) XP total"
        case .tr: return "toplam \(xp) XP"
        case .fil: return "\(xp) XP sa kabuuan"
        case .uk: return "\(xp) XP усього"
        case .kk: return "барлығы \(xp) XP"
        case .pt: return "\(xp) XP no total"
        }
    }
    static func levelsMaxLevel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsMaxLevel", ru: "максимум", en: "max level")
    }
    /// Replaces the «дальше — …» pill once there is no next rank to name.
    static func levelsFinalRank(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsFinalRank",
           ru: "Последний ранг — дальше только километры",
           en: "Final rank — from here it is just kilometres")
    }
    static func levelsRuleKmBadge(_ lang: LanguageManager.Language) -> String {
        "1 XP"
    }
    static func levelsRuleKm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsRuleKm", ru: "за каждый километр", en: "per kilometre")
    }
    static func levelsRuleFirstBadge(_ lang: LanguageManager.Language) -> String {
        "+20"
    }
    static func levelsRuleFirst(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsRuleFirst",
           ru: "за первую поездку дня",
           en: "for the first trip of the day")
    }
    static func levelsRuleRegionBadge(_ lang: LanguageManager.Language) -> String {
        "+50"
    }
    static func levelsRuleRegion(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsRuleRegion",
           ru: "за новый регион — и ещё +50% к километрам",
           en: "for a new region — plus 50% more on the distance XP")
    }
    /// Multiplication sign, not the letter x — canon sets it as ×2.
    static func levelsRuleLongBadge(_ lang: LanguageManager.Language) -> String {
        "×2"
    }
    static func levelsRuleLong(_ lang: LanguageManager.Language) -> String {
        tr(lang, "levelsRuleLong", ru: "за поездки от 200 км", en: "for trips over 200 km")
    }

    // MARK: - Settings sheet (0.6.0, Figma 580:232 / hints 1741:129)

    /// Canon's «Добавление в попутчики» toggle — who may tag you on their trip.
    ///
    /// UNUSED since the settings restructure: the row it labelled was the same
    /// server field as the one in `NotificationPreferencesView` (Входящие → ⚙),
    /// and the «Уведомления» master directly above it already served the
    /// impulse it answered. Kept as catalogue — the categories screen can take
    /// this wording — not because anything calls it today.
    static func settingsCompanionAdds(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsCompanionAdds",
           ru: "Добавление в попутчики",
           en: "Adding you as a companion")
    }
    /// Canon shortens the link subtitles; `bugsAndIdeas` / `telegramChannelSub`
    /// keep their longer wording where they already ship (About screen).
    static func settingsWriteToAuthorSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsWriteToAuthorSub", ru: "отзывы и идеи", en: "feedback and ideas")
    }
    static func settingsTelegramSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsTelegramSub", ru: "дневник разработки", en: "development diary")
    }
    /// Header of the «?» popover. Deliberately not a question mark — the button
    /// already is one.
    static func settingsHintTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsHintTitle", ru: "Что это", en: "What this is")
    }
    /// Hint bodies explain the consequence of the switch, not its label — the
    /// label is right above them and repeating it teaches nothing.
    static func settingsHintPublicProfile(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsHintPublicProfile",
           ru: "Другие смогут открыть вашу страницу и увидеть поездки, которые вы сделали публичными. Приватные поездки не видит никто.",
           en: "Other drivers can open your page and see the trips you made public. Nobody sees your private trips.")
    }
    /// Выключатель гасит пять категорий (`NotificationSwitches`), а запись шлёт
    /// свои локальные уведомления (черновик, автостарт, завершение) —
    /// «записи это не касается, она идёт без уведомлений» было неправдой.
    static func settingsHintNotifications(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsHintNotifications",
           ru: "Реакции, комментарии, подписки, попутчики и итоги недели. Уведомления о записи поездки этим не выключаются.",
           en: "Reactions, comments, follows, companions and the weekly recap. Trip-recording alerts aren't affected.")
    }
    static func settingsHintCompanionAdds(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsHintCompanionAdds",
           ru: "Кто угодно сможет отметить вас попутчиком в своей поездке. Вы всегда подтверждаете приглашение сами.",
           en: "Anyone can tag you as a companion on their trip. You always confirm the invite yourself.")
    }

    // MARK: - Unit / language / theme pickers (0.6.0, Figma 1685:119 / 176 / 233)

    /// Footnotes under each picker list: what actually changes on pick.
    static func unitsPickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "unitsPickerFootnote",
           ru: "Дистанция и скорость, статистика и расстояния.",
           en: "Distance and speed, stats and ranges.")
    }
    static func languagePickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "languagePickerFootnote",
           ru: "Интерфейс перезагрузится на выбранном языке.",
           en: "The interface reloads in the chosen language.")
    }
    static func themePickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "themePickerFootnote",
           ru: "Системная следует настройкам iPhone.",
           en: "System follows your iPhone setting.")
    }

    /// What VoiceOver reads over a placeholder standing in for content that
    /// has not arrived — see `ProfileHistorySkeleton`.
    static func loadingTrips(_ lang: LanguageManager.Language) -> String {
        tr(lang, "loadingTrips", ru: "Загружаем поездки", en: "Loading trips")
    }

    /// Spoken for a skeleton block. The grey shapes mean nothing to a screen
    /// reader, and a dozen unlabelled rectangles are worse than one sentence.
    static func loadingGeneric(_ lang: LanguageManager.Language) -> String {
        tr(lang, "loadingGeneric", ru: "Загружаем", en: "Loading")
    }

    static func avgSpeedPickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "avgSpeedPickerFootnote",
           ru: "Общая делит расстояние на всё время поездки, вместе со стоянками. В движении считает только то время, когда вы ехали.",
           en: "Overall divides the distance by the whole trip, stops included. Moving counts only the time you were driving.")
    }

    // MARK: - Statistics screen (0.6.0, Figma 580:316 / 580:416 / 1821:119 / 1827:119)

    static func statsYearAgoToday(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsYearAgoToday", ru: "ГОД НАЗАД В ЭТОТ ДЕНЬ", en: "A YEAR AGO TODAY")
    }
    /// The range segment reuses the app-wide period words — a second copy would
    /// drift the moment one of them is retranslated.
    static func statsRangeYear(_ lang: LanguageManager.Language) -> String {
        year(lang)
    }
    static func statsRangeAll(_ lang: LanguageManager.Language) -> String {
        total(lang)
    }
    /// «Больше, чем месяцем раньше — 610 км» / «Меньше, чем годом раньше —
    /// 4 210 км» — строка под итогом статистики (0.9.1, вариант B).
    ///
    /// Сравнение с СОСЕДНИМ периодом, а не с тем же месяцем год назад: фраза
    /// отвечает на «как прошёл месяц», и человек сравнивает его с прошлым, а
    /// не с прошлогодним октябрём. Месяц по имени не называется нарочно —
    /// «чем в сентябре» требует предложного падежа в русском, украинском,
    /// польском и казахском, а склонять названия месяцев ICU не умеет. Текущий
    /// итог стоит строкой выше крупно и сюда не повторяется.
    /// - Parameter previous: расстояние прошлого периода вместе с единицей,
    ///   из `Measure`.
    static func statsVsPrevious(
        _ lang: LanguageManager.Language, more: Bool, year: Bool, previous: String
    ) -> String {
        switch lang {
        case .ru:
            return "\(more ? "Больше" : "Меньше"), чем \(year ? "годом" : "месяцем") раньше — \(previous)"
        case .en:
            return "\(more ? "More" : "Less") than the \(year ? "year" : "month") before — \(previous)"
        case .de:
            return "\(more ? "Mehr" : "Weniger") als \(year ? "im Vorjahr" : "im Vormonat") — \(previous)"
        case .es:
            return "\(more ? "Más" : "Menos") que \(year ? "el año anterior" : "el mes anterior") — \(previous)"
        case .fr:
            return "\(more ? "Plus" : "Moins") que \(year ? "l’année précédente" : "le mois précédent") — \(previous)"
        case .it:
            return "\(more ? "Più" : "Meno") \(year ? "dell’anno precedente" : "del mese precedente") — \(previous)"
        case .pl:
            return "\(more ? "Więcej" : "Mniej") niż \(year ? "rok wcześniej" : "miesiąc wcześniej") — \(previous)"
        case .id:
            return "\(more ? "Lebih banyak" : "Lebih sedikit") dari \(year ? "tahun sebelumnya" : "bulan sebelumnya") — \(previous)"
        case .tr:
            return "\(year ? "Önceki yıldan" : "Önceki aydan") \(more ? "fazla" : "az") — \(previous)"
        case .fil:
            return "\(more ? "Mas marami" : "Mas kaunti") kaysa \(year ? "noong nakaraang taon" : "noong nakaraang buwan") — \(previous)"
        case .uk:
            return "\(more ? "Більше" : "Менше"), ніж \(year ? "роком" : "місяцем") раніше — \(previous)"
        case .kk:
            return "\(year ? "Алдыңғы жылдан" : "Алдыңғы айдан") \(more ? "көп" : "аз") — \(previous)"
        case .pt:
            return "\(more ? "Mais" : "Menos") \(year ? "do que no ano anterior" : "do que no mês anterior") — \(previous)"
        }
    }
    static func statsNewPlaces(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsNewPlaces", ru: "Новые места", en: "New places")
    }
    /// «За июнь: +2 новые дороги · первый раз в Каргополе». The second half is
    /// dropped whole — separator included — when there is no first-time place.
    /// `firstPlace` arrives in the prepositional case from the caller.
    static func statsNewPlacesLine(
        _ lang: LanguageManager.Language, period: String, roads: Int, firstPlace: String?
    ) -> String {
        let noun: String
        switch lang {
        case .ru: noun = plural(lang, roads, one: "новая дорога", few: "новые дороги", many: "новых дорог")
        case .en: noun = plural(lang, roads, one: "new road", many: "new roads")
        case .de: noun = plural(lang, roads, one: "neue Straße", many: "neue Straßen")
        case .es: noun = plural(lang, roads, one: "carretera nueva", many: "carreteras nuevas")
        case .fr: noun = plural(lang, roads, one: "route nouvelle", many: "routes nouvelles")
        case .it: noun = plural(lang, roads, one: "strada nuova", many: "strade nuove")
        case .pl: noun = plural(lang, roads, one: "nowa droga", few: "nowe drogi", many: "nowych dróg")
        case .id: noun = "jalan baru"
        case .tr: noun = "yeni yol"
        case .fil: noun = plural(lang, roads, one: "bagong kalsada", many: "bagong kalsada")
        case .uk: noun = plural(lang, roads, one: "нова дорога", few: "нові дороги", many: "нових доріг")
        case .kk: noun = "жаңа жол"
        case .pt: noun = plural(lang, roads, one: "estrada nova", many: "estradas novas")
        }
        let head: String
        switch lang {
        case .ru: head = "За \(period): +\(roads) \(noun)"
        case .en: head = "In \(period): +\(roads) \(noun)"
        case .de: head = "In \(period): +\(roads) \(noun)"
        case .es: head = "En \(period): +\(roads) \(noun)"
        case .fr: head = "Sur \(period) : +\(roads) \(noun)"
        case .it: head = "In \(period): +\(roads) \(noun)"
        case .pl: head = "W okresie \(period): +\(roads) \(noun)"
        case .id: head = "Dalam \(period): +\(roads) \(noun)"
        case .tr: head = "\(period) içinde: +\(roads) \(noun)"
        case .fil: head = "Sa \(period): +\(roads) \(noun)"
        case .uk: head = "За \(period): +\(roads) \(noun)"
        case .kk: head = "\(period) ішінде: +\(roads) \(noun)"
        case .pt: head = "Em \(period): +\(roads) \(noun)"
        }
        guard let firstPlace else { return head }
        switch lang {
        case .ru: return "\(head) · первый раз в \(firstPlace)"
        case .en: return "\(head) · first time in \(firstPlace)"
        case .de: return "\(head) · zum ersten Mal in \(firstPlace)"
        case .es: return "\(head) · por primera vez en \(firstPlace)"
        case .fr: return "\(head) · pour la première fois à \(firstPlace)"
        case .it: return "\(head) · per la prima volta a \(firstPlace)"
        case .pl: return "\(head) · pierwszy raz w \(firstPlace)"
        case .id: return "\(head) · pertama kali di \(firstPlace)"
        case .tr: return "\(head) · ilk kez \(firstPlace)"
        case .fil: return "\(head) · unang beses sa \(firstPlace)"
        case .uk: return "\(head) · уперше в \(firstPlace)"
        case .kk: return "\(head) · алғаш рет \(firstPlace)"
        case .pt: return "\(head) · pela primeira vez em \(firstPlace)"
        }
    }
    static func statsRecordLongest(_ lang: LanguageManager.Language) -> String {
        recordLongest(lang)
    }
    /// «Лучший день по км» / «Лучший день по милям» — строка рекордов, под
    /// которой стоит уже переведённое число.
    static func statsRecordBestDay(_ lang: LanguageManager.Language, unit: DistanceUnit) -> String {
        let u = unitDistanceShort(lang, unit: unit, value: 100, fractionDigits: 0)
        switch lang {
        case .ru: return unit == .miles ? "Лучший день по милям" : "Лучший день по км"
        case .en: return "Best day by \(u)"
        case .de: return "Bester Tag nach \(u)"
        case .es: return "Mejor día por \(u)"
        case .fr: return "Meilleure journée en \(u)"
        case .it: return "Giornata migliore per \(u)"
        case .pl: return "Najlepszy dzień pod względem \(u)"
        case .pt: return "Melhor dia em \(u)"
        case .id: return "Hari terbaik menurut \(u)"
        case .tr: return "\(capitalizedFirst(u, lang)) olarak en iyi gün"
        case .fil: return "Pinakamagandang araw sa \(u)"
        case .uk: return unit == .miles ? "Найкращий день за милями" : "Найкращий день за км"
        case .kk: return "\(capitalizedFirst(u, lang)) бойынша ең жақсы күн"
        }
    }

    /// Первая буква заглавной ПО ПРАВИЛАМ ЯЗЫКА.
    ///
    /// Не `String.capitalized` и не голое `uppercased()`: турецкая «i» в
    /// верхнем регистре пишется «İ», и безъязыкий вызов испортил бы её ровно
    /// там, где эта функция и нужна — единица стоит первым словом в турецком
    /// и в казахском.
    private static func capitalizedFirst(
        _ s: String, _ lang: LanguageManager.Language
    ) -> String {
        guard let first = s.first else { return s }
        return String(first).uppercased(with: lang.locale) + s.dropFirst()
    }
    /// Подпись к рекорду «дольше всего за рулём»: сам рекорд — часы, и надо
    /// сказать, за какой отрезок они набраны.
    static func recordLongestDaySubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "recordLongestDaySubtitle", ru: "За один день", en: "In a single day")
    }
    static func statsRecordMostPhotos(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsRecordMostPhotos", ru: "Больше всего фото", en: "Most photos")
    }
    static func statsRecordChampionRoad(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsRecordChampionRoad", ru: "Дорога-чемпион", en: "Champion road")
    }
    static func statsRecordFarthest(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statsRecordFarthest", ru: "Самая дальняя точка", en: "Farthest point")
    }
    /// Hall-of-Fame values carry their unit inside the number («14 фото»,
    /// «47 раз»), so the row's right column stays a single styled string.
    /// «Фото» is indeclinable in Russian — the digit does all the work.
    static func photosCount(_ lang: LanguageManager.Language, n: Int) -> String {
        "\(n) \(nounPhotos(lang, n))"
    }
    static func timesCount(_ lang: LanguageManager.Language, n: Int) -> String {
        "\(n) \(nounTimes(lang, n))"
    }
    /// Footer plaque. `date` arrives already declined («марта 2024»).
    static func statsWithTripTrackSince(
        _ lang: LanguageManager.Language, date: String
    ) -> String {
        switch lang {
        case .ru: return "С TripTrack с \(date)"
        case .en: return "With TripTrack since \(date)"
        case .de: return "Mit TripTrack seit \(date)"
        case .es: return "Con TripTrack desde \(date)"
        case .fr: return "Avec TripTrack depuis \(date)"
        case .it: return "Con TripTrack dal \(date)"
        case .pl: return "Z TripTrack od \(date)"
        case .id: return "Bersama TripTrack sejak \(date)"
        case .tr: return "\(date) tarihinden beri TripTrack ile"
        case .fil: return "Kasama ang TripTrack mula \(date)"
        case .uk: return "З TripTrack від \(date)"
        case .kk: return "\(date) бастап TripTrack-пен бірге"
        case .pt: return "Com o TripTrack desde \(date)"
        }
    }
    /// «2 430 км воспоминаний · фото и заметки в 29 поездках» — the second
    /// clause needs the prepositional case, which no existing plural helper
    /// produces (they are all genitive).
    static func statsMemoriesLine(
        _ lang: LanguageManager.Language, distance: String, trips: Int
    ) -> String {
        let head = distance
        switch lang {
        case .ru:
            let noun = plural(lang, trips, one: "поездке", few: "поездках", many: "поездках")
            return "\(head) воспоминаний · фото и заметки в \(trips) \(noun)"
        case .en:
            return "\(head) of memories · photos and notes in \(tripsCount(lang, n: trips))"
        case .de:
            return "\(head) Erinnerungen · Fotos und Notizen in \(tripsCount(lang, n: trips))"
        case .es:
            return "\(head) de recuerdos · fotos y notas en \(tripsCount(lang, n: trips))"
        case .fr:
            return "\(head) de souvenirs · photos et notes dans \(tripsCount(lang, n: trips))"
        case .it:
            return "\(head) di ricordi · foto e note in \(tripsCount(lang, n: trips))"
        case .pl:
            return "\(head) wspomnień · zdjęcia i notatki w \(tripsCount(lang, n: trips))"
        case .id:
            return "\(head) kenangan · foto dan catatan di \(tripsCount(lang, n: trips))"
        case .tr:
            return "\(head) anı · \(tripsCount(lang, n: trips)) içinde fotoğraf ve not"
        case .fil:
            return "\(head) ng alaala · mga larawan at tala sa \(tripsCount(lang, n: trips))"
        case .uk:
            let noun = plural(lang, trips, one: "поїздці", few: "поїздках", many: "поїздках")
            return "\(head) спогадів · фото та нотатки у \(trips) \(noun)"
        case .kk:
            return "\(head) естелік · \(tripsCount(lang, n: trips)) ішінде фото мен жазба"
        case .pt:
            return "\(head) de memórias · fotos e notas em \(tripsCount(lang, n: trips))"
        }
    }

    // MARK: - Public-profile preview (0.6.0, Figma 580:438 / 1716:119)

    /// Canon's second line (580:438) — what this screen IS, said every time.
    /// The card's first line names the screen; this one names its limits, and
    /// it is true of every account, not just the ones mid-sync.
    static func previewBannerSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "previewBannerSubtitle",
           ru: "Превью · подписки и реакции недоступны",
           en: "Preview · following and reactions are unavailable")
    }
    /// Names the fields the server does not have yet, so a preview that shows
    /// them is not silently claiming other people can see them.
    static func previewBannerBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "previewBannerBody",
           ru: "Юзернейм и флаг пока хранятся только на телефоне — другие их не увидят.",
           en: "Your handle and flag live on this device only — nobody else can see them yet.")
    }
    /// Stands where the follow button would be on someone else's profile.
    static func previewThisIsYou(_ lang: LanguageManager.Language) -> String {
        tr(lang, "previewThisIsYou", ru: "Это вы", en: "This is you")
    }

    // MARK: - Lifted from views in 0.6.1
    //
    // These were inline `lang == .ru ? … : …` ternaries scattered across
    // screens — invisible to the translation tables and therefore stuck in
    // English on a German phone. Same copy, now in one place.

    static func vehicleTypeCar(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTypeCar", ru: "Авто", en: "Car")
    }
    static func vehicleTypeMoto(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTypeMoto", ru: "Мото", en: "Moto")
    }
    static func vehicleTypeMoped(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTypeMoped", ru: "Мопед", en: "Moped")
    }
    static func vehicleTypeBike(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleTypeBike", ru: "Вело", en: "Bike")
    }
    static func contentFilterContainsInappropriateLanguage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "contentFilterContainsInappropriateLanguage",
           ru: "Содержит недопустимые выражения",
           en: "Contains inappropriate language")
    }
    /// Код проверяет букву (`ContentFilter`), не слово — ru расходился с en.
    static func contentFilterMustContainAt(_ lang: LanguageManager.Language) -> String {
        tr(lang, "contentFilterMustContainAt",
           ru: "Нужна хотя бы одна буква",
           en: "Must contain at least one letter")
    }
    static func contentFilterTooManyRepeated(_ lang: LanguageManager.Language) -> String {
        tr(lang, "contentFilterTooManyRepeated",
           ru: "Слишком много повторов одного символа",
           en: "Too many repeated characters")
    }
    static func contentFilterTooManySymbols(_ lang: LanguageManager.Language) -> String {
        tr(lang, "contentFilterTooManySymbols",
           ru: "Слишком много знаков подряд",
           en: "Too many symbols in a row")
    }
    static func contentFilterMixingLatinAnd(_ lang: LanguageManager.Language) -> String {
        tr(lang, "contentFilterMixingLatinAnd",
           ru: "Латиница и кириллица в одном слове недопустимы",
           en: "Mixing Latin and Cyrillic in one word isn't allowed")
    }
    static func relativeTripDateJustNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "relativeTripDateJustNow", ru: "только что", en: "just now")
    }
    static func feedViewModelThisMonth(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedViewModelThisMonth", ru: "Этот месяц", en: "This month")
    }
    static func feedViewModelLastMonth(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedViewModelLastMonth", ru: "Прошлый месяц", en: "Last month")
    }
    static func badgeDetailHiddenAchievement(_ lang: LanguageManager.Language) -> String {
        tr(lang, "badgeDetailHiddenAchievement", ru: "Скрытое достижение", en: "Hidden achievement")
    }
    static func badgeDetailLocked(_ lang: LanguageManager.Language) -> String {
        tr(lang, "badgeDetailLocked", ru: "Не получено", en: "Locked")
    }
    static func fullscreenMapClearPlayback(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fullscreenMapClearPlayback", ru: "Убрать воспроизведение", en: "Clear playback")
    }
    static func fullscreenMapZoomIn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fullscreenMapZoomIn", ru: "Приблизить", en: "Zoom in")
    }
    static func fullscreenMapZoomOut(_ lang: LanguageManager.Language) -> String {
        tr(lang, "fullscreenMapZoomOut", ru: "Отдалить", en: "Zoom out")
    }
    static func feedLoadingFeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedLoadingFeed", ru: "Загружаем ленту…", en: "Loading feed…")
    }
    static func feedServerUnreachable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedServerUnreachable", ru: "Нет связи с сервером", en: "Server unreachable")
    }
    static func feedSyncIncomplete(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedSyncIncomplete", ru: "Не всё синхронизировано", en: "Sync incomplete")
    }
    static func feedTryADifferent(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedTryADifferent",
           ru: "Попробуйте сменить сеть или подождите — мы повторим автоматически.",
           en: "Try a different network or wait — we'll retry automatically.")
    }
    /// Автоповтор ограничен (`SyncQueue.maxRetries` = 5), дальше только руками.
    static func feedAFewItems(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedAFewItems",
           ru: "Несколько операций не загрузились на сервер. Мы попробуем ещё несколько раз — или нажмите «Повторить» в настройках синхронизации.",
           en: "A few items didn't upload. We'll try a few more times — or tap Retry in sync settings.")
    }
    static func feedOfflineTripsAre(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedOfflineTripsAre",
           ru: "Нет сети · поездки сохраняются локально",
           en: "Offline · trips are saved on your phone")
    }
    static func feedCouldnTLoad(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedCouldnTLoad", ru: "Не удалось загрузить ленту", en: "Couldn't load feed")
    }
    static func feedCheckYourInternet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedCheckYourInternet",
           ru: "Проверьте подключение к интернету и попробуйте ещё раз.",
           en: "Check your internet connection and try again.")
    }
    static func feedPublishOneOf(_ lang: LanguageManager.Language) -> String {
        tr(lang, "feedPublishOneOf",
           ru: "Опубликовать свою поездку",
           en: "Publish one of your trips")
    }
    static func socialFeedNoReactionsYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "socialFeedNoReactionsYet", ru: "Пока нет реакций", en: "No reactions yet")
    }
    static func socialFeedReact(_ lang: LanguageManager.Language) -> String {
        tr(lang, "socialFeedReact", ru: "Реакция", en: "React")
    }
    static func myMapAvg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myMapAvg", ru: "ср.", en: "avg")
    }
    static func myMapMax(_ lang: LanguageManager.Language) -> String {
        tr(lang, "myMapMax", ru: "макс.", en: "max")
    }
    static func notificationPreferencesWhenSomeoneReacts(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesWhenSomeoneReacts",
           ru: "Когда кто-то отреагирует на вашу публичную поездку",
           en: "When someone reacts to your public trip")
    }
    static func notificationPreferencesWhenSomeoneFollows(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesWhenSomeoneFollows",
           ru: "Когда кто-то подписывается на ваш профиль",
           en: "When someone follows your profile")
    }
    static func notificationPreferencesComments(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesComments", ru: "Комментарии", en: "Comments")
    }
    static func notificationPreferencesWhenSomeoneComments(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesWhenSomeoneComments",
           ru: "Когда кто-то комментирует вашу публичную поездку",
           en: "When someone comments on your public trip")
    }
    static func notificationPreferencesWeeklyRecap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesWeeklyRecap", ru: "Итоги недели", en: "Weekly recap")
    }
    static func notificationPreferencesEveryMondayHow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesEveryMondayHow",
           ru: "Каждый понедельник — сколько вы проехали за прошлую неделю",
           en: "Every Monday — how much you drove last week")
    }
    static func notificationPreferencesWhatToNotify(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesWhatToNotify",
           ru: "Что вас уведомлять",
           en: "What to notify you about")
    }
    static func notificationPreferencesPickWhatYou(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesPickWhatYou",
           ru: "Здесь вы выбираете, о чём приходит уведомление — и в push'ах, и в ленте уведомлений внутри приложения. Системные настройки iOS остаются под вашим контролем отдельно.",
           en: "Pick what you want to hear about — both in push notifications and in the in-app inbox. System-level iOS notification settings remain separate.")
    }
    static func notificationPreferencesNotificationsYouTurn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationPreferencesNotificationsYouTurn",
           ru: "Уведомления, которые вы выключите, не будут приходить ни на телефон, ни в приложение. Включить обратно можно в любой момент.",
           en: "Notifications you turn off won't reach your phone OR the in-app inbox. You can turn them back on any time.")
    }
    static func notificationsInboxFollowing(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationsInboxFollowing", ru: "Подписан", en: "Following")
    }
    static func notificationsInboxSomeone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationsInboxSomeone", ru: "Кто-то", en: "Someone")
    }
    static func notificationsInboxNothingYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationsInboxNothingYet", ru: "Здесь пока пусто", en: "Nothing yet")
    }
    static func notificationsInboxWhenSomeoneReacts(_ lang: LanguageManager.Language) -> String {
        tr(lang, "notificationsInboxWhenSomeoneReacts",
           ru: "Когда кто-то отреагирует на вашу поездку или подпишется — увидите здесь.",
           en: "When someone reacts to your trip or follows you, it'll show up here.")
    }
    static func nameEditorEGAlex(_ lang: LanguageManager.Language) -> String {
        tr(lang, "nameEditorEGAlex", ru: "Например, Иван", en: "e.g., Alex")
    }
    static func profileYourTripsWill(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileYourTripsWill",
           ru: "Здесь появятся ваши поездки",
           en: "Your trips will show up here")
    }
    /// Только при включённой автозаписи. По умолчанию она выключена, и новичок
    /// видел обещание, которое приложение не выполнит, пока он не зайдёт в
    /// настройки гаража; для него — `profileRecordingStartsByButton`.
    static func profileRecordingStartsBy(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileRecordingStartsBy",
           ru: "Запись начнётся автоматически, когда вы поедете. Аккаунт не нужен.",
           en: "Recording starts by itself once you drive. No account needed.")
    }
    static func profileRecordingStartsByButton(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileRecordingStartsByButton",
           ru: "Начните запись кнопкой ниже. Автозапись включается на карточке машины в гараже. Аккаунт не нужен.",
           en: "Start recording with the button below. Auto-record is turned on from a car’s card in your garage. No account needed.")
    }
    static func profileRecordYourFirst(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileRecordYourFirst",
           ru: "Запишите первую поездку",
           en: "Record your first trip")
    }
    /// Что новичок увидит после первой поездки — словами самого экрана.
    /// Было «километры, серии и бейджи»: «бейджи» нигде больше в приложении
    /// нет (раздел зовётся «Достижения»), «серии» новичку на этом экране не
    /// показаны вовсе, а «километры» врали на телефоне с милями.
    static func profileYourKilometersStreaks(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileYourKilometersStreaks",
           ru: "Здесь будут ваши поездки, пробег и достижения.",
           en: "Your trips, distance and achievements will appear here.")
    }
    static func syncStatusMarkerOff(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusMarkerOff", ru: "Выкл.", en: "Off")
    }
    static func syncStatusMarkerSynced(_ lang: LanguageManager.Language) -> String {
        tr(lang, "syncStatusMarkerSynced", ru: "Готово", en: "Synced")
    }
    static func roadCollectionRoads(_ lang: LanguageManager.Language) -> String {
        tr(lang, "roadCollectionRoads", ru: "дорог", en: "roads")
    }
    static func roadCollectionMastered(_ lang: LanguageManager.Language) -> String {
        tr(lang, "roadCollectionMastered", ru: "освоено", en: "mastered")
    }
    static func roadCollectionRecordATrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "roadCollectionRecordATrip",
           ru: "Запишите поездку, чтобы открыть дорогу",
           en: "Record a trip to discover a road")
    }
    static func roadCollectionRoadCollection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "roadCollectionRoadCollection", ru: "Коллекция дорог", en: "Road Collection")
    }
    static func blockedListYouHavenT(_ lang: LanguageManager.Language) -> String {
        tr(lang, "blockedListYouHavenT",
           ru: "Вы никого не блокировали",
           en: "You haven't blocked anyone")
    }
    static func blockedListUser(_ lang: LanguageManager.Language) -> String {
        tr(lang, "blockedListUser", ru: "Пользователь", en: "User")
    }
    static func discoverSearchByName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discoverSearchByName", ru: "Поиск по имени", en: "Search by name")
    }
    static func discoverNoSuggestionsYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discoverNoSuggestionsYet",
           ru: "Пока некого рекомендовать",
           en: "No suggestions yet")
    }
    static func discoverWhenNewDrivers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discoverWhenNewDrivers",
           ru: "Когда в приложении появятся новые водители — увидите их здесь.",
           en: "When new drivers join, they'll show up here.")
    }
    static func discoverResults(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discoverResults", ru: "Результаты", en: "Results")
    }
    static func discoverNoUsersFound(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discoverNoUsersFound", ru: "Никого не нашли", en: "No users found")
    }
    static func discoverTryADifferent(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discoverTryADifferent",
           ru: "Попробуйте другое имя или проверьте раскладку.",
           en: "Try a different name or check your spelling.")
    }
    static func discoverFollow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "discoverFollow", ru: "Подписаться", en: "Follow")
    }
    static func followListFollowers(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followListFollowers", ru: "Подписчики", en: "Followers")
    }
    static func followListNoFollowersYet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followListNoFollowersYet", ru: "Пока никто не подписался", en: "No followers yet")
    }
    static func followListNotFollowingAnyone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followListNotFollowingAnyone",
           ru: "Пока ни на кого не подписаны",
           en: "Not following anyone yet")
    }
    static func followListCouldnTLoad(_ lang: LanguageManager.Language) -> String {
        tr(lang, "followListCouldnTLoad",
           ru: "Не удалось загрузить список",
           en: "Couldn't load list")
    }
    static func publicProfileDriver(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicProfileDriver", ru: "Водитель", en: "Driver")
    }
    /// Ноль поездок у активного аккаунта сервер отдаёт, когда владелец скрыл
    /// счётчики (`visibility.counters`), а не когда поездки приватны: те входят
    /// в `tripCount`. Строка может стоять и над лентой его публичных поездок.
    static func publicProfileHiddenRoadsThis(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicProfileHiddenRoadsThis",
           ru: "Водитель скрыл счётчики профиля",
           en: "This driver hides their profile counters")
    }
    static func publicProfileNoPublicTrips(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicProfileNoPublicTrips",
           ru: "Пока нет публичных поездок",
           en: "No public trips yet")
    }
    static func publicProfileCouldnTLoad(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicProfileCouldnTLoad",
           ru: "Не удалось загрузить профиль",
           en: "Couldn't load profile")
    }
    static func reactionsListCouldnTLoad(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reactionsListCouldnTLoad", ru: "Не удалось загрузить", en: "Couldn't load")
    }
    /// «Потяните вниз» было тупиком: заглушка ошибки не прокручивается,
    /// `.refreshable` висит только на списке (`ReactionsListSheet`).
    static func reactionsListCheckYourConnection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reactionsListCheckYourConnection",
           ru: "Проверьте соединение и откройте список заново.",
           en: "Check your connection and open the list again.")
    }
    static func reactionsListBeTheFirst(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reactionsListBeTheFirst",
           ru: "Будьте первым — реакции появятся здесь.",
           en: "Be the first — reactions show up here.")
    }
    static func reportWeReviewReports(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportWeReviewReports",
           ru: "Мы рассматриваем жалобы на недопустимый контент в течение 24 часов и можем удалить контент или заблокировать пользователя-нарушителя.",
           en: "We review reports of objectionable content within 24 hours and may remove content or suspend offending accounts.")
    }
    static func reportAdditionalDetailsOptional(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportAdditionalDetailsOptional",
           ru: "Комментарий (необязательно)",
           en: "Additional details (optional)")
    }
    static func reportSubmit(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportSubmit", ru: "Отправить", en: "Submit")
    }
    static func reportReportSent(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReportSent", ru: "Жалоба отправлена", en: "Report sent")
    }
    static func reportThankYouWe(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportThankYouWe",
           ru: "Спасибо. Мы рассмотрим её в ближайшие 24 часа.",
           en: "Thank you. We'll review it within 24 hours.")
    }
    static func sharePosterPoster(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sharePosterPoster", ru: "Постер", en: "Poster")
    }
    static func sharePosterStory(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sharePosterStory", ru: "Сторис 9:16", en: "Story 9:16")
    }
    static func sharePosterStickerPng(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sharePosterStickerPng", ru: "Стикер PNG", en: "Sticker PNG")
    }
    static func sharePosterPhoto(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sharePosterPhoto", ru: "Фото-фон", en: "Photo")
    }
    static func sharePosterMinimal(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sharePosterMinimal", ru: "Минимал", en: "Minimal")
    }
    static func sharedTripLinkCopied(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sharedTripLinkCopied", ru: "Скопировано", en: "Copied")
    }
    static func sharedTripLinkCopy(_ lang: LanguageManager.Language) -> String {
        tr(lang, "sharedTripLinkCopy", ru: "Скопировать", en: "Copy")
    }
    static func storyShareSaved(_ lang: LanguageManager.Language) -> String {
        tr(lang, "storyShareSaved", ru: "Сохранено", en: "Saved")
    }
    static func tripDetailMakeTripPrivate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripDetailMakeTripPrivate",
           ru: "Сделать поездку приватной?",
           en: "Make trip private?")
    }
    static func tripDetailThisTripWill(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripDetailThisTripWill",
           ru: "Поездка пропадёт из общей ленты и из профилей других пользователей. Её увидите только вы.\n\nРеакции и комментарии не сохранятся, если вы потом снова сделаете её публичной.",
           en: "This trip will disappear from the social feed and from other users' profiles. Only you will see it.\n\nReactions and comments won't be preserved if you make it public again later.")
    }
    static func tripDetailMyTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripDetailMyTrip", ru: "Моя поездка", en: "My trip")
    }
    /// «Поездки с фото получают больше реакций» — утверждение без данных.
    static func tripDetailYourFirstPublic(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripDetailYourFirstPublic",
           ru: "Первая публичная поездка!",
           en: "Your first public trip!")
    }
    static func unitGallonsShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "unitGallonsShort", ru: "гал", en: "gal")
    }
    static func unitLitresShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "unitLitresShort", ru: "л", en: "L")
    }
    /// Киловатт-час, сокращённо. Составляется в подпись расхода
    /// («кВт·ч/100 км») и стоит у числа энергии на экране поездки.
    ///
    /// Переводится, хотя выглядит символом: латиницей его пишет не весь мир —
    /// у казахского «сағ» вместо «ч», у украинского «год».
    static func unitKWhShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "unitKWhShort", ru: "кВт·ч", en: "kWh")
    }
    static func tripEditAPublicTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripEditAPublicTrip",
           ru: "Публичную поездку видят другие пользователи в общей ленте. Вернуть её в приватные можно в любой момент.",
           en: "A public trip is visible to other people in the shared feed. You can make it private again at any time.")
    }

    /// «сек» / «sec» — the tail of a sub-minute duration.
    static func secondsUnitShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "secondsUnitShort", ru: "сек", en: "sec")
    }

    /// The narrow-column duration glues the unit to the number («1ч 19м»), so
    /// it needs shorter units than `hoursUnitShort` — see `SocialFeedTrip`.
    static func hoursUnitCompact(_ lang: LanguageManager.Language) -> String {
        tr(lang, "hoursUnitCompact", ru: "ч", en: "h")
    }
    static func minutesUnitCompact(_ lang: LanguageManager.Language) -> String {
        tr(lang, "minutesUnitCompact", ru: "м", en: "m")
    }

    static func contentFilterTooLong(_ lang: LanguageManager.Language, max: Int) -> String {
        switch lang {
        case .ru: return "Слишком длинный текст (максимум \(max))"
        case .en: return "Too long (max \(max) characters)"
        case .de: return "Zu lang (höchstens \(max) Zeichen)"
        case .es: return "Demasiado largo (máximo \(max) caracteres)"
        case .fr: return "Trop long (\(max) caractères maximum)"
        case .it: return "Troppo lungo (massimo \(max) caratteri)"
        case .pl: return "Za długi tekst (maksymalnie \(max) znaków)"
        case .id: return "Terlalu panjang (maksimal \(max) karakter)"
        case .tr: return "Çok uzun (en fazla \(max) karakter)"
        case .fil: return "Masyadong mahaba (hanggang \(max) na karakter)"
        case .uk: return "Занадто довгий текст (максимум \(max))"
        case .kk: return "Мәтін тым ұзын (ең көбі \(max) таңба)"
        case .pt: return "Muito longo (máximo de \(max) caracteres)"
        }
    }

    static func relTimeMinutesAgo(_ lang: LanguageManager.Language, _ n: Int) -> String {
        let mins = "\(n) \(minutesUnitShort(lang))"
        switch lang {
        case .ru: return "\(mins) назад"
        case .en: return "\(mins) ago"
        case .de: return "vor \(mins)"
        case .es: return "hace \(mins)"
        case .fr: return "il y a \(mins)"
        case .it: return "\(mins) fa"
        case .pl: return "\(mins) temu"
        case .id: return "\(mins) lalu"
        case .tr: return "\(mins) önce"
        case .fil: return "\(mins) ang nakalipas"
        case .uk: return "\(mins) тому"
        case .kk: return "\(mins) бұрын"
        case .pt: return "há \(mins)"
        }
    }

    static func relTimeTodayAt(_ lang: LanguageManager.Language, _ time: String) -> String {
        switch lang {
        case .ru: return "Сегодня в \(time)"
        case .en: return "Today at \(time)"
        case .de: return "Heute um \(time)"
        case .es: return "Hoy a las \(time)"
        case .fr: return "Aujourd'hui à \(time)"
        case .it: return "Oggi alle \(time)"
        case .pl: return "Dzisiaj o \(time)"
        case .id: return "Hari ini pukul \(time)"
        case .tr: return "Bugün \(time)"
        case .fil: return "Ngayon nang \(time)"
        case .uk: return "Сьогодні о \(time)"
        case .kk: return "Бүгін \(time)"
        case .pt: return "Hoje às \(time)"
        }
    }

    static func relTimeYesterdayAt(_ lang: LanguageManager.Language, _ time: String) -> String {
        switch lang {
        case .ru: return "Вчера в \(time)"
        case .en: return "Yesterday at \(time)"
        case .de: return "Gestern um \(time)"
        case .es: return "Ayer a las \(time)"
        case .fr: return "Hier à \(time)"
        case .it: return "Ieri alle \(time)"
        case .pl: return "Wczoraj o \(time)"
        case .id: return "Kemarin pukul \(time)"
        case .tr: return "Dün \(time)"
        case .fil: return "Kahapon nang \(time)"
        case .uk: return "Учора о \(time)"
        case .kk: return "Кеше \(time)"
        case .pt: return "Ontem às \(time)"
        }
    }

    /// «· всего 42» — the tail that tells a visitor the public number is not
    /// the driver's whole history.
    static func publicProfileTripsTotal(_ lang: LanguageManager.Language, total: Int) -> String {
        switch lang {
        case .ru: return "всего \(total)"
        case .en: return "\(total) total"
        case .de: return "\(total) insgesamt"
        case .es: return "\(total) en total"
        case .fr: return "\(total) au total"
        case .it: return "\(total) in totale"
        case .pl: return "łącznie \(total)"
        case .id: return "\(total) total"
        case .tr: return "toplam \(total)"
        case .fil: return "\(total) sa kabuuan"
        case .uk: return "усього \(total)"
        case .kk: return "барлығы \(total)"
        case .pt: return "\(total) no total"
        }
    }

    // The eight reasons a report can carry. Apple checks that a UGC app offers
    // a way to flag content, and a reviewer on a German phone has to be able
    // to read the list.
    static func reportReasonSpam(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonSpam", ru: "Спам / реклама", en: "Spam or advertising")
    }
    static func reportReasonHarassment(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonHarassment",
           ru: "Домогательства / травля", en: "Harassment or bullying")
    }
    static func reportReasonHate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonHate", ru: "Разжигание ненависти", en: "Hate speech")
    }
    static func reportReasonNudity(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonNudity",
           ru: "Обнажённость / сексуальный контент", en: "Nudity or sexual content")
    }
    static func reportReasonViolence(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonViolence", ru: "Насилие или угрозы", en: "Violence or threats")
    }
    static func reportReasonIllegal(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonIllegal", ru: "Незаконные действия", en: "Illegal activity")
    }
    static func reportReasonImpersonation(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonImpersonation",
           ru: "Выдаёт себя за другое лицо", en: "Impersonation")
    }
    static func reportReasonOther(_ lang: LanguageManager.Language) -> String {
        tr(lang, "reportReasonOther", ru: "Другое", en: "Something else")
    }

    static func publishConfirmBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishConfirmBody",
           ru: "Поездка появится в общей ленте — её увидят другие пользователи. Вы всегда сможете вернуть её в приватные.",
           en: "The trip will appear in the public feed — other users will see it. You can switch it back to private anytime.")
    }
    /// Appended when cloud sync is off, so «publish» does not read as «upload
    /// my whole diary».
    static func publishConfirmCloudOff(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publishConfirmCloudOff",
           ru: "Облачная синхронизация выключена — на сервер уйдёт только эта поездка, остальные останутся локально.",
           en: "Cloud sync is off — only this trip will be sent to our server, every other trip stays on your device.")
    }

    /// «2 дня назад» / "2 days ago" — the feed's own relative date, which is
    /// why it is not `relTimeDays` (that one is the bare «2 д» chip).
    static func relTimeDaysAgo(_ lang: LanguageManager.Language, _ n: Int) -> String {
        let days = "\(n) \(nounDays(lang, n))"
        switch lang {
        case .ru: return "\(days) назад"
        case .en: return "\(days) ago"
        case .de: return "vor \(days)"
        case .es: return "hace \(days)"
        case .fr: return "il y a \(days)"
        case .it: return "\(days) fa"
        case .pl: return "\(days) temu"
        case .id: return "\(days) lalu"
        case .tr: return "\(days) önce"
        case .fil: return "\(days) ang nakalipas"
        case .uk: return "\(days) тому"
        case .kk: return "\(days) бұрын"
        case .pt: return "há \(days)"
        }
    }

    /// VoiceOver labels for the replay camera button — the glyph alone does not
    /// say which of the two states tapping it produces.
    static func replayShowWholeRoute(_ lang: LanguageManager.Language) -> String {
        tr(lang, "replayShowWholeRoute",
           ru: "Показать весь маршрут", en: "Show whole route")
    }
    static func replayFollowTheCar(_ lang: LanguageManager.Language) -> String {
        tr(lang, "replayFollowTheCar", ru: "Следовать за машиной", en: "Follow the car")
    }

    /// What an unnamed car is called — used by the one-time migration off the
    /// old «Телега» default.
    static func defaultVehicleName(_ lang: LanguageManager.Language) -> String {
        tr(lang, "defaultVehicleName", ru: "Ваша машина", en: "Your car")
    }

    /// The three lines every club page promises — they belong to the FEATURE,
    /// not to one community, which is why they live here and not in the catalog.
    static func clubPerkFeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubPerkFeed",
           ru: "Общая лента поездок клуба", en: "A shared feed of the club's drives")
    }
    static func clubPerkLeaderboard(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubPerkLeaderboard",
           ru: "Рейтинг и достижения участников", en: "Member leaderboard and achievements")
    }
    static func clubPerkMeetups(_ lang: LanguageManager.Language) -> String {
        tr(lang, "clubPerkMeetups",
           ru: "Совместные встречи и покатушки", en: "Meetups and group drives")
    }

    /// Shown under the public-profile switch when `/auth/me` never answered:
    /// the row stays, disabled, and says why instead of vanishing.
    static func privacyProfileUnavailable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyProfileUnavailable",
           ru: "Не удалось спросить сервер — переключатель недоступен. Проверьте связь и откройте экран заново.",
           en: "Couldn't reach the server — the switch is unavailable. Check your connection and reopen this screen.")
    }
    // MARK: - Store recovery (0.6.1)

    /// «Не смогли открыть твои данные» — the CoreData store failed to load.
    /// Deliberately not «повреждены»: the likeliest cause is transient (the
    /// device has not been unlocked since boot, so the encrypted store is not
    /// readable yet), and the old code's guess that any failure meant
    /// corruption is exactly what destroyed a real user's library.
    static func storeRecoveryTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "storeRecoveryTitle",
           ru: "Не смогли открыть ваши данные",
           en: "We couldn't open your data")
    }

    static func storeRecoveryBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "storeRecoveryBody",
           ru: "Поездки на месте — приложение просто не смогло до них добраться. Чаще всего это временно: попробуйте ещё раз.",
           en: "Your trips are still there — the app just couldn't reach them. This is usually temporary: try again.")
    }

    /// The sentence that makes the destructive button honest. It is true only
    /// because `PersistenceController.setAsideStoreAndStartFresh` moves the
    /// journal WITH the database — do not soften it if that ever changes.
    static func storeRecoveryFileKept(_ lang: LanguageManager.Language) -> String {
        tr(lang, "storeRecoveryFileKept",
           ru: "Старый файл с данными останется на телефоне — мы его не удаляем.",
           en: "The old data file stays on your phone — we don't delete it.")
    }

    static func storeRecoveryRetry(_ lang: LanguageManager.Language) -> String {
        tr(lang, "storeRecoveryRetry",
           ru: "Попробовать снова", en: "Try again")
    }

    static func storeRecoveryStartFresh(_ lang: LanguageManager.Language) -> String {
        tr(lang, "storeRecoveryStartFresh",
           ru: "Продолжить без старых данных",
           en: "Continue without the old data")
    }

    /// NOT «поездки вернутся из облака»: `cloudSyncEnabled` defaults to false
    /// (privacy opt-in) and `runFullSync` returns before `runPull` when it is
    /// off, so for the default population nothing would come back, ever. The
    /// conditional is the honest form.
    static func storeRecoveryStartFreshConfirm(_ lang: LanguageManager.Language) -> String {
        tr(lang, "storeRecoveryStartFreshConfirm",
           ru: "Приложение откроется пустым. Старый файл останется на телефоне — напишите нам, поможем достать. Если Облачная синхронизация была включена, поездки подтянутся с сервера.",
           en: "The app will start empty. The old file stays on your phone — write to us and we'll help recover it. If Cloud Sync was on, your trips will come back from the server.")
    }

    // MARK: - Публичный профиль 0.6.3

    /// Подзаголовок карточки-входа в чужую статистику. Перечисляет секции,
    /// которые человек там увидит, — иначе «Статистика» ничем не отличается
    /// от счётчиков, стоящих строкой выше.
    static func profileStatsEntrySubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileStatsEntrySubtitle",
           ru: "ритм · рекорды · новые места",
           en: "rhythm · records · new places")
    }
    static func profileMapEntryTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileMapEntryTitle", ru: "Карта", en: "Map")
    }
    /// Карта чужого профиля рисует только публичные поездки (`is_private = false`
    /// на сервере) — «где человек был за всё время» обещало больше.
    static func profileMapEntrySubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileMapEntrySubtitle",
           ru: "маршруты публичных поездок",
           en: "routes of public trips")
    }
    /// Рамка под чужой картой и в её нижнем листе.
    ///
    /// Обязательна. Счётчики профиля считаются по ВСЕМ поездкам, включая
    /// приватные, а карта физически рисует только публичные — «47 поездок» и
    /// карта с двенадцатью маршрутами оказываются на расстоянии одного тапа.
    /// Без этой подписи расхождение читается как баг.
    static func publicRoutesCaption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicRoutesCaption", ru: "публичные маршруты", en: "public routes")
    }
    /// Подпись под итогом чужой карты: числа здесь — только публичные
    /// поездки, а не все, что в профиле. Без имени: оно уже заголовок.
    static func publicMapOnlyPublic(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicMapOnlyPublic",
           ru: "Только публичные поездки",
           en: "Public trips only")
    }
    static func publicMapEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicMapEmptyTitle", ru: "Пока нечего показать", en: "Nothing to show yet")
    }
    static func publicMapEmptyBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicMapEmptyBody",
           ru: "Ни одна поездка ещё не опубликована. Как только появится — она будет здесь.",
           en: "No trip has been made public yet. As soon as one is, it shows up here.")
    }

    // MARK: - Кто что видит (настройки видимости)

    static func visibilityTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityTitle", ru: "Кто что видит", en: "What others see")
    }
    static func visibilityIntro(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityIntro",
           ru: "Профиль открыт по умолчанию. Выключите то, что не хотите показывать, — остальное останется видно.",
           en: "Your profile is open by default. Switch off what you would rather keep to yourself; the rest stays visible.")
    }
    static func visibilityCounters(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityCounters", ru: "Базовые счётчики", en: "Basic counters")
    }
    static func visibilityCountersSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityCountersSub",
           ru: "Поездки, километры и регионы в шапке профиля",
           en: "Trips, kilometres and regions in the profile header")
    }
    static func visibilityStats(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityStats", ru: "Расширенная статистика", en: "Full statistics")
    }
    static func visibilityStatsSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityStatsSub",
           ru: "Ритм, доска почёта, новые места",
           en: "Rhythm, records board, new places")
    }
    static func visibilityMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityMap", ru: "Карта", en: "Map")
    }
    static func visibilityMapSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityMapSub",
           ru: "Публичные маршруты на карте",
           en: "Your public routes on the map")
    }
    static func visibilityAchievements(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityAchievements", ru: "Достижения", en: "Achievements")
    }
    static func visibilityAchievementsSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityAchievementsSub", ru: "Значки и прогресс", en: "Badges and progress")
    }
    /// Объясняет, что «скрыто» здесь означает буквально: сервер не отдаёт
    /// данные, а не клиент их прячет.
    static func visibilityFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityFootnote",
           ru: "Скрытый блок не появляется у других вовсе — без плашки «скрыто». Счётчики и достижения сервер при этом не отдаёт совсем; статистика и карта считаются из одних и тех же публичных поездок, поэтому перестают приходить, когда выключены обе.",
           en: "A hidden block simply is not there for others — no «hidden» placeholder. Counters and achievements are withheld by the server outright; statistics and the map are computed from the same public trips, so the data stops being sent once both are off.")
    }
    static func visibilityPreviewLink(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityPreviewLink", ru: "Посмотреть, как видят другие", en: "See what others see")
    }
    static func visibilityPreviewSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityPreviewSub", ru: "Свой профиль чужими глазами", en: "Your profile through their eyes")
    }

    // MARK: - Разовая карточка про opt-out

    static func visibilityNoticeTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityNoticeTitle",
           ru: "Профиль теперь показывает больше",
           en: "Your profile now shows more")
    }
    static func visibilityNoticeBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityNoticeBody",
           ru: "Ваша статистика и карта публичных поездок стали видны другим. Ничего не публиковалось заново — выключить можно в одно касание.",
           en: "Your statistics and the map of your public trips are now visible to others. Nothing was published anew, and you can switch any of it off in one tap.")
    }
    static func visibilityNoticeConfigure(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityNoticeConfigure", ru: "Настроить", en: "Adjust")
    }
    static func visibilityNoticeDismiss(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityNoticeDismiss", ru: "Понятно", en: "Got it")
    }

    // MARK: - Закрытый профиль

    static func closedProfileTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "closedProfileTitle", ru: "Закрытый профиль", en: "Private profile")
    }
    static func closedProfileBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "closedProfileBody",
           ru: "Статистика, карта и поездки видны только подписчикам.",
           en: "Statistics, map and trips are visible to followers only.")
    }
    /// Экран по ПРЯМОЙ ссылке. Сервер отвечает `UserNotFound`, чтобы скрыть
    /// само существование аккаунта, поэтому здесь нет ни имени, ни аватара, и
    /// текст не подтверждает, что аккаунт есть.
    /// Отказ загрузки чужой статистики или карты. Отдельно от пустого
    /// состояния: «человек ничего не опубликовал» — утверждение о другом
    /// человеке, и говорить его из-за обрыва связи нельзя.
    static func publicDataLoadFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicDataLoadFailed",
           ru: "Не удалось загрузить",
           en: "Couldn't load this")
    }
    /// Часть страниц не доехала: числа верны, но это нижняя граница.
    static func publicDataPartial(_ lang: LanguageManager.Language) -> String {
        tr(lang, "publicDataPartial",
           ru: "Загрузилось не всё — числа могут быть занижены",
           en: "Not everything loaded — these numbers may be low")
    }
    /// Сервер этого аккаунта ещё не умеет пер-блочную видимость. Инертный
    /// тумблер без объяснения выглядит сломанным — тот же урок, что с
    /// «Публичным профилем».
    /// Показывается при `auth.visibility == nil` — это и упавший `/auth/me`;
    /// «обновление не дошло до сервера» маскировало сеть и не говорило, что делать.
    static func visibilityUnavailable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "visibilityUnavailable",
           ru: "Не удалось загрузить эти настройки. Проверьте связь и откройте экран заново",
           en: "Couldn't load these settings. Check your connection and reopen this screen")
    }
    /// Подпись плашки-тизера на карточке «Статистика» в чужом профиле.
    /// Оба факта берутся из уже приехавшего профиля — ни одного лишнего
    /// запроса, и ни одного числа, которого мы не можем подтвердить.
    static func profileTeaserLastTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileTeaserLastTrip", ru: "последняя поездка", en: "last drive")
    }
    static func profileTeaserStreak(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileTeaserStreak", ru: "серия подряд", en: "current streak")
    }
    // MARK: - Одометр и трансфер (0.6.3)

    /// Крупное число в карточке машины, когда реальный пробег введён.
    static func odometerRealLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "odometerRealLabel", ru: "Пробег", en: "Odometer")
    }
    /// Вторая строка: сколько из него приложение видело своими глазами.
    static func odometerTrackedLine(_ lang: LanguageManager.Language, km: String) -> String {
        tr(lang, "odometerTrackedLine",
           ru: "из них затрекано {km}",
           en: "{km} of it tracked")
            .replacingOccurrences(of: "{km}", with: km)
    }
    /// Разрыв — то, ради чего одометр и раздваивался.
    static func odometerUntrackedLine(_ lang: LanguageManager.Language, km: String) -> String {
        tr(lang, "odometerUntrackedLine",
           ru: "{km} прошло мимо записи",
           en: "{km} never made it into a trip")
            .replacingOccurrences(of: "{km}", with: km)
    }
    static func odometerEditTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "odometerEditTitle", ru: "Пробег с приборки", en: "Odometer reading")
    }
    static func odometerEditHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "odometerEditHint",
           ru: "Спишите число с панели. Уровень машины считается по записанным поездкам и от этого не изменится.",
           en: "Copy the number from your dashboard. The vehicle level is earned from recorded trips and will not change.")
    }

    // MARK: - Приборка машины (0.6.7)

    /// Строка настройки в паспорте машины — та, что командует ЧИСЛАМИ С ПАНЕЛИ:
    /// пробегом, расходом, ценой топлива.
    ///
    /// Не «Единицы»: так называется настройка ПРИЛОЖЕНИЯ, и два одинаковых
    /// имени на соседних экранах слились бы в одно. «Приборка» отвечает на
    /// вопрос «что написано вот на этой панели», а не «в чём я мыслю» — ровно
    /// то различие, ради которого версия и делалась: американец с тойотой на
    /// километрах и русский с американкой на милях.
    static func vehicleDashboardTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleDashboardTitle", ru: "Приборка", en: "Dashboard units")
    }

    /// Подзаголовок строки. Он и есть ответ на «это что, ещё одни единицы?» —
    /// без него строка «Приборка» читается как дубль настройки приложения.
    static func vehicleDashboardSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleDashboardSubtitle",
           ru: "в чём показывает эта машина",
           en: "what this car shows")
    }

    /// Умолчание — и у новой машины, и у всех заведённых до 0.6.7. Не «не
    /// задано»: это честный ответ «показывать как везде», см. `DashboardUnits`.
    static func dashboardUnitsApp(_ lang: LanguageManager.Language) -> String {
        tr(lang, "dashboardUnitsApp", ru: "Как в приложении", en: "Same as app")
    }

    /// Вариант «метрическая панель» — у машины С БАКОМ.
    ///
    /// Расстояние и объём названы вместе, потому что выбор один и командует
    /// обоими: диалект расхода ВЫВОДИТСЯ из приборки и отдельной галочки не
    /// имеет (см. `ConsumptionUnit`). У велосипеда бака нет, и там вместо этой
    /// строки стоит одно слово — `DistanceUnit.labelFull`.
    static func dashboardUnitsMetricFuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "dashboardUnitsMetricFuel",
           ru: "Километры и литры",
           en: "Kilometres and litres")
    }

    /// Вариант «мильная панель» — у машины с баком. Галлон американский: см.
    /// `ConsumptionUnit`, где записано, почему имперского у нас нет.
    static func dashboardUnitsImperialFuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "dashboardUnitsImperialFuel",
           ru: "Мили и галлоны",
           en: "Miles and gallons")
    }

    /// Подвал пикера: что произойдёт с уже сохранёнными числами.
    ///
    /// Это надо СКАЗАТЬ, а не подразумевать. В этом жанре Fleetio
    /// ПЕРЕИМЕНОВЫВАЕТ число (142 000 км становятся 142 000 миль), Fuelly
    /// ПЕРЕСЧИТЫВАЕТ заправки, и обоим пришлось потом писать предупреждение.
    /// Мы делаем третье — переводим показ, храня прежнее, — и человек не
    /// обязан угадывать, какое из трёх.
    static func dashboardUnitsPickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "dashboardUnitsPickerFootnote",
           ru: "Ничего не пересчитывается: пробег, расход и цена остаются теми же величинами. Меняется единица, в которой их показывают и вводят, — число на экране станет другим, машина прежней.",
           en: "Nothing is recalculated: the odometer, consumption and price stay the same quantities. Only the unit they are shown and typed in changes — the figure on screen moves, the car does not.")
    }

    // MARK: - Электро и гибриды (0.8.3)

    /// Строка «Двигатель» в форме машины — НАД блоком расхода, рядом с тем,
    /// чем она командует.
    static func vehiclePowertrainTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePowertrainTitle", ru: "Двигатель", en: "Powertrain")
    }
    /// Подзаголовок строки: он и есть ответ на «это что, тип кузова?».
    static func vehiclePowertrainSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehiclePowertrainSubtitle", ru: "Чем машина едет", en: "What it runs on")
    }
    /// Заголовок листа — ВОПРОС, а не название поля.
    ///
    /// «Двигатель» с вариантами «Топливо · Электро · Плагин-гибрид» требовал
    /// знать термин заранее: человек, у которого плагин-гибрид и есть, может
    /// не узнать его по имени. Вопрос «на чём ездит» отвечается без единого
    /// термина, а «плагин-гибрид» остаётся в пояснении — для тех, кто это
    /// слово знает и ищет глазами.
    static func powertrainPickerTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainPickerTitle", ru: "На чём ездит машина?", en: "What does the car run on?")
    }

    // Варианты названы ВЕЩЕСТВОМ, а не типом двигателя: бензин и розетку
    // человек видит своими глазами каждую неделю, а «тип силовой установки» —
    // нет. Заодно это снимает вопрос про обычный гибрид: его не заряжают от
    // розетки, значит ответ «бензин», и объяснять исключение отдельно больше
    // не нужно — оно следует из самого вопроса.
    static func powertrainFuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainFuel", ru: "Бензин или дизель", en: "Petrol or diesel")
    }
    static func powertrainElectric(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainElectric", ru: "Электричество", en: "Electricity")
    }
    static func powertrainHybrid(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainHybrid", ru: "Бензин и электричество", en: "Petrol and electricity")
    }

    // Пояснения под вариантами. Каждое отвечает на свой вопрос «а это про
    // меня?», и первое из них закрывает случай, из-за которого подвал листа
    // существовал раньше: обычный гибрид — это «бензин».
    static func powertrainFuelHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainFuelHint",
           ru: "Обычная машина. Сюда же гибрид, который не заряжают от розетки",
           en: "An ordinary car. Including a hybrid you never plug in")
    }
    static func powertrainElectricHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainElectricHint",
           ru: "Только зарядка, бака нет",
           en: "Charging only — there is no fuel tank")
    }
    static func powertrainHybridHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainHybridHint",
           ru: "Плагин-гибрид: есть и бак, и зарядка от розетки",
           en: "Plug-in hybrid: it has both a tank and a plug")
    }

    /// Подвал листа: ЗАЧЕМ вообще спрашиваем. Прежний объяснял исключение
    /// («обычный гибрид — это Топливо»), но не сам выбор; исключение теперь
    /// живёт в пояснении у первого варианта, а подвал отвечает на «мне-то
    /// какая разница».
    static func powertrainPickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "powertrainPickerFootnote",
           ru: "От ответа зависит, что приложение посчитает за поездку: литры, киловатт-часы или и то и другое.",
           en: "The answer decides what the app counts for a trip: litres, kilowatt-hours, or both.")
    }
    static func electricSectionLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "electricSectionLabel", ru: "Расход электричества", en: "Electricity consumption")
    }
    static func electricConsumptionRow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "electricConsumptionRow", ru: "Расход", en: "Consumption")
    }
    static func electricPriceSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "electricPriceSection", ru: "Цена электричества", en: "Electricity price")
    }
    static func electricRangeLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "electricRangeLabel", ru: "Запас хода", en: "Battery range")
    }
    /// Подсказка под запасом хода: она объясняет, ЧТО приложение делает с этим
    /// числом, — иначе «50» выглядит справочной величиной из буклета.
    static func electricRangeHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "electricRangeHint",
           ru: "Сколько машина проезжает на полном заряде. Первые километры каждого дня приложение считает электрическими.",
           en: "How far the car goes on a full charge. The app counts the first kilometres of each day as electric.")
    }
    /// Плитка энергии на экране поездки.
    static func statElectricity(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statElectricity", ru: "Электричество", en: "Electricity")
    }
    /// Подпись плитки стоимости, когда цена есть только у топливной части.
    static func statCostFuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statCostFuel", ru: "Стоимость топлива", en: "Fuel cost")
    }
    /// …и когда только у электрической.
    static func statCostElectricity(_ lang: LanguageManager.Language) -> String {
        tr(lang, "statCostElectricity", ru: "Стоимость электричества", en: "Electricity cost")
    }
    /// Заголовок строки режима под плитками у своей поездки гибрида.
    static func tripEnergyModeTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripEnergyModeTitle", ru: "Как ехал", en: "How it ran")
    }
    /// «Считает приложение». По-немецки и по-испански это слово обязано быть
    /// «автоматически», а не «Auto»: там «Auto» значит «машина».
    static func energyModeAuto(_ lang: LanguageManager.Language) -> String {
        tr(lang, "energyModeAuto", ru: "Авто", en: "Auto")
    }
    // Два других режима — СВОИМИ короткими словами, а не именами вариантов
    // двигателя: там теперь «Бензин или дизель», и в сегмент шириной в треть
    // строки это не влезает. Разные вопросы — разные слова.
    static func energyModeElectric(_ lang: LanguageManager.Language) -> String {
        tr(lang, "energyModeElectric", ru: "Электро", en: "Electric")
    }
    static func energyModeFuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "energyModeFuel", ru: "Топливо", en: "Fuel")
    }
    /// Подпись под плиткой электричества: сколько километров прошло на батарее.
    ///
    /// Расстояние приходит УЖЕ напечатанным из `Measure` — подстановкой, а не
    /// интерполяцией, иначе на одиннадцати языках оно исчезнет.
    static func tripOnBattery(_ lang: LanguageManager.Language, distance: String) -> String {
        tr(lang, "tripOnBattery", ru: "{distance} на батарее", en: "{distance} on battery")
            .replacingOccurrences(of: "{distance}", with: distance)
    }

    /// Живая строка под полем ручного пробега: в чём его сейчас ждут.
    ///
    /// `{units}` — имя ВЫВЕДЕННОЙ единицы («Мили и галлоны»), и «Как в
    /// приложении» в неё не подставляется никогда: человек, сверяющий поле с
    /// панелью, спрашивает «мили или километры», а не «чей это выбор».
    /// Подстановка стоит в начале фразы, чтобы имя единицы не попадало в
    /// середину предложения с заглавной буквы.
    static func dashboardUnitsFieldHint(
        _ lang: LanguageManager.Language, units: String
    ) -> String {
        tr(lang, "dashboardUnitsFieldHint",
           ru: "{units} — так показывает приборка этой машины.",
           en: "{units} — that is what this car's dashboard reads.")
            .replacingOccurrences(of: "{units}", with: units)
    }

    /// Хвост той же строки — и единственное в ней, что нажимается. Слово, а не
    /// шеврон: строка идёт текстом в две-три полосы, и шеврон у переноса
    /// оказался бы где угодно.
    static func dashboardUnitsChange(_ lang: LanguageManager.Language) -> String {
        tr(lang, "dashboardUnitsChange", ru: "Поменять", en: "Change")
    }
    /// Поездка пассажиром.
    static func tripTransferTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripTransferTitle", ru: "Ехал пассажиром", en: "I was a passenger")
    }
    static func tripTransferHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tripTransferHint",
           ru: "Такси, автобус, чужая машина. Километры останутся в вашей статистике, но не пойдут в пробег машины.",
           en: "Taxi, bus, someone else's car. The kilometres stay in your statistics but never reach a vehicle's odometer.")
    }
    static func profileUnavailableTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileUnavailableTitle", ru: "Профиль недоступен", en: "Profile unavailable")
    }
    static func profileUnavailableBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileUnavailableBody",
           ru: "Ссылка устарела, профиль закрыт или его владелец вас заблокировал. Мы не показываем, какой именно случай — иначе по ссылке можно было бы проверять, существует ли аккаунт.",
           en: "The link is stale, the profile is private, or its owner blocked you. We do not say which — otherwise a link could be used to check whether an account exists.")
    }

    // MARK: - Находки (0.7.0)

    /// Строка загадки: круг на карте и одно предложение о том, что в нём
    /// искать. Саму точку не называем — в этом и загадка; имя объекта
    /// показывается только после того, как трек прошёл мимо.
    ///
    /// Единицы в тексте не пишутся никогда: радиус рисует круг на карте, а
    /// расстояние до него печатает `Measure`. И ни одна из двенадцати строк
    /// не зовёт ехать быстрее и не просит остановиться у обочины — загадка
    /// решается тем, что человек и так проехал мимо.
    static func riddleLine(_ lang: LanguageManager.Language, type: RiddleType) -> String {
        switch type {
        case .pass:
            return tr(lang, "riddleLine.pass",
                      ru: "Где-то здесь дорога переваливает через хребет",
                      en: "Somewhere here the road crosses a ridge")
        case .lighthouse:
            return tr(lang, "riddleLine.lighthouse",
                      ru: "Где-то в этом круге стоит маяк",
                      en: "Somewhere in this circle there is a lighthouse")
        case .border:
            return tr(lang, "riddleLine.border",
                      ru: "Где-то в этом круге дорога подходит к пограничному посту",
                      en: "Somewhere in this circle a road comes up to a border post")
        case .ferry:
            return tr(lang, "riddleLine.ferry",
                      ru: "Где-то здесь дорога заканчивается причалом парома",
                      en: "Somewhere here the road ends at a ferry pier")
        case .dam:
            return tr(lang, "riddleLine.dam",
                      ru: "Где-то в этом круге воду держит плотина",
                      en: "Somewhere in this circle a dam holds back the water")
        case .bridge:
            return tr(lang, "riddleLine.bridge",
                      ru: "Где-то здесь мост переносит дорогу через большую реку",
                      en: "Somewhere here a bridge carries the road over a big river")
        case .viewpoint:
            return tr(lang, "riddleLine.viewpoint",
                      ru: "Где-то в этом круге есть место, откуда открывается вид",
                      en: "Somewhere in this circle there is a spot with a view")
        case .observatory:
            return tr(lang, "riddleLine.observatory",
                      ru: "Где-то здесь есть обсерватория",
                      en: "Somewhere here there is an observatory")
        case .seaRoad:
            return tr(lang, "riddleLine.seaRoad",
                      ru: "Где-то в этом круге дорога упирается в море",
                      en: "Somewhere in this circle a road runs into the sea")
        case .extreme:
            return tr(lang, "riddleLine.extreme",
                      ru: "Где-то здесь проходит самый край страны",
                      en: "Somewhere here lies the very edge of the country")
        case .centre:
            return tr(lang, "riddleLine.centre",
                      ru: "Где-то в этом круге — географический центр",
                      en: "Somewhere in this circle lies a geographic centre")
        case .tripoint:
            return tr(lang, "riddleLine.tripoint",
                      ru: "Где-то здесь сходятся границы трёх стран",
                      en: "Somewhere here the borders of three countries meet")
        }
    }

    /// Заголовок карточки решённой загадки.
    ///
    /// Ставится только у БЕЗЫМЯННОЙ загадки: у той, что пришла из бандла с
    /// именем объекта, заголовок — само имя. Настоящее время строки типа
    /// («Где-то в этом круге стоит маяк») под ним законно: круг остался на
    /// карте, а найден — маяк.
    static func riddleSolvedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "riddleSolvedTitle", ru: "Загадка решена", en: "Riddle solved")
    }

    /// Атрибуция OpenStreetMap — обязательство лицензии, а не подпись.
    ///
    /// Имена объектов в загадках (`Riddles.json`) выведены из OSM, и ODbL
    /// требует назвать источник там, где человек видит производное. Строка
    /// стоит подвалом карточки решённой загадки и ссылкой в настройках
    /// (`https://www.openstreetmap.org/copyright`). «ODbL» и «OpenStreetMap»
    /// не переводятся нигде: это имена, а не слова.
    static func osmAttribution(_ lang: LanguageManager.Language) -> String {
        tr(lang, "osmAttribution",
           ru: "Данные: © участники OpenStreetMap · ODbL",
           en: "Data: © OpenStreetMap contributors · ODbL")
    }

    /// Атрибуция Natural Earth — вежливость, а не обязательство.
    ///
    /// Границы регионов и стран на «Атласе» (`MapRegions.json`) собраны из
    /// Natural Earth 1:10m, а он общественное достояние: лицензия не требует
    /// ни ссылки, ни текста. Строка всё равно стоит рядом с ODbL-строкой OSM,
    /// потому что человек, читающий «откуда это», не обязан знать, у какого
    /// из двух источников юридическая сила, — а источников у карты два.
    /// Ссылкой она НЕ является: вести некуда, лицензионной страницы нет.
    /// «Natural Earth» не переводится — это имя.
    static func naturalEarthAttribution(_ lang: LanguageManager.Language) -> String {
        tr(lang, "naturalEarthAttribution",
           ru: "Границы: Natural Earth · общественное достояние",
           en: "Borders: Natural Earth · public domain")
    }

    /// Заголовок вехи на карточке печати и в подписи для VoiceOver.
    ///
    /// Имени в базе у вехи нет: оно зависит от языка телефона, а колонка — нет
    /// (то же решение, что у «Отметки 2» в `TripMoments`). Собирается при
    /// показе из ключа находки — см. `MilestoneCopy`.
    ///
    /// **Ни одного числа в тексте.** Порог высоты — две тысячи метров, и
    /// вписать их сюда значило бы либо соврать на мильном телефоне («2000 м» у
    /// человека, который меряет в футах), либо завести исключение в
    /// `LocalizationTests` ради подписи, которой число не нужно вовсе:
    /// «высоко в горах» отвечает на вопрос «что это за кружок» целиком.
    static func milestoneTitle(_ lang: LanguageManager.Language, _ milestone: Milestone) -> String {
        switch milestone {
        case .firstRegion:
            return tr(lang, "milestoneTitle.firstRegion",
                      ru: "Первый раз в регионе", en: "First time in this region")
        case .easternmost:
            return tr(lang, "milestoneTitle.easternmost",
                      ru: "Самая восточная дорога", en: "Farthest east so far")
        case .westernmost:
            return tr(lang, "milestoneTitle.westernmost",
                      ru: "Самая западная дорога", en: "Farthest west so far")
        case .northernmost:
            return tr(lang, "milestoneTitle.northernmost",
                      ru: "Самая северная дорога", en: "Farthest north so far")
        case .southernmost:
            return tr(lang, "milestoneTitle.southernmost",
                      ru: "Самая южная дорога", en: "Farthest south so far")
        case .above2000:
            return tr(lang, "milestoneTitle.above2000",
                      ru: "Высоко в горах", en: "High in the mountains")
        case .belowSea:
            return tr(lang, "milestoneTitle.belowSea",
                      ru: "Ниже уровня моря", en: "Below sea level")
        case .threeRegionsDay:
            return tr(lang, "milestoneTitle.threeRegionsDay",
                      ru: "Три региона за поездку", en: "Three regions in one trip")
        case .countryBorder:
            return tr(lang, "milestoneTitle.countryBorder",
                      ru: "Граница пересечена", en: "Border crossed")
        case .nightPass:
            return tr(lang, "milestoneTitle.nightPass",
                      ru: "Ночной перевал", en: "A pass at night")
        }
    }

    /// Заголовок блока «Находки» на публичном профиле (спека §4) — печати
    /// найденных секретов и решённых загадок, у своего и у чужого экрана.
    static func profileFindsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "profileFindsTitle", ru: "Находки", en: "Finds")
    }

    /// Подпись редкости под печатью в «Находках» — по числу нашедших
    /// (спека §4: «единицы» < 10, «десятки», «сотни», «многие»). `raw` —
    /// значение с сервера (`SocialFind.rarity`); незнакомое (будущий сервер)
    /// возвращает `nil`, и печать остаётся без подписи вместо неверной.
    static func findRarityLabel(_ lang: LanguageManager.Language, raw: String) -> String? {
        switch raw {
        case "few":
            return tr(lang, "findRarityFew", ru: "единицы", en: "a few")
        case "tens":
            return tr(lang, "findRarityTens", ru: "десятки", en: "tens")
        case "hundreds":
            return tr(lang, "findRarityHundreds", ru: "сотни", en: "hundreds")
        case "many":
            return tr(lang, "findRarityMany", ru: "многие", en: "many")
        default:
            return nil
        }
    }

    /// Подпись для VoiceOver у звезды первооткрывателя на печати в
    /// «Находках» — сама звёздочка `.accessibilityHidden`, эта строка стоит
    /// в общей подписи печати вместо неё.
    static func findFirstLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "findFirstLabel", ru: "Нашли первым", en: "First to find it")
    }

    // MARK: - Плюс (0.8.0)

    /// Имя подписки. Одно слово: им подписан и заголовок пейвола, и строка в
    /// профиле, и значок у имени в ленте — трём написаниям разъехаться нельзя.
    // MARK: - Строка PRO на «Я» (0.8.4)
    //
    // Девять строк раздела «Подписка». Ключи дизайна — `me.pro.*`, и имена
    // функций выведены из них: `me.pro.none.sub` → `meProNoneSub`. `{date}` —
    // ТОКЕН, а не интерполяция: `tr()` для одиннадцати языков читает готовую
    // строку из таблицы и получить дату в момент вызова не может.

    /// Заголовок раздела на «Я», сразу после «Гаража».
    static func meProSection(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProSection", ru: "Подписка", en: "Subscription")
    }

    /// Заголовок строки во всех статусах, кроме закончившегося.
    static func meProNone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProNone", ru: "TripTrack PRO", en: "TripTrack PRO")
    }

    /// Подпись у того, кто ещё не покупал: что вообще входит в набор.
    static func meProNoneSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProNoneSub",
           ru: "Фоны, рамки, цвет линии, ручная поездка",
           en: "Backgrounds, frames, line colour, hand-entered trips")
    }

    /// Подписка действует. «Управлять» — потому что отмена живёт у Apple.
    static func meProActiveSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProActiveSub", ru: "до {date} · управлять", en: "until {date} · manage")
    }

    /// Идут бесплатные дни.
    static func meProTrialSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProTrialSub",
           ru: "Неделя бесплатно до {date} · управлять",
           en: "One week free until {date} · manage")
    }

    /// ЗАГОЛОВОК закончившейся подписки: «TripTrack PRO» над словами «вернётся
    /// с подпиской» читалось бы как действующая.
    static func meProExpired(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProExpired", ru: "PRO закончился {date}", en: "PRO ended {date}")
    }

    /// И сразу говорим, что данные целы: оформление откатывается, а вписанные
    /// поездки — нет.
    static func meProExpiredSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProExpiredSub",
           ru: "Оформление вернётся с подпиской, вписанные поездки на месте",
           en: "Your look comes back with the subscription; hand-entered trips stay")
    }

    /// Льготный период: PRO работает, а платёж не прошёл.
    static func meProGraceSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProGraceSub",
           ru: "Не прошла оплата, обновите способ в App Store",
           en: "Payment didn't go through, update it in the App Store")
    }

    /// Ask To Buy: ждём одобрения, и предлагать купить второй раз нельзя.
    static func meProPendingSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "meProPendingSub",
           ru: "Ждём подтверждения покупки", en: "Waiting for purchase approval")
    }

    // MARK: - «Ваш PRO» (0.8.9)
    //
    // Экран подписчика между строкой PRO на «Я» и системным листом Apple.
    // Цена приходит подстановкой — печатает её витрина Apple, валюты в
    // строках нет (правило 0.8.0). Строки не обещают списания, которого не
    // будет: отменившему продление — «работает до», без цены.

    static func proManageTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proManageTitle", ru: "Ваш PRO", en: "Your PRO")
    }
    /// Пробный период, продлится. Обе половины обязательны: когда начнётся
    /// списание и сколько — человек должен прочитать здесь.
    static func proManageTrialRenews(
        _ lang: LanguageManager.Language, date: String, price: String, yearly: Bool
    ) -> String {
        (yearly
            ? tr(lang, "proManageTrialRenewsYear",
                 ru: "Пробный период до {date}, потом {price} в год",
                 en: "Free trial until {date}, then {price} a year")
            : tr(lang, "proManageTrialRenewsMonth",
                 ru: "Пробный период до {date}, потом {price} в месяц",
                 en: "Free trial until {date}, then {price} a month"))
            .replacingOccurrences(of: "{date}", with: date)
            .replacingOccurrences(of: "{price}", with: price)
    }
    /// Оплаченный период, продлится.
    static func proManageRenews(
        _ lang: LanguageManager.Language, date: String, price: String, yearly: Bool
    ) -> String {
        (yearly
            ? tr(lang, "proManageRenewsYear",
                 ru: "Продлится {date} · {price} в год",
                 en: "Renews {date} · {price} a year")
            : tr(lang, "proManageRenewsMonth",
                 ru: "Продлится {date} · {price} в месяц",
                 en: "Renews {date} · {price} a month"))
            .replacingOccurrences(of: "{date}", with: date)
            .replacingOccurrences(of: "{price}", with: price)
    }
    /// Продление отключено: человек уже отменил, PRO доживает период.
    static func proManageEndsOn(_ lang: LanguageManager.Language, date: String) -> String {
        tr(lang, "proManageEndsOn",
           ru: "Продление отключено. PRO работает до {date}",
           en: "Renewal is off. PRO works until {date}")
            .replacingOccurrences(of: "{date}", with: date)
    }
    /// Дата есть, а про продление Apple не сказала — без обещаний.
    static func proManageUntil(_ lang: LanguageManager.Language, date: String) -> String {
        tr(lang, "proManageUntil", ru: "PRO до {date}", en: "PRO until {date}")
            .replacingOccurrences(of: "{date}", with: date)
    }
    static func proManageIncluded(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proManageIncluded", ru: "Что у вас включено", en: "What you have")
    }
    /// Подпись у вписанной поездки: выбора у неё нет, есть только «можно».
    static func proManageManualOn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proManageManualOn", ru: "Доступно в «Истории»", en: "Available in History")
    }
    /// Фон карточки машины выбирают в форме самой машины — строка на экране
    /// подписки не нажимается и говорит, где он живёт.
    static func proManageVehicleCardWhere(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proManageVehicleCardWhere",
           ru: "В гараже, у каждой машины свой", en: "In the garage, one per car")
    }
    /// Строка-дверь к системному листу. Отмена, смена тарифа, возврат — там.
    static func proManageAppStore(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proManageAppStore",
           ru: "Управлять подпиской в App Store", en: "Manage subscription in the App Store")
    }
    /// Под строкой App Store — чтобы ищущий отмену знал, что она там.
    static func proManageAppStoreHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proManageAppStoreHint",
           ru: "Сменить тариф или отменить подписку можно там же",
           en: "Change the plan or cancel the subscription there")
    }

    // MARK: - Витрина PRO (0.8.4)
    //
    // Копия из макетов владельца от 29 сентября (`TripTrack-PRO-handoff`,
    // раздел 14). Цена и процент приходят ПОДСТАНОВКОЙ: печатает их витрина
    // Apple, а не мы (правило 0.8.0), и валюты в самих строках нет ни на
    // одном из тринадцати языков.

    /// Заголовок витрины. «PRO» не переводится — переводится только то, что
    /// вокруг него.
    static func proTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proTitle", ru: "TripTrack PRO", en: "TripTrack PRO")
    }
    /// Обещание под заголовком. Две вещи, за которые платят, одной строкой.
    /// «Ваша история поездок» подавала бесплатное как платное: история есть у
    /// всех. Вторая платная вещь — вписанные поездки, так она и названа.
    static func proPromise(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proPromise",
           ru: "Ваш стиль. И дороги, которые не записались.",
           en: "Your style. Plus the roads you didn't record.")
    }
    static func proGroupVisible(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proGroupVisible", ru: "Видно другим", en: "Others can see")
    }
    static func proGroupPrivate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proGroupPrivate", ru: "Только вам", en: "Only you")
    }

    static func proFeatureBg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureBg", ru: "Фон профиля", en: "Profile background")
    }
    /// Число сверх бесплатных, а не всего: бесплатных одиннадцать, и «19
    /// фонов» не сказало бы, за что платят.
    static func proFeatureBgSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureBgSub",
           ru: "8 фонов сверх бесплатных", en: "8 extra beyond the free ones")
    }
    static func proFeatureFrame(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureFrame", ru: "Рамка аватара", en: "Avatar frame")
    }
    static func proFeatureFrameSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureFrameSub",
           ru: "6 рамок, видны в ленте", en: "6 frames, visible in the feed")
    }
    static func proFeatureCar(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureCar", ru: "Фон карточки машины", en: "Car card background")
    }
    static func proFeatureCarSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureCarSub",
           ru: "8 фонов для вашей машины", en: "8 backgrounds for your car")
    }
    static func proFeatureLine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureLine", ru: "Цвет линии маршрута", en: "Route line colour")
    }
    static func proFeatureLineSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureLineSub",
           ru: "6 цветов вместо градиента", en: "6 colours, not the gradient")
    }
    static func proFeatureManual(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureManual", ru: "Вписанная поездка", en: "Hand-entered trip")
    }
    static func proFeatureManualSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFeatureManualSub",
           ru: "Дорога, которую не записали", en: "The road that wasn\'t recorded")
    }

    /// «Год · 19,99 €». Период и цена одной строкой — так рисует макет, и
    /// склейка живёт здесь, потому что разделитель это часть копии.
    static func proPlanYear(_ lang: LanguageManager.Language, price: String) -> String {
        tr(lang, "proPlanYear", ru: "Год · {price}", en: "Year · {price}")
            .replacingOccurrences(of: "{price}", with: price)
    }
    /// Подпись годового, когда неделя положена. Акцентом — это обещание.
    static func proPlanYearTrial(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proPlanYearTrial", ru: "Неделя бесплатно", en: "One week free")
    }
    /// «1,67 € в месяц» — цена года, поделённая на двенадцать. Считает
    /// `ProPriceMath`, печатает витрина.
    static func proPlanYearPerMonth(
        _ lang: LanguageManager.Language, price: String
    ) -> String {
        tr(lang, "proPlanYearPerMonth", ru: "{price} в месяц", en: "{price} per month")
            .replacingOccurrences(of: "{price}", with: price)
    }
    /// «−44 %». Процент считается из цен витрины и в разных валютах разный.
    static func proPlanSave(_ lang: LanguageManager.Language, percent: Int) -> String {
        tr(lang, "proPlanSave", ru: "−{percent} %", en: "−{percent} %")
            .replacingOccurrences(of: "{percent}", with: String(percent))
    }
    static func proPlanMonth(_ lang: LanguageManager.Language, price: String) -> String {
        tr(lang, "proPlanMonth", ru: "Месяц · {price}", en: "Month · {price}")
            .replacingOccurrences(of: "{price}", with: price)
    }
    static func proPlanMonthSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proPlanMonthSub", ru: "Без пробной недели", en: "No free week")
    }

    /// Кнопка, когда неделя положена. Обещает ровно то, что списание
    /// подтвердит: ноль сейчас, цена через неделю (строкой условий ниже).
    static func proCtaTrial(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtaTrial",
           ru: "Попробовать неделю бесплатно", en: "Try one week free")
    }
    static func proCtaYear(_ lang: LanguageManager.Language, price: String) -> String {
        tr(lang, "proCtaYear",
           ru: "Оформить за {price} в год", en: "Subscribe for {price} a year")
            .replacingOccurrences(of: "{price}", with: price)
    }
    static func proCtaMonth(_ lang: LanguageManager.Language, price: String) -> String {
        tr(lang, "proCtaMonth",
           ru: "Оформить за {price} в месяц", en: "Subscribe for {price} a month")
            .replacingOccurrences(of: "{price}", with: price)
    }

    /// Условия под кнопкой с неделей. Обязательны для ревью 3.1.2: цена после
    /// пробного периода и то, что отменить можно в любой момент.
    static func proTermsTrial(_ lang: LanguageManager.Language, price: String) -> String {
        tr(lang, "proTermsTrial",
           ru: "Потом {price} в год. Отменить можно в любой момент",
           en: "Then {price} a year. Cancel anytime")
            .replacingOccurrences(of: "{price}", with: price)
    }
    static func proTermsAuto(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proTermsAuto",
           ru: "Продлевается автоматически. Отмена в любой момент",
           en: "Renews automatically. Cancel anytime")
    }

    static func proPricesFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proPricesFailed", ru: "Цены не загрузились", en: "Prices didn\'t load")
    }
    static func proPricesFailedSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proPricesFailedSub",
           ru: "Нет связи с App Store", en: "No connection to the App Store")
    }

    /// Ask To Buy: покупку одобряет владелец семейной группы.
    static func proDeferredTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDeferredTitle", ru: "Ждём подтверждения", en: "Waiting for approval")
    }
    static func proDeferredText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDeferredText",
           ru: "Покупку одобрит владелец семейной группы. PRO включится сразу после этого.",
           en: "The family organiser will approve the purchase. PRO turns on right after.")
    }
    static func proFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proFailed",
           ru: "Не получилось. Попробуйте ещё раз", en: "Didn\'t go through. Try again")
    }
    /// Восстановление не нашло покупок. Говорит и про второй Apple ID: это
    /// самая частая причина, и без неё человек решает, что мы потеряли оплату.
    /// Не «покупок нет»: так отвечает и бывшему подписчику с истёкшим PRO.
    /// Восстановление нашло подписку — коротко, тост.
    static func proRestored(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proRestored", ru: "PRO восстановлен", en: "PRO restored")
    }
    static func proRestoreNone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proRestoreNone",
           ru: "Активной подписки на этом Apple ID нет. Если PRO на другом, войдите в него в App Store",
           en: "No active subscription on this Apple ID. If PRO is on another one, sign in to it in the App Store")
    }

    /// «Понятно» — общая кнопка согласия.
    ///
    /// Общая НАРОЧНО, отдельной функцией: то же слово уже печатала
    /// `visibilityNoticeDismiss`, названная по ОДНОМУ месту показа. Функция
    /// формата, названная по одному месту и зовомая из двух, — это баг, просто
    /// ещё не сработавший (CLAUDE.md, про `GarageFormat.odometer`).
    static func commonOk(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commonOk", ru: "Понятно", en: "Got it")
    }

    // MARK: - Демонстрация функций PRO (0.8.4)
    //
    // Копия из HTML-макетов владельца (`PR-02`, `PR-02b`, `PR-02c`, `PR-03`) —
    // в табличном разделе спеки её нет вовсе, и это отмечено в отчёте задачи.
    // Двух страниц из пяти в макетах не нарисовано (рамка аватара и карточка
    // машины при наличии машины); их текст дописан в том же голосе.
    //
    // Каждая страница отвечает на три вопроса одним абзацем: что это, где это
    // видно и кому. «Кому» обязательно: половина набора видна другим, половина
    // только владельцу, и это и есть разбивка витрины на две группы.

    static func proDemoBgTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoBgTitle",
           ru: "8 фонов, которые видят все", en: "8 backgrounds everyone sees")
    }
    /// Фон рисуется в публичном профиле (`ProfileBackgroundBanner`), но НЕ в
    /// ленте: `SocialAuthor` несёт только `isPlus` и `avatarFrame`. Прежнее «и в
    /// ленте у других» обещало покупателю то, чего за деньги нет.
    static func proDemoBgText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoBgText",
           ru: "Фон стоит за вашим именем в профиле — его видит каждый, кто откроет страницу. Выберите один, меняйте когда хотите.",
           en: "The background sits behind your name on your profile, for anyone who opens it. Pick one, change it whenever.")
    }
    static func proDemoFrameTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoFrameTitle",
           ru: "6 рамок вокруг вашего аватара", en: "6 frames around your avatar")
    }
    static func proDemoFrameText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoFrameText",
           ru: "Рамка видна всюду, где видно вас: в ленте, в профиле, в комментариях. Меняйте когда хотите.",
           en: "The frame shows everywhere you do: in the feed, on your profile, in comments. Change it whenever.")
    }
    static func proDemoCarTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoCarTitle",
           ru: "8 фонов для вашей машины", en: "8 backgrounds for your car")
    }
    /// Фон машины виден в публичном гараже (`VehicleCardStyleWash`), в ленте —
    /// нет: `SocialFeedVehicle` его не несёт.
    static func proDemoCarText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoCarText",
           ru: "Карточка машины стоит в вашем гараже и в публичном профиле. Выберите фон, меняйте когда хотите.",
           en: "Your car card shows in your garage and on your public profile. Pick a background, change it whenever.")
    }
    /// Гараж пуст — состояние 3. Последняя фраза обязательна: без неё силуэт
    /// читается поломкой, а не примером.
    static func proDemoCarTextNoVehicle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoCarTextNoVehicle",
           ru: "Карточка машины стоит в вашем гараже и в публичном профиле. Пока машины нет, показываем пример.",
           en: "Your car card shows in your garage and on your public profile. There's no car yet, so this is an example.")
    }
    /// Чаевые ждут одобрения (Ask To Buy / банк): деньги ещё не списаны.
    static func tipsAwaitingApproval(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsAwaitingApproval",
           ru: "Ждём подтверждения покупки — спасибо!",
           en: "Waiting for the purchase to be approved — thank you!")
    }
    static func proDemoCarEmptyTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoCarEmptyTitle", ru: "Ваша машина", en: "Your car")
    }
    static func proDemoCarEmptySub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoCarEmptySub",
           ru: "появится здесь, когда добавите её в гараж",
           en: "will show up here once you add it to the garage")
    }
    static func proDemoLineTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoLineTitle",
           ru: "Ваш маршрут одним цветом", en: "Your route in one colour")
    }
    static func proDemoLineText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoLineText",
           ru: "Вместо градиента по скорости сплошная линия на карте каждой поездки. Видно только вам.",
           en: "A solid line on every trip\'s map instead of the speed gradient. Only you see it.")
    }
    static func proDemoLineTextNoTrips(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoLineTextNoTrips",
           ru: "Вместо градиента по скорости сплошная линия на карте каждой поездки. Пока поездок нет, показываем пример.",
           en: "A solid line on every trip\'s map instead of the speed gradient. No trips yet, so this is an example.")
    }
    static func proDemoManualTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoManualTitle",
           ru: "Дорога, которую приложение не видело", en: "The road the app never saw")
    }
    /// «Без опыта и значков» сказано ВСЛУХ и до покупки: вписанная поездка
    /// даёт километры, но не награды (правило 0.8.0), и узнать об этом после
    /// оплаты человек не должен.
    static func proDemoManualText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoManualText",
           ru: "Поставьте точки на карте, выберите день и машину. Поездка пойдёт в километры и на карту, без опыта и значков.",
           en: "Drop points on the map, pick a day and a car. The trip counts towards kilometres and the atlas, without XP or badges.")
    }
    /// Подпись под нарисованным превью. Обязательна: показать пример без неё
    /// значит соврать, что это его дорога.
    static func proDemoExample(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proDemoExample", ru: "Пример", en: "Example")
    }

    // MARK: - Куплено и контекстное предложение (0.8.4)

    static func proBoughtTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proBoughtTitle", ru: "Вы в PRO", en: "You\'re in PRO")
    }
    /// «Неделя бесплатно до 6 окт., потом 19,99 € в год» — обе половины
    /// обязательны: человек только что нажал «бесплатно», и когда начнутся
    /// списания, он должен прочитать здесь, а не в App Store.
    static func proBoughtTrial(
        _ lang: LanguageManager.Language, date: String, price: String
    ) -> String {
        tr(lang, "proBoughtTrial",
           ru: "Неделя бесплатно до {date}, потом {price} в год",
           en: "One week free until {date}, then {price} a year")
            .replacingOccurrences(of: "{date}", with: date)
            .replacingOccurrences(of: "{price}", with: price)
    }
    static func proBoughtPaid(_ lang: LanguageManager.Language, date: String) -> String {
        tr(lang, "proBoughtPaid",
           ru: "До {date}, продлится автоматически",
           en: "Until {date}, renews automatically")
            .replacingOccurrences(of: "{date}", with: date)
    }
    /// Где теперь искать купленное. Экран «Куплено» отвечает на «и что
    /// дальше»: без этой строки человек остаётся с подпиской и без дороги к
    /// ней.
    static func proBoughtText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proBoughtText",
           ru: "Фоны, рамки и цвет линии ждут в своих витринах. Вписанные поездки теперь можно добавлять из «Истории».",
           en: "Backgrounds, frames and the line colour are waiting in their showcases. Hand-entered trips can now be added from History.")
    }
    /// Значок PRO появляется у имени сам, и сказать об этом надо СРАЗУ: он
    /// виден чужим, а человек его не выбирал.
    static func proBoughtBadge(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proBoughtBadge",
           ru: "Значок PRO рядом с именем можно выключить в приватности",
           en: "The PRO badge next to your name can be turned off in Privacy")
    }
    static func proBoughtPickBg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proBoughtPickBg",
           ru: "Выбрать фон профиля", en: "Pick a profile background")
    }
    static func proBoughtPickFrame(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proBoughtPickFrame", ru: "Выбрать рамку аватара", en: "Pick an avatar frame")
    }
    static func proBoughtPickLine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proBoughtPickLine", ru: "Выбрать цвет линии", en: "Pick a route colour")
    }
    /// Купил из листа ручной поездки (состояние 36б) — возвращаемся к нему со
    /// всем набранным, а не на витрину и не в «Историю».
    static func proBoughtBackToTrip(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proBoughtBackToTrip",
           ru: "Вернуться к поездке", en: "Back to the trip")
    }

    /// M1 — десять поездок.
    static func proCtxM1Title(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxM1Title",
           ru: "Уже десять поездок. Профиль можно оформить",
           en: "Ten trips already. Your profile can have a look")
    }
    /// Рамка видна в ленте (`SocialAuthor.avatarFrame`), фон — только в профиле.
    static func proCtxM1Text(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxM1Text",
           ru: "8 фонов и 6 рамок в PRO: фон виден в профиле, рамка — ещё и в ленте",
           en: "8 backgrounds and 6 frames in PRO: backgrounds show on your profile, frames in the feed too")
    }
    /// M3 — месяц с приложением.
    static func proCtxM3Title(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxM3Title",
           ru: "Ваш маршрут может быть любого цвета",
           en: "Your route can be any colour")
    }
    static func proCtxM3Text(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxM3Text",
           ru: "6 сплошных цветов вместо градиента по скорости",
           en: "6 solid colours instead of the speed gradient")
    }
    /// M4 — подписка закончилась. Обещание «данные на месте» стоит ПЕРВЫМ
    /// делом: человек, потерявший подписку, боится потерять и поездки.
    static func proCtxM4Title(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxM4Title", ru: "PRO закончился", en: "PRO has ended")
    }
    static func proCtxM4Text(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxM4Text",
           ru: "Оформление сохранено и вернётся с подпиской, вписанные поездки на месте",
           en: "Your look is saved and comes back with the subscription; hand-entered trips stay")
    }
    static func proCtxMore(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxMore", ru: "Подробнее о PRO", en: "More about PRO")
    }
    static func proCtxRenew(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxRenew", ru: "Продлить", en: "Renew")
    }
    static func proCtxNotNow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "proCtxNotNow", ru: "Не сейчас", en: "Not now")
    }

    /// «Позже» — общая отсрочка.
    ///
    /// Отдельно от `proCtxNotNow` («Не сейчас») нарочно: у того есть ЦЕНА —
    /// два подряд дают паузу 90 дней, три выключают предложение навсегда. У
    /// «Позже» на экране «Куплено» цены нет вовсе, и один текст на два разных
    /// смысла однажды посчитал бы закрытие карточки за отказ.
    static func commonLater(_ lang: LanguageManager.Language) -> String {
        tr(lang, "commonLater", ru: "Позже", en: "Later")
    }

    // MARK: - Экран автомобиля (0.8.4)
    //
    // Слов здесь мало нарочно: читают их глазами, которые обязаны смотреть на
    // дорогу. Ни одного списка, ни одной истории, ни одной карты — только
    // «пишется ли моя поездка» и одна кнопка.

    /// Заголовок, пока пишется.
    static func carPlayRecordingTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayRecordingTitle", ru: "Записывается", en: "Recording")
    }
    static func carPlayPausedTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayPausedTitle", ru: "На паузе", en: "Paused")
    }
    /// Заголовок, когда не пишется. Имя приложения, а не «Готово к записи»:
    /// на экране автомобиля человек сначала узнаёт, ЧЬЁ это окно.
    static func carPlayIdleTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayIdleTitle", ru: "TripTrack", en: "TripTrack")
    }
    static func carPlayIdleBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayIdleBody",
           ru: "Поездка не записывается", en: "No trip is being recorded")
    }
    /// Командовать записью нечем: экран телефона ни разу не собрался.
    /// Говорится прямо — «Начать» здесь была бы кнопкой, которая ничего не
    /// делает.
    static func carPlayUnavailableBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayUnavailableBody",
           ru: "Откройте TripTrack на телефоне", en: "Open TripTrack on your phone")
    }

    static func carPlayDistance(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayDistance", ru: "Расстояние", en: "Distance")
    }
    static func carPlayTime(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayTime", ru: "Время", en: "Time")
    }
    static func carPlaySpeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlaySpeed", ru: "Скорость", en: "Speed")
    }

    /// Подпись КОРОТКАЯ нарочно: «Начать запись» выходило 20 знаков
    /// по-немецки и 25 по-французски, а `CPTextButton` такое обрезает. Объект
    /// при этом из контекста ясен — над кнопкой стоит «Ничего не пишется».
    static func carPlayStart(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayStart", ru: "Начать", en: "Start")
    }
    static func carPlayPause(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayPause", ru: "Пауза", en: "Pause")
    }
    static func carPlayResume(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayResume", ru: "Продолжить", en: "Resume")
    }
    /// «Завершить», а не «Стоп»: поездка при этом СОХРАНЯЕТСЯ, и слово должно
    /// говорить про исход, а не про нажатие.
    static func carPlayFinish(_ lang: LanguageManager.Language) -> String {
        tr(lang, "carPlayFinish", ru: "Завершить", en: "Finish")
    }

    // MARK: - Витрины оформления (0.8.4)
    //
    // Четыре витрины — фон профиля, рамка аватара, фон карточки машины, цвет
    // линии маршрута. Заголовки короткие нарочно: они стоят в шапке листа над
    // закреплённым превью, а не в списке настроек.

    static func showcaseBg(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseBg", ru: "Фон профиля", en: "Profile background")
    }
    static func showcaseFrame(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseFrame", ru: "Рамка аватара", en: "Avatar frame")
    }
    static func showcaseCar(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseCar", ru: "Площадка", en: "Platform")
    }
    static func showcaseLine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseLine", ru: "Линия маршрута", en: "Route line")
    }
    /// Заголовок группы. Число рядом с ним ВЫВОДИТСЯ из перечисления
    /// вариантов (`ProShowcaseKind.freeCount`), а не пишется в строке: в
    /// тексте оно однажды разошлось бы с сеткой под ним.
    static func showcaseFree(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseFree", ru: "Бесплатные", en: "Free")
    }
    /// «PRO» не переводится ни на один из тринадцати.
    static func showcasePro(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcasePro", ru: "PRO", en: "PRO")
    }
    static func showcaseDone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseDone", ru: "Готово", en: "Done")
    }
    /// Кнопка примерки, когда бесплатной недели человеку не положено.
    static func showcaseGetPro(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseGetPro", ru: "Оформить PRO", en: "Get PRO")
    }
    /// Карточка над сеткой, когда подписка кончилась (состояние 24). Первым
    /// делом — что выбор НЕ ПОТЕРЯН: человек, увидевший свой обычный фон,
    /// боится, что его настройку стёрли.
    static func showcaseExpiredTitle(
        _ lang: LanguageManager.Language, date: String
    ) -> String {
        tr(lang, "showcaseExpiredTitle",
           ru: "PRO закончился {date}", en: "PRO ended {date}")
            .replacingOccurrences(of: "{date}", with: date)
    }
    static func showcaseExpiredText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseExpiredText",
           ru: "Ваш выбор сохранён и вернётся с подпиской. Пока показывается обычный фон.",
           en: "Your choice is saved and comes back with the subscription. The regular one shows for now.")
    }
    /// Бесплатный вариант линии маршрута — единственный, у которого есть не
    /// имя собственное, а описание поведения.
    static func showcaseLineSpeed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseLineSpeed", ru: "По скорости", en: "By speed")
    }
    static func showcaseLineSpeedSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseLineSpeedSub",
           ru: "Зелёный, жёлтый и красный по темпу",
           en: "Green, yellow and red by pace")
    }

    // MARK: - Ручная поездка: отказ записи (0.8.4)
    //
    // Карточка, а не строка: у отказа есть ПРИЧИНА и есть ДЕЙСТВИЕ, и они
    // разные у двух случаев. Общее «не удалось» заставило бы человека с
    // кончившейся подпиской жать «Повторить», пока не устанет.

    /// Подписка кончилась, пока лист был открыт и заполнен (состояние 36а).
    static func manualFailedProTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualFailedProTitle",
           ru: "PRO закончился, пока лист был открыт",
           en: "PRO ended while this sheet was open")
    }
    /// «Точки, время и машина на месте» — обязательная половина: человек
    /// боится, что набранное пропадёт, и именно поэтому пейвол показывается
    /// ВТОРЫМ листом поверх, а не подменой содержимого.
    /// После покупки поездка сама не сохраняется: «Вернуться к поездке»
    /// закрывает витрину (`ProBoughtView`), и «Сохранить» жмут ещё раз.
    static func manualFailedProText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualFailedProText",
           ru: "Продлите и сохраните ещё раз — точки, время и машина на месте.",
           en: "Renew, then save again — points, time and car are kept.")
    }
    static func manualFailedDbTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualFailedDbTitle", ru: "Не удалось сохранить", en: "Couldn\'t save")
    }
    static func manualFailedDbText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualFailedDbText",
           ru: "Что-то с базой. Попробуйте ещё раз, набранное на месте.",
           en: "Something\'s wrong with the database. Try again, everything is kept.")
    }

    static func plusRestore(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plusRestore", ru: "Восстановить покупки", en: "Restore purchases")
    }
    static func plusTermsLink(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plusTermsLink", ru: "Условия", en: "Terms")
    }
    static func plusPrivacyLink(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plusPrivacyLink", ru: "Конфиденциальность", en: "Privacy")
    }


    /// Продукты не приехали. Это РЕЗУЛЬТАТ, а не ошибка (витрина без
    /// соглашения, продукт ещё не разъехался), и человеку он говорится
    /// словами, а не пустыми карточками с нулями.
    static func plusPricesUnavailable(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plusPricesUnavailable",
           ru: "Цены не загрузились — проверьте связь",
           en: "Prices didn't load — check your connection")
    }







    // MARK: - Донат (0.8.0)

    // MARK: - Чаевые (переименованы в 0.8.4)
    //
    // Три функции звались `tipTitle`/`tipSubtitle`/`tipThanks`, а дизайн даёт
    // восемь ключей под `tips.*`. Имена по ключу выходят обманчиво похожими
    // (`tipsTitle` против `tipTitle`), и держать обе пары значило бы держать
    // тринадцать языков мёртвой копии. Поэтому три ПЕРЕИМЕНОВАНЫ вместе со
    // своими строками во всех одиннадцати таблицах, пять добавлены.
    //
    // Чаевые отличаются от тарифа ВСЕМ: вход одной приглушённой строкой внизу
    // «Я», ни одного акцентного элемента, слова «ничего не откроется» на
    // самом листе, показ только по своему тапу. Видны всем с витриной — и с
    // PRO, и без.

    /// Вход внизу «Я». «Сказать спасибо», а не «Поддержать»: второе звучит
    /// как обязанность.
    /// Подпись строки «Сказать спасибо» в листе настроек — рядом с автором.
    ///
    /// Соседи в этой карточке («Написать автору», «Телеграм-канал») подписаны
    /// тем, ЧТО за ними, — и эта тоже. Главное сказать здесь то же, что
    /// скажет сам лист: взамен не даётся ничего.
    static func settingsTipsSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsTipsSub",
           ru: "Просто спасибо — ничего не откроется",
           en: "Just a thank you — nothing unlocks")
    }

    /// Одна строка на карточке итогов — там, где приложение только что
    /// показало человеку его дорогу.
    ///
    /// Сначала дать, потом тихо спросить: поэтому фраза говорит про ЭТУ
    /// дорогу, а не про приложение вообще, и не повторяет цифры, которые
    /// стоят выше на том же экране.
    static func tipMomentLine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipMomentLine",
           ru: "Если TripTrack пригодился в этой дороге — автору можно сказать спасибо",
           en: "If TripTrack helped on this drive, you can say thanks to the author")
    }
    static func tipsEntry(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsEntry",
           ru: "Сказать спасибо автору", en: "Say thanks to the author")
    }
    /// Заголовок листа. Не «Купить» и не «Поддержать»: покупкой это не
    /// является — доступа за ним нет никакого (правило Apple 3.1.1).
    static func tipsTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsTitle", ru: "Спасибо автору", en: "Thanks to the author")
    }
    /// Единственное обещание листа — что обещаний нет. Сказано СЛОВАМИ, и это
    /// требование Apple к донату, а не вежливость.
    /// Чаевые видит и подписчик PRO (`TipEntry`), поэтому не «всё бесплатно»:
    /// названо то, что бесплатно на самом деле — запись, Атлас, статистика.
    static func tipsText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsText",
           ru: "Это просто спасибо. Чаевые ничего не открывают и не меняют — запись поездок, Атлас и статистика бесплатны и так.",
           en: "It's just a thank you. A tip doesn't unlock or change anything — recording, Atlas and statistics are free anyway.")
    }
    /// Имена трёх уровней. Цену к ним печатает витрина Apple — своей здесь нет.
    static func tipsCoffee(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsCoffee", ru: "Кофе автору", en: "Coffee for the author")
    }
    static func tipsMeal(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsMeal", ru: "Обед автору", en: "Lunch for the author")
    }
    static func tipsFuel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsFuel",
           ru: "Бак бензина автору", en: "A tank of fuel for the author")
    }
    static func tipsThanks(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsThanks", ru: "Спасибо!", en: "Thank you!")
    }
    /// И ещё раз то же обещание, уже после списания: приложение остаётся
    /// бесплатным.
    /// Без «приложение останется бесплатным»: при платной подписке PRO это
    /// обещание, которое нечем подтвердить.
    static func tipsThanksText(_ lang: LanguageManager.Language) -> String {
        tr(lang, "tipsThanksText",
           ru: "Это очень поддерживает. Спасибо!",
           en: "That means a lot. Thank you!")
    }

    // MARK: - Косметика «Плюса» (0.8.0)
    /// Подпись значка «Плюс» для VoiceOver — сам значок это глиф
    /// без текста.
    static func plusBadgeLabel(_ lang: LanguageManager.Language) -> String {
        tr(lang, "plusBadgeLabel", ru: "Подписка PRO", en: "PRO subscriber")
    }
    /// «Обычный» — отсутствие косметики: без рамки, без фона
    /// карточки. Имена самих вариантов («Sunset», «Gold») — имена
    /// собственные и через таблицы не идут.
    static func cosmeticDefaultOption(_ lang: LanguageManager.Language) -> String {
        tr(lang, "cosmeticDefaultOption", ru: "Обычный", en: "Default")
    }
    /// Строка «Рамка аватара» в «Моём профиле».
    static func settingsAvatarFrame(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsAvatarFrame", ru: "Рамка аватара", en: "Avatar frame")
    }
    /// Строка «Фон карточки» в паспорте машины.
    static func settingsVehicleCardStyle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsVehicleCardStyle", ru: "Площадка", en: "Platform")
    }

    /// Подпись под пикером фона карточки: где именно он виден.
    /// Под витриной фона и рамки, пока человек не вошёл: выбор работает у
    /// него, а другим уезжает только с профилем.
    static func showcaseVisibleAfterSignIn(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseVisibleAfterSignIn",
           ru: "Сейчас это видите только вы. Другие увидят после входа в аккаунт.",
           en: "Only you see this for now. Others will see it once you sign in.")
    }
    /// Под витриной карточки машины без облака: гараж уезжает только с ним.
    static func showcaseVisibleAfterSync(_ lang: LanguageManager.Language) -> String {
        tr(lang, "showcaseVisibleAfterSync",
           ru: "Сейчас это видите только вы. Другие увидят после входа и включения синхронизации.",
           en: "Only you see this for now. Others will see it once you sign in and turn on sync.")
    }
    static func vehicleCardStylePickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "vehicleCardStylePickerFootnote",
           ru: "Фон видно на карточке этой машины — в гараже и в публичном профиле.",
           en: "The background shows on this vehicle's card — in your garage and in your public profile.")
    }
    /// Строка «Линия маршрута» в «Единицах и формате».
    static func settingsRouteLine(_ lang: LanguageManager.Language) -> String {
        tr(lang, "settingsRouteLine", ru: "Линия маршрута", en: "Route line")
    }
    /// Бесплатный вариант линии — тот самый градиент
    /// скорости, который рисовался всегда. Описывает ПОВЕДЕНИЕ, поэтому
    /// переводится, в отличие от имён цветов.
    static func routeLineSpeedGradient(_ lang: LanguageManager.Language) -> String {
        tr(lang, "routeLineSpeedGradient", ru: "Градиент скорости", en: "Speed gradient")
    }
    /// Подпись под пикером линии: выбор локальный и на чужие
    /// глаза не попадает.
    /// Цвет — локальная настройка (`RouteLineStyle.currentUIColor`): красит и
    /// чужие маршруты на этом экране, а у других ваши остаются прежними.
    static func routeLinePickerFootnote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "routeLinePickerFootnote", ru: "Цвет меняется только у вас на экране, в том числе на чужих маршрутах. Другие видят ваши маршруты как обычно.", en: "The colour changes only on your screen, including on other people's routes. Others see your routes as usual.")
    }
    /// Тумблер «Значок «Плюс»» в «Приватности».
    static func privacyPlusBadgeTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyPlusBadgeTitle", ru: "Значок PRO", en: "PRO badge")
    }
    /// Подпись под тумблером: где именно значок показывается.
    static func privacyPlusBadgeSub(_ lang: LanguageManager.Language) -> String {
        tr(lang, "privacyPlusBadgeSub", ru: "Показывать значок рядом с именем — в ленте, в профиле и в комментариях.", en: "Show the badge next to your name in the feed, on your profile and in comments.")
    }

    // MARK: - Ручная поездка (0.8.0)

    /// Пункт меню и заголовок листа. «Вписать», а не «Добавить»: добавляют
    /// новое, а вписывают то, что уже было, — поездку, которую забыли
    /// записать.
    static func manualTripEntry(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripEntry", ru: "Вписать поездку", en: "Add a past trip")
    }

    /// Подзаголовок листа — одной строкой объясняет, что получится.
    static func manualTripSubtitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripSubtitle",
           ru: "Маршрут по дорогам между точками. Без GPS и без наград.",
           en: "A route along the roads between your points. No GPS, no rewards.")
    }

    /// Поле «откуда».
    static func manualTripFrom(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripFrom", ru: "Откуда", en: "From")
    }

    /// Поле «куда».
    static func manualTripTo(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripTo", ru: "Куда", en: "To")
    }

    /// Промежуточная точка — «через».
    static func manualTripVia(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripVia", ru: "Через", en: "Via")
    }

    /// Кнопка «добавить промежуточную точку». Пропадает на потолке в три
    /// точки — нажатие, которое ничего не делает, хуже отсутствующего.
    static func manualTripAddVia(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripAddVia", ru: "Добавить точку", en: "Add a stop")
    }

    /// Подсказка в поле поиска.
    static func manualTripSearchHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripSearchHint", ru: "Город, улица, место", en: "City, street, place")
    }

    /// Заголовок над датой и временем старта.
    static func manualTripStart(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripStart", ru: "Выехали", en: "Departed")
    }

    /// Заголовок над длительностью.
    static func manualTripDuration(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripDuration", ru: "В пути", en: "Time on the road")
    }

    /// Строка под длительностью: сколько Apple насчитала по этому маршруту.
    /// Число приходит уже собранным — единицу времени печатает вызывающий.
    static func manualTripSuggestedTime(_ lang: LanguageManager.Language, time: String) -> String {
        tr(lang, "manualTripSuggestedTime",
           ru: "По дорогам примерно {time}", en: "About {time} by road")
            .replacingOccurrences(of: "{time}", with: time)
    }

    /// Кнопка создания.
    static func manualTripCreate(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripCreate", ru: "Создать поездку", en: "Create trip")
    }

    /// Пока считается маршрут.
    static func manualTripRouting(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripRouting", ru: "Строим маршрут…", en: "Building the route…")
    }

    /// Дороги между точками нет.
    static func manualTripErrorNoRoute(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripErrorNoRoute",
           ru: "Между этими точками нет автомобильной дороги",
           en: "There is no road route between these points")
    }

    /// Сети нет — единственная ошибка, которую стоит повторить той же кнопкой.
    static func manualTripErrorOffline(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripErrorOffline",
           ru: "Без связи маршрут не построить. Попробуйте ещё раз",
           en: "The route needs a connection. Try again")
    }

    /// Дорога длиннее, чем помещается в одну поездку. Стоит рядом с
    /// выключенной кнопкой: молча выключенная кнопка — мёртвая кнопка.
    static func manualTripErrorTooLong(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripErrorTooLong",
           ru: "Слишком длинный маршрут для одной поездки",
           en: "This route is too long for a single trip")
    }

    /// Всё остальное. Текст Apple сюда не попадает — он на языке системы.
    static func manualTripErrorFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripErrorFailed",
           ru: "Не удалось построить маршрут", en: "Could not build the route")
    }

    /// Конец поездки уехал в будущее: старт в прошлом, а длительность такая,
    /// что финиш ещё не наступил. Стоит рядом с выключенной кнопкой — как
    /// `manualTripErrorTooLong`, и по той же причине.
    static func manualTripErrorEndsLater(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripErrorEndsLater",
           ru: "Поездка ещё не закончилась. Сдвиньте начало или убавьте время",
           en: "This trip has not ended yet. Move the start or shorten it")
    }



    /// Пометка на карточке и на экране поездки. Короткая нарочно: она стоит в
    /// строке рядом с датой, а не отдельным блоком.
    static func manualTripBadge(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripBadge", ru: "Вписана рукой", en: "Added by hand")
    }

    // MARK: - Редизайн 20 сен 2026: чипы, кнопка-итог, тост после записи

    /// Чип «Дом» над полями точек.
    static func manualTripChipHome(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripChipHome", ru: "Дом", en: "Home")
    }



    /// Заголовок тоста после успешной записи.
    static func manualTripSuccessMessage(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripSuccessMessage", ru: "Поездка добавлена", en: "Trip added")
    }

    /// Первая кнопка тоста.
    /// Строка списка точек: поставить точку пальцем по карте.
    static func manualTripPointOnMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripPointOnMap", ru: "Указать на карте", en: "Pick on the map")
    }
    /// Подсказка над картой, пока точку ставят пальцем.
    static func manualTripTapMapHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripTapMapHint", ru: "Коснитесь точки на карте", en: "Tap a spot on the map")
    }
    /// Действие тоста «Поездка добавлена» — вписать обратную дорогу тем же
    /// листом, с концами наоборот. Одно короткое слово: тост — пилюля.
    static func manualTripReturnShort(_ lang: LanguageManager.Language) -> String {
        tr(lang, "manualTripReturnShort", ru: "Обратно", en: "Return trip")
    }


    // MARK: - Экспорт GPX и CSV (0.8.0)

    /// Пункт меню «…» на экране СВОЕЙ поездки.
    static func exportGPX(_ lang: LanguageManager.Language) -> String {
        tr(lang, "exportGPX", ru: "Экспорт GPX", en: "Export GPX")
    }

    /// Пункт меню «…» на экране СВОЕЙ поездки, сразу под «Экспорт GPX».
    static func exportCSV(_ lang: LanguageManager.Language) -> String {
        tr(lang, "exportCSV", ru: "Экспорт CSV", en: "Export CSV")
    }

    /// Тост: нет точек трека, или файл не записался. Общий для GPX и CSV —
    /// оба пути роняются одинаково, и различать причину человеку незачем.
    static func exportFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "exportFailed", ru: "Не удалось экспортировать", en: "Export failed")
    }

    /// Постер «Атласа» не собрался: снимок карты не приехал.
    ///
    /// Молчать здесь нельзя. Лист «Поделиться» всё равно откроется — в нём
    /// останется одна строка про открытые километры, — и человек решит, что
    /// кнопка ровно это и делает. Ровно так и решил владелец 23 сентября.
    static func posterFailed(_ lang: LanguageManager.Language) -> String {
        tr(lang, "posterFailed",
           ru: "Картинка не собралась — уходит только текст",
           en: "The picture didn't come together — sharing text only")
    }

    // MARK: - Дом и приватная зона (0.8.2)

    /// Строка в листе «Вид карты», ведущая в настройку дома.
    static func homeRow(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeRow", ru: "Дом на карте", en: "Home on the map")
    }
    /// Подзаголовок той же строки, когда дома ещё нет.
    static func homeNotSet(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeNotSet", ru: "Не задан", en: "Not set")
    }
    static func homeSheetTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeSheetTitle", ru: "Дом", en: "Home")
    }
    /// Единственная подсказка на пустой карте настройки: дом ставится
    /// пальцем, и сказать об этом больше негде.
    static func homePlaceHint(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homePlaceHint",
           ru: "Нажмите на карту, чтобы поставить дом",
           en: "Tap the map to place your home")
    }
    static func homeShowOnMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeShowOnMap", ru: "Показывать на карте", en: "Show on the map")
    }
    /// Обещание, которое обязано быть правдой: дом никуда не уезжает.
    static func homeVisibleOnlyToYou(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeVisibleOnlyToYou", ru: "Виден только вам", en: "Only you can see it")
    }
    static func homeHiddenOnMap(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeHiddenOnMap", ru: "Скрыт на карте", en: "Hidden on the map")
    }
    static func homeRadiusTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeRadiusTitle", ru: "Радиус", en: "Radius")
    }
    static func homeZoneTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeZoneTitle", ru: "Приватная зона", en: "Private zone")
    }
    static func homeZoneToggle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeZoneToggle",
           ru: "Скрывать дом в публичных поездках",
           en: "Hide home in public trips")
    }
    /// Человек читает это ДО нажатия, а не после: включение заводит
    /// переотправку всех уже опубликованных поездок, и умолчать об этом
    /// значило бы сделать за него работу, о которой он не просил.
    /// Обрезка — для отправок с этого момента. Переотправляются только
    /// публичные (`HomePrivacyResync`); приватные, уже выгруженные облаком,
    /// лежат на сервере целиком до первой правки — «не уезжает» обещало больше.
    static func homeZoneNote(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeZoneNote",
           ru: "Внутри круга трек больше не отправляется на сервер. Уже опубликованные поездки будут отправлены заново — обрезанными, а если зону выключить, то целиком. Приватные поездки, уже загруженные синхронизацией, обрежутся при следующей правке.",
           en: "Inside the circle the track is no longer sent to the server. Trips you've published will be sent again — trimmed, and whole if you turn the zone off. Private trips already uploaded by sync are trimmed at their next edit.")
    }
    /// Короткая подпись зоны для строки в листе вида карты: «зона 500 м».
    static func homeZoneShort(_ lang: LanguageManager.Language, radius: String) -> String {
        tr(lang, "homeZoneShort", ru: "зона {radius}", en: "zone {radius}")
            .replacingOccurrences(of: "{radius}", with: radius)
    }
    static func homeRemove(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeRemove", ru: "Убрать дом", en: "Remove home")
    }
    static func homeRemoveTitle(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeRemoveTitle", ru: "Убрать дом?", en: "Remove home?")
    }
    /// Когда зона выключена: убирается только точка, на сервер ничего не уходит.
    static func homeRemoveBodyNoZone(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeRemoveBodyNoZone",
           ru: "Точка дома сотрётся с этого телефона. На сервер при этом ничего не отправится.",
           en: "The home point is erased from this phone. Nothing is sent to the server.")
    }
    static func homeRemoveBody(_ lang: LanguageManager.Language) -> String {
        tr(lang, "homeRemoveBody",
           ru: "Приватная зона перестанет работать, и публичные поездки будут отправлены заново — целиком.",
           en: "The private zone stops working, and your public trips will be sent again — whole.")
    }
}

// Garage flow 1 (0.9.1). Catalog acceleration is always 0–100 km/h.
extension AppStrings {
    static func vehicleFinishGloss(_ l: LanguageManager.Language) -> String {
        tr(l, "vehicleFinishGloss", ru: "Глянец", en: "Gloss")
    }
    static func vehicleFinishMatte(_ l: LanguageManager.Language) -> String {
        tr(l, "vehicleFinishMatte", ru: "Матовый", en: "Matte")
    }
    static func vehicleFinishPearl(_ l: LanguageManager.Language) -> String {
        tr(l, "vehicleFinishPearl", ru: "Перламутр", en: "Pearl")
    }
    static func vehicleFinishChrome(_ l: LanguageManager.Language) -> String {
        tr(l, "vehicleFinishChrome", ru: "Хром", en: "Chrome")
    }
    static func garageFinish(_ l: LanguageManager.Language) -> String {
        tr(l, "garageFinish", ru: "Покрытие", en: "Finish")
    }
    static func garageTags(_ l: LanguageManager.Language) -> String {
        tr(l, "garageTags", ru: "Доработки на карточке", en: "Card tags")
    }
    static func garageTagsHint(_ l: LanguageManager.Language) -> String {
        tr(l, "garageTagsHint", ru: "До трёх коротких слов — их видно на карточке машины.", en: "Up to three short tags, visible on the car card.")
    }
    static func garageDrive2Title(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2Title", ru: "Бортжурнал на DRIVE2", en: "Logbook on DRIVE2")
    }
    static func garageDrive2Connect(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2Connect", ru: "Привязать бортжурнал DRIVE2", en: "Link a DRIVE2 logbook")
    }
    static func garageDrive2Help(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2Help", ru: "В DRIVE2 откройте эту машину → «Поделиться» → «Скопировать ссылку» и вставьте её сюда.", en: "In DRIVE2, open this car → Share → Copy link, then paste it here.")
    }
    static func garageDrive2Field(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2Field", ru: "Ссылка на машину", en: "Car link")
    }
    static func garageDrive2Valid(_ l: LanguageManager.Language, make: String, model: String) -> String {
        tr(l, "garageDrive2Valid", ru: "✓ Ссылка на машину: {make} · {model}", en: "✓ Car link: {make} · {model}").replacingOccurrences(of: "{make}", with: make).replacingOccurrences(of: "{model}", with: model)
    }
    static func garageDrive2Hint(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2Hint", ru: "Нужна ссылка на страницу машины в DRIVE2: drive2.ru/r/…", en: "Use a DRIVE2 car-page link: drive2.ru/r/…")
    }
    static func garageDrive2PublicNote(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2PublicNote", ru: "Кнопку «Бортжурнал на DRIVE2» увидят все, кому видна эта машина.", en: "Everyone who can see this car will see the DRIVE2 logbook button.")
    }
    static func garageDrive2LocalNote(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2LocalNote", ru: "Ссылка останется на этом телефоне. Чтобы показать её другим, войдите в аккаунт и включите облачную синхронизацию.", en: "The link stays on this phone. Sign in and enable cloud sync to show it to others.")
    }
    static func garageDrive2Unlink(_ l: LanguageManager.Language) -> String {
        tr(l, "garageDrive2Unlink", ru: "Отвязать", en: "Unlink")
    }
    static func garageMileage(_ l: LanguageManager.Language) -> String {
        tr(l, "garageMileage", ru: "Пробег", en: "Mileage")
    }
    static func garageOnOdometer(_ l: LanguageManager.Language) -> String {
        tr(l, "garageOnOdometer", ru: "на одометре", en: "on the odometer")
    }
    static func garageTracked(_ l: LanguageManager.Language, distance: String) -> String {
        tr(l, "garageTracked", ru: "С TripTrack — {distance}", en: "With TripTrack — {distance}").replacingOccurrences(of: "{distance}", with: distance)
    }
    static func garageTripPhotos(_ l: LanguageManager.Language) -> String {
        tr(l, "garageTripPhotos", ru: "Фото из поездок", en: "Trip photos")
    }
    static func garagePlatform(_ l: LanguageManager.Language) -> String {
        tr(l, "garagePlatform", ru: "Площадка", en: "Platform")
    }
    static func garagePower(_ l: LanguageManager.Language, value: String) -> String {
        tr(l, "garagePower", ru: "{value} л.с.", en: "{value} hp").replacingOccurrences(of: "{value}", with: value)
    }
    static func garageAcceleration(_ l: LanguageManager.Language, value: String) -> String {
        tr(l, "garageAcceleration", ru: "0–100 за {value} с", en: "0–100 km/h {value} s").replacingOccurrences(of: "{value}", with: value)
    }
    static func garageTransmission(_ l: LanguageManager.Language, kind: String) -> String {
        switch kind {
        case "manual": return tr(l, "garageTransmissionManual", ru: "МКПП", en: "MT")
        case "automatic": return tr(l, "garageTransmissionAutomatic", ru: "АКПП", en: "AT")
        case "cvt": return tr(l, "garageTransmissionCvt", ru: "Вариатор", en: "CVT")
        case "amt": return tr(l, "garageTransmissionAmt", ru: "Робот", en: "AMT")
        case "dct": return tr(l, "garageTransmissionDct", ru: "Робот", en: "DCT")
        default: return ""
        }
    }
}

extension AppStrings {
    static func garageGearbox(_ l: LanguageManager.Language, kind: String, gears: Int?) -> String {
        guard let gears else { return garageTransmission(l, kind: kind) }
        return tr(l, "garageGearbox", ru: "{type} {gears}", en: "{type}{gears}")
            .replacingOccurrences(of: "{type}", with: garageTransmission(l, kind: kind))
            .replacingOccurrences(of: "{gears}", with: String(gears))
    }
}

// MARK: - Smart Feed (0.9.7)

extension AppStrings {
    static func feedSegmentInteresting(_ l: LanguageManager.Language) -> String {
        tr(l, "feedSegmentInteresting", ru: "Интересное", en: "Discover")
    }
    static func privacyProfileAndFollowers(_ l: LanguageManager.Language) -> String {
        tr(l, "privacyProfileAndFollowers", ru: "Профиль и подписки", en: "Profile & followers")
    }
    static func privacyProfileAndFollowersHint(_ l: LanguageManager.Language) -> String {
        tr(l, "privacyProfileAndFollowersHint",
           ru: "Видно в профиле, гараже и у подписчиков, но не в «Интересном»",
           en: "Shown in your profile, garage and to followers, not in Discover")
    }
    static func privacyProfileAndDiscovery(_ l: LanguageManager.Language) -> String {
        tr(l, "privacyProfileAndDiscovery", ru: "Профиль и рекомендации", en: "Profile & Discover")
    }
    static func privacyProfileAndDiscoveryHint(_ l: LanguageManager.Language) -> String {
        tr(l, "privacyProfileAndDiscoveryHint",
           ru: "Видно в профиле, у подписчиков и в ленте «Интересное»",
           en: "Shown in your profile, to followers and in Discover")
    }
    static func privacyProfileAndFollowersFootnote(_ l: LanguageManager.Language) -> String {
        tr(l, "privacyProfileAndFollowersFootnote",
           ru: "В режиме «Профиль и подписки» поездка остаётся публичной в вашем профиле и по ссылке — она лишь не попадает в общие рекомендации.",
           en: "In Profile & followers, the trip remains public on your profile and via link — it is only excluded from Discover.")
    }
    static func feedCursorExpiredTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "feedCursorExpiredTitle", ru: "Лента обновилась", en: "Feed updated")
    }
    static func feedCursorExpiredAction(_ l: LanguageManager.Language) -> String {
        tr(l, "feedCursorExpiredAction", ru: "Обновить", en: "Refresh")
    }
    static func summaryRoutineSavedTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "summaryRoutineSavedTitle", ru: "Сохранено в дневник", en: "Saved to your journal")
    }
    static func summaryRoutineSavedHint(_ l: LanguageManager.Language) -> String {
        tr(l, "summaryRoutineSavedHint",
           ru: "Видно только вам. При желании можно открыть для профиля или ленты.",
           en: "Visible only to you. You can share it to your profile or feed anytime.")
    }
    static func summaryShareAction(_ l: LanguageManager.Language) -> String {
        tr(l, "summaryShareAction", ru: "Поделиться", en: "Share")
    }
    static func summaryEventNudgeTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "summaryEventNudgeTitle",
           ru: "Добавьте пару слов о поездке",
           en: "Add a few words about the drive")
    }
    static func summaryVisibilityLabel(_ l: LanguageManager.Language) -> String {
        tr(l, "summaryVisibilityLabel", ru: "Кто увидит поездку", en: "Who can see this trip")
    }
    static func journeyPublishIncludeDiscovery(_ l: LanguageManager.Language) -> String {
        tr(l, "journeyPublishIncludeDiscovery",
           ru: "Показывать в «Интересном»",
           en: "Show in Discover")
    }
    static func journeyPublishIncludeDiscoveryHint(_ l: LanguageManager.Language) -> String {
        tr(l, "journeyPublishIncludeDiscoveryHint",
           ru: "Если выключить, поездки откроются только в профиле и у подписчиков",
           en: "When off, trips appear only on your profile and to followers")
    }

    static func visibilityTitle(_ visibility: TripVisibility, _ l: LanguageManager.Language) -> String {
        switch visibility {
        case .onlyMe: return privacyOnlyMe(l)
        case .profileAndFollowers: return privacyProfileAndFollowers(l)
        case .profileAndDiscovery: return privacyProfileAndDiscovery(l)
        }
    }

    static func visibilityHint(_ visibility: TripVisibility, _ l: LanguageManager.Language) -> String {
        switch visibility {
        case .onlyMe: return privacyOnlyMeHint(l)
        case .profileAndFollowers: return privacyProfileAndFollowersHint(l)
        case .profileAndDiscovery: return privacyProfileAndDiscoveryHint(l)
        }
    }
}
