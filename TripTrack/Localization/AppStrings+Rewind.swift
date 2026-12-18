import Foundation

extension AppStrings {
    static func rewind2026TitleLive(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TitleLive",
           ru: "Ваш 2026 год",
           en: "Your 2026 so far")
    }

    static func rewind2026TitleFinal(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TitleFinal",
           ru: "Итоги 2026 года",
           en: "2026 in review")
    }

    static func rewind2026BannerSubZero(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026BannerSubZero",
           ru: "С новостями и письмом от Никиты",
           en: "A letter from Nikita and news for next year")
    }

    static func rewind2026BannerOpen(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026BannerOpen",
           ru: "Смотреть",
           en: "Watch")
    }

    static func rewind2026StatsRowSub(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026StatsRowSub",
           ru: "Вспомнить этот год в TripTrack",
           en: "Look back on your year in TripTrack")
    }

    static func rewind2026CoverHelloAnon(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CoverHelloAnon",
           ru: "Ваш 2026 год",
           en: "Your 2026")
    }

    static func rewindFirstDrive(_ l: LanguageManager.Language, date: String) -> String {
        tr(l, "rewindFirstDrive",
           ru: "Помните, куда вы ехали {date}? С этой поездки начался ваш год в TripTrack.",
           en: "Remember where you went on {date}? That was your first trip of the year in TripTrack.")
            .replacingOccurrences(of: "{date}", with: date)
    }

    static func rewind2026CoverSubZero(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CoverSubZero",
           ru: "Хочу показать, куда в этом году ездили с TripTrack, и рассказать, что я задумал на следующий.",
           en: "Here’s how far people went with TripTrack this year and what I’m planning next.")
    }

    static func rewind2026NumbersEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026NumbersEyebrow",
           ru: "За 2026 год вы проехали",
           en: "You travelled")
    }

    static func rewindStreak(_ l: LanguageManager.Language, days: String) -> String {
        tr(l, "rewindStreak",
           ru: "Вы ездили {days}.",
           en: "Your longest streak was {days}.")
            .replacingOccurrences(of: "{days}", with: days)
    }

    static func rewind2026MapTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026MapTitle",
           ru: "Ваш Атлас за год",
           en: "Your year on the map")
    }

    static func rewind2026TimelapseCTA(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TimelapseCTA",
           ru: "Как открывалась карта",
           en: "Watch your map unfold")
    }

    static func rewind2026TimelapseNote(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TimelapseNote",
           ru: "Зона дома и скрытые участки вырезаны.",
           en: "Your home zone and hidden sections are left out.")
    }

    static func rewind2026LongestTripLabel(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026LongestTripLabel",
           ru: "Самая длинная поездка",
           en: "Longest trip")
    }

    static func rewindRemember(_ l: LanguageManager.Language, date: String) -> String {
        tr(l, "rewindRemember",
           ru: "{date}",
           en: "{date}")
            .replacingOccurrences(of: "{date}", with: date)
    }

    static func rewind2026VehicleOfYear(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026VehicleOfYear",
           ru: "Ваша машина года",
           en: "Your most driven vehicle")
    }

    static func rewind2026NightTripsFact(_ l: LanguageManager.Language, count: Int) -> String {
        tr(l, "rewind2026NightTripsFact",
           ru: "За весь год ночных выездов было {count}.",
           en: "Across all vehicles, you set off at night {count} times.")
            .replacingOccurrences(of: "{count}", with: count.formatted(.number.locale(l.locale)))
    }

    static func rewind2026GiftEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftEyebrow",
           ru: "Это вам на память",
           en: "A little keepsake for you")
    }

    static func rewind2026GiftTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftTitle",
           ru: "Ветеран 2026",
           en: "2026 Veteran")
    }

    static func rewind2026GiftSubtitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftSubtitle",
           ru: "Я сделал этот значок для тех, кто уже ездил с TripTrack в 2026 году.",
           en: "I made this badge for everyone who logged a trip in 2026.")
    }

    static func rewind2026GiftUnlockedPill(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftUnlockedPill",
           ru: "Уже в вашем профиле",
           en: "In your profile")
    }

    static func rewind2026CommunityHeading(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CommunityHeading",
           ru: "Вместе мы проехали",
           en: "Together we travelled")
    }

    static func rewind2026CommunityEarth(_ l: LanguageManager.Language, laps: String) -> String {
        tr(l, "rewind2026CommunityEarth",
           ru: "Это примерно {laps} оборота вокруг Земли.",
           en: "That’s about {laps} trips around the Earth.")
            .replacingOccurrences(of: "{laps}", with: laps)
    }

    static func rewindCommunitySnapshot(_ l: LanguageManager.Language, people: Int, trips: Int, regions: Int) -> String {
        tr(l, "rewindCommunitySnapshot",
           ru: "К 18 декабря в TripTrack было {people} пользователей. В облаке сохранилось {trips} поездок по {regions} регионам.",
           en: "By December 18, {people} people had joined TripTrack. The cloud held {trips} trips across {regions} regions.")
            .replacingOccurrences(of: "{people}", with: people.formatted(.number.locale(l.locale)))
            .replacingOccurrences(of: "{trips}", with: trips.formatted(.number.locale(l.locale)))
            .replacingOccurrences(of: "{regions}", with: regions.formatted(.number.locale(l.locale)))
    }

    static func rewind2026PlansTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlansTitle",
           ru: "Планы на 2027 год",
           en: "My plans for 2027")
    }

    static func rewindPlansBody(_ l: LanguageManager.Language) -> String {
        tr(l, "rewindPlansBody",
           ru: "Хочу, чтобы перед поездкой в горы вы могли скачать карту дома и открыть её на перевале, где уже не ловит связь. За офлайн-карты возьмусь в новом году.",
           en: "I’ll be working on offline maps. I want you to be able to download a map before heading into the mountains and use it after you lose signal.")
    }

    static func rewindMorePlans(_ l: LanguageManager.Language) -> String {
        tr(l, "rewindMorePlans",
           ru: "Все планы на год",
           en: "All plans for 2027")
    }

    static func rewind2026PlanRelease100(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanRelease100",
           ru: "Выпустить 1.0 с одними и теми же функциями на iPhone и Android",
           en: "Bring the same features to iPhone and Android for 1.0")
    }

    static func rewind2026PlanOfflineMaps(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanOfflineMaps",
           ru: "Дать возможность скачивать карты заранее",
           en: "Download maps before you leave")
    }

    static func rewind2026PlanCarPlay(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanCarPlay",
           ru: "Вывести TripTrack на экран машины через CarPlay и Android Auto",
           en: "Bring TripTrack to CarPlay and Android Auto")
    }

    static func rewind2026PlanClubs(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanClubs",
           ru: "Сделать клубы и показать на карте всех, кто едет с вами на других машинах",
           en: "Start clubs and see your convoy on the map")
    }

    static func rewind2026PlanAnalytics(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanAnalytics",
           ru: "Показывать в статистике, сколько уходит на машину и её обслуживание",
           en: "Track what you spend on your vehicle and maintenance")
    }

    static func rewind2026PlanProWeb(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanProWeb",
           ru: "Добавить функции в PRO и открыть больше возможностей на сайте",
           en: "Add more to PRO and the website")
    }

    static func rewind2026PlanWebOnly(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanWebOnly",
           ru: "Дать возможность работать с поездками и на сайте",
           en: "Do more with your trips on the website")
    }

    static func rewind2026PlansMore(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlansMore",
           ru: "А чего вам больше всего не хватает в TripTrack? Напишите мне, пожалуйста.",
           en: "What’s missing from TripTrack for you? I’d love to hear from you.")
    }

    static func rewind2026ThanksTitlePersonal(_ l: LanguageManager.Language, name: String) -> String {
        tr(l, "rewind2026ThanksTitlePersonal",
           ru: "{name}, с Новым годом!",
           en: "Happy New Year, {name}!")
            .replacingOccurrences(of: "{name}", with: name)
    }

    static func rewind2026HappyNewYear(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026HappyNewYear",
           ru: "С Новым годом!",
           en: "Happy New Year!")
    }

    static func rewindLetter(_ l: LanguageManager.Language) -> String {
        tr(l, "rewindLetter",
           ru: "Спасибо, что в этом году брали TripTrack с собой в дорогу!",
           en: "Thank you for taking TripTrack along. It means a lot to me that you travel with an app I built.")
    }

    static func rewind2026ThanksBodyGeneric(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ThanksBodyGeneric",
           ru: "Спасибо, что заглянули в TripTrack. Надеюсь, в новом году нам доведётся куда-нибудь съездить вместе.",
           en: "Thanks for stopping by TripTrack. I hope we get to travel together next year.")
    }

    static func rewindWish(_ l: LanguageManager.Language) -> String {
        tr(l, "rewindWish",
           ru: "Пусть в новом году на ваше «надо бы как-нибудь съездить» почаще отвечают «а давай в субботу?»",
           en: "I hope that next year, when you say “We should go there someday,” you hear “How about Saturday?” more often.")
    }

    static func rewind2026ThanksSignature(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ThanksSignature",
           ru: "Никита, автор TripTrack",
           en: "Nikita, creator of TripTrack")
    }

    static func rewind2026ShareEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ShareEyebrow",
           ru: "Поделиться итогами",
           en: "Share your year")
    }

    static func rewind2026PosterTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PosterTitle",
           ru: "Мой год в пути",
           en: "My year on the road")
    }

    static func rewind2026SaveButton(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026SaveButton",
           ru: "Сохранить",
           en: "Save")
    }

    static func rewind2026SavedToast(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026SavedToast",
           ru: "Постер сохранён в Фото",
           en: "Poster saved to Photos")
    }

    static func rewind2026RateButton(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026RateButton",
           ru: "Оценить TripTrack",
           en: "Rate TripTrack")
    }

    static func rewind2026SupportButton(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026SupportButton",
           ru: "Поддержать автора",
           en: "Support the creator")
    }

    static func rewind2026Close(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026Close",
           ru: "Готово",
           en: "Done")
    }

    static func rewindReplay(_ l: LanguageManager.Language) -> String {
        tr(l, "rewindReplay",
           ru: "Смотреть сначала",
           en: "Watch again")
    }

    static func rewindPrivateQuestion(_ l: LanguageManager.Language) -> String {
        tr(l, "rewindPrivateQuestion",
           ru: "Оставить на постере личные маршруты?",
           en: "Keep private routes on the poster?")
    }

    static func rewindPrivateRoutes(_ l: LanguageManager.Language) -> String {
        tr(l, "rewindPrivateRoutes",
           ru: "Показать и личные маршруты",
           en: "Include private routes")
    }

    static func rewindCountryNoun(_ lang: LanguageManager.Language, _ n: Int) -> String {
        switch lang {
        case .ru: return plural(lang, n, one: "страна", few: "страны", many: "стран")
        case .en: return plural(lang, n, one: "country", many: "countries")
        case .de: return plural(lang, n, one: "Land", many: "Länder")
        case .es: return plural(lang, n, one: "país", many: "países")
        case .fr: return plural(lang, n, one: "pays", many: "pays")
        case .it: return plural(lang, n, one: "paese", many: "paesi")
        case .pl: return plural(lang, n, one: "kraj", few: "kraje", many: "krajów")
        case .id: return "negara"
        case .tr: return "ülke"
        case .fil: return "bansa"
        case .uk: return plural(lang, n, one: "країна", few: "країни", many: "країн")
        case .kk: return "ел"
        case .pt: return plural(lang, n, one: "país", many: "países")
        }
    }
}
