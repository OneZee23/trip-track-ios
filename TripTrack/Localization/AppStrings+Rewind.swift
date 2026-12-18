import Foundation

extension AppStrings {
    // MARK: - Rewind 2026 Banner & Entry

    static func rewind2026BannerEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026BannerEyebrow", ru: "ИТОГИ ГОДА", en: "YEAR IN REVIEW")
    }

    static func rewind2026TitleLive(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TitleLive", ru: "Твой 2026 на сегодня", en: "Your 2026 so far")
    }

    static func rewind2026TitleFinal(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TitleFinal", ru: "Итоги 2026 года", en: "2026 Rewind")
    }

    static func rewind2026BannerSubZero(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026BannerSubZero", ru: "Спасибо за 2026 и планы на 2027", en: "Thank you for 2026 & plans for 2027")
    }

    static func rewind2026BannerOpen(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026BannerOpen", ru: "Смотреть", en: "Open")
    }

    static func rewind2026StatsRowSub(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026StatsRowSub", ru: "Дороги, подарок и планы на 2027", en: "Roads, gift badge & 2027 plans")
    }

    // MARK: - Slide 1: Cover

    static func rewind2026CoverHelloName(_ l: LanguageManager.Language, name: String) -> String {
        tr(l, "rewind2026CoverHelloName", ru: "{name}, твой 2026", en: "{name}, your 2026")
            .replacingOccurrences(of: "{name}", with: name)
    }

    static func rewind2026CoverHelloAnon(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CoverHelloAnon", ru: "Твой 2026 в пути", en: "Your 2026 on the road")
    }

    static func rewind2026CoverSubLive(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CoverSubLive", ru: "Год ещё идёт — цифры обновятся после новых поездок", en: "The year is still rolling — numbers update with new trips")
    }

    static func rewind2026CoverSubFinal(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CoverSubFinal", ru: "Каждая дорога, поворот и открытый участок", en: "Every road, turn and newly opened stretch")
    }

    static func rewind2026CoverSubZero(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CoverSubZero", ru: "Спасибо, что с нами — впереди большой 2027 год", en: "Thanks for being with us — a big 2027 lies ahead")
    }

    static func rewind2026TapToContinue(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TapToContinue", ru: "Нажми, чтобы листать", en: "Tap to continue")
    }

    // MARK: - Slide 2: Big Numbers & Months

    static func rewind2026NumbersEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026NumbersEyebrow", ru: "В ДОРОГЕ В 2026", en: "ON THE ROAD IN 2026")
    }

    static func rewind2026StatTrips(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026StatTrips", ru: "Поездок", en: "Trips")
    }

    static func rewind2026StatHours(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026StatHours", ru: "Часов в пути", en: "Hours driven")
    }

    static func rewind2026StatStreak(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026StatStreak", ru: "Дней подряд", en: "Day streak")
    }

    static func rewind2026BestMonthLabel(_ l: LanguageManager.Language, month: String, distance: String) -> String {
        tr(l, "rewind2026BestMonthLabel", ru: "Самый активный месяц — {month} ({distance})", en: "Top month — {month} ({distance})")
            .replacingOccurrences(of: "{month}", with: month)
            .replacingOccurrences(of: "{distance}", with: distance)
    }

    // MARK: - Slide 3: Geography & 2026 Atlas Timelapse

    static func rewind2026MapEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026MapEyebrow", ru: "АТЛАС 2026", en: "2026 ATLAS")
    }

    static func rewind2026MapTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026MapTitle", ru: "Как открывался твой мир", en: "How your map opened up")
    }

    static func rewind2026RegionsCount(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026RegionsCount", ru: "Регионов", en: "Regions")
    }

    static func rewind2026CountriesCount(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CountriesCount", ru: "Стран", en: "Countries")
    }

    static func rewind2026TimelapseCTA(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TimelapseCTA", ru: "Таймлапс 2026 и видео 9:16", en: "2026 Timelapse & 9:16 Video")
    }

    static func rewind2026TimelapseNote(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026TimelapseNote", ru: "Скрытые участки и домашняя зона защищены", en: "Hidden stretches and Home Zone stay protected")
    }

    // MARK: - Slide 4: Highlight Trip, Vehicle & Persona

    static func rewind2026HighlightEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026HighlightEyebrow", ru: "ГЛАВНАЯ ДОРОГА", en: "TOP JOURNEY")
    }

    static func rewind2026LongestTripLabel(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026LongestTripLabel", ru: "Самая длинная поездка", en: "Longest trip")
    }

    static func rewind2026VehicleOfYear(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026VehicleOfYear", ru: "Машина года", en: "Vehicle of the year")
    }

    static func rewind2026PersonaNight(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PersonaNight", ru: "Ночной путник", en: "Night Driver")
    }

    static func rewind2026PersonaDawn(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PersonaDawn", ru: "Охотник за рассветом", en: "Dawn Chaser")
    }

    static func rewind2026PersonaExplorer(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PersonaExplorer", ru: "Первооткрыватель", en: "Road Explorer")
    }

    static func rewind2026PersonaSteady(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PersonaSteady", ru: "Верный рулю", en: "Steady Driver")
    }

    static func rewind2026PersonaFirst(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PersonaFirst", ru: "Начало пути", en: "First Miles")
    }

    static func rewind2026NightTripsFact(_ l: LanguageManager.Language, count: Int) -> String {
        tr(l, "rewind2026NightTripsFact", ru: "Ночных выездов: {count}", en: "Night drives: {count}")
            .replacingOccurrences(of: "{count}", with: "\(count)")
    }

    // MARK: - Slide 5: Gift Badge (Veteran 2026)

    static func rewind2026GiftEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftEyebrow", ru: "ПОДАРОК К НОВОМУ ГОДУ", en: "NEW YEAR GIFT")
    }

    static func rewind2026GiftTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftTitle", ru: "Ветеран 2026", en: "2026 Veteran")
    }

    static func rewind2026GiftSubtitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftSubtitle", ru: "Эксклюзивный значок для тех, кто был с TripTrack в 2026 году. Уже на твоей полке достижений.", en: "An exclusive badge for everyone who rode with TripTrack in 2026. Already on your shelf.")
    }

    static func rewind2026GiftUnlockedPill(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026GiftUnlockedPill", ru: "Добавлено в профиль", en: "Added to your profile")
    }

    // MARK: - Slide 6: Heartfelt Thank-You & Community Stats

    static func rewind2026ThanksEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ThanksEyebrow", ru: "СПАСИБО ЗА 2026", en: "THANK YOU FOR 2026")
    }

    static func rewind2026ThanksTitlePersonal(_ l: LanguageManager.Language, name: String) -> String {
        tr(l, "rewind2026ThanksTitlePersonal", ru: "Спасибо, {name}!", en: "Thank you, {name}!")
            .replacingOccurrences(of: "{name}", with: name)
    }

    static func rewind2026ThanksTitleGeneric(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ThanksTitleGeneric", ru: "Спасибо, что были с нами", en: "Thank you for riding with us")
    }

    static func rewind2026ThanksBodyWithDate(_ l: LanguageManager.Language, date: String) -> String {
        tr(l, "rewind2026ThanksBodyWithDate", ru: "С первой поездки {date} вы помогали TripTrack расти — каждый трек, отзыв и идея делали приложение лучше. Делаем TripTrack с душой для таких же влюблённых в дорогу.", en: "Since your first trip on {date}, you helped TripTrack grow — every track, note and idea made it better. Built with care for people who love the road.")
            .replacingOccurrences(of: "{date}", with: date)
    }

    static func rewind2026ThanksBodyGeneric(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ThanksBodyGeneric", ru: "Этот год стал для TripTrack по-настоящему большим благодаря вам — вашим поездкам, отзывам и вере в проект. Спасибо, что едете с нами.", en: "This was a huge year for TripTrack because of you — your drives, feedback and trust. Thank you for being on this road with us.")
    }

    static func rewind2026CommunityHeading(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CommunityHeading", ru: "Вместе в облаке TripTrack в 2026", en: "Together in TripTrack Cloud in 2026")
    }

    static func rewind2026CommunityEarth(_ l: LanguageManager.Language, laps: String) -> String {
        tr(l, "rewind2026CommunityEarth", ru: "≈ {laps}× вокруг Земли", en: "≈ {laps}× around Earth")
            .replacingOccurrences(of: "{laps}", with: laps)
    }

    static func rewind2026CommunityFootnote(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026CommunityFootnote", ru: "А с учётом офлайн-поездок — ещё больше", en: "And even more counting offline drives")
    }

    // MARK: - Slide 7: 2027 Roadmap

    static func rewind2026PlansEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlansEyebrow", ru: "ЧТО ДАЛЬШЕ", en: "WHAT'S NEXT")
    }

    static func rewind2026PlansTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlansTitle", ru: "Планы на 2027 год", en: "Plans for 2027")
    }

    static func rewind2026PlanRelease100(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanRelease100", ru: "Релиз 1.0.0 и паритет iOS + Android", en: "Release 1.0.0 & iOS + Android parity")
    }

    static func rewind2026PlanOfflineMaps(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanOfflineMaps", ru: "Офлайн-карты для дорог без связи", en: "Offline maps for signal-free roads")
    }

    static func rewind2026PlanCarPlay(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanCarPlay", ru: "CarPlay и Android Auto", en: "CarPlay & Android Auto")
    }

    static func rewind2026PlanClubs(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanClubs", ru: "Клубы и совместная езда конвоями", en: "Clubs & convoy driving")
    }

    static func rewind2026PlanAnalytics(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanAnalytics", ru: "Глубокая статистика, расходы и ТО", en: "Deeper stats, expenses & maintenance")
    }

    static func rewind2026PlanProWeb(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanProWeb", ru: "Расширенный PRO и интеграция с сайтом", en: "Expanded PRO & deeper web integration")
    }

    static func rewind2026PlanWebOnly(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlanWebOnly", ru: "Больше возможностей на сайте и новые находки", en: "Richer web integration & new discoveries")
    }

    static func rewind2026PlansMore(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PlansMore", ru: "Находки, секреты, путешествия — и многое другое.", en: "Discoveries, secrets, journeys — and much more.")
    }

    // MARK: - Slide 8: Poster Studio & Outro

    static func rewind2026ShareEyebrow(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ShareEyebrow", ru: "ПОДЕЛИТЬСЯ ИТОГАМИ", en: "SHARE YOUR YEAR")
    }

    static func rewind2026PosterTitle(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026PosterTitle", ru: "Мой 2026 в TripTrack", en: "My 2026 in TripTrack")
    }

    static func rewind2026ShareButton(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026ShareButton", ru: "Поделиться постером", en: "Share poster")
    }

    static func rewind2026SaveButton(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026SaveButton", ru: "Сохранить", en: "Save")
    }

    static func rewind2026SavedToast(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026SavedToast", ru: "Постер сохранён в Фото", en: "Poster saved to Photos")
    }

    static func rewind2026RateButton(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026RateButton", ru: "Оценить TripTrack", en: "Rate TripTrack")
    }

    static func rewind2026SupportButton(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026SupportButton", ru: "Поддержать в 2027", en: "Support in 2027")
    }

    static func rewind2026HappyNewYear(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026HappyNewYear", ru: "Счастливых дорог в 2027!", en: "Happy roads in 2027!")
    }

    static func rewind2026Close(_ l: LanguageManager.Language) -> String {
        tr(l, "rewind2026Close", ru: "Готово", en: "Done")
    }
}
