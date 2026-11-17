import Foundation

/// Единственный производитель строк расстояния, скорости и высоты.
///
/// До 0.6.7 таких мест было семь (`GarageFormat.odometer/fuel/oneDecimal`,
/// `TripDetailFormat.groupedNumber`, `CheckpointReading.kilometres`,
/// `AppStrings.groupedNumber`, голый `String(format: "%.1f")`), а правило «до
/// десяти — с десятыми» было независимо переписано ЧЕТЫРЕ раза. Пока единица
/// была одна, четыре копии давали одинаковый ответ; на второй единице они
/// разъезжаются, и побеждает та, которую позвали последней.
///
/// **Все параметры явные, у `unit` значения по умолчанию НЕТ.** Это и есть
/// рычаг всей версии: новое место показа не соберётся, не назвав единицу, —
/// и значит не сможет молча напечатать километры человеку, который выбрал
/// мили. Единицу берут из `@Environment(\.distanceUnit)` (экраны) или из
/// `DistanceUnit.current` (сервисы вне SwiftUI).
///
/// **Метры на входе, километры — только у одометра.** Хранение метрическое:
/// `Trip.distance` — метры, скорость — м/с. Единственный вход в километрах
/// назван вслух (`odometer(km:)`), потому что `Vehicle.odometerKm` в метры не
/// мигрирует: против него уже записаны уровни машин в базе.
///
/// **Разделитель и разряды — отсюда, а не с места вызова.** Само число печатает
/// `UnitNumber` (папка `TripTrackShared`), туда же за ним ходят `AppStrings` и
/// виджет на локскрине — одна таблица на оба процесса. Вызывающему поэтому
/// нечего писать через `String(format:)`, а вместе с этим уходят живые баги
/// локали: разряды по языку и ОДИН на всё приложение десятичный разделитель —
/// точка (решение владельца, см. `UnitNumber.decimalSeparator`).
enum Measure {

    /// Число и подпись врозь — но собранные вместе.
    ///
    /// Склеиваются они через ОБЫЧНЫЙ пробел, не через неразрывный: неразрывный
    /// уже стоит ВНУТРИ числа (в разрядах), и «12 000 км» с двумя разными
    /// пробелами выглядит одинаково, а сравнивается по-разному — на этом
    /// однажды разойдутся тест и экран.
    struct Parts {
        let value: String
        let unit: String
    }

    /// Сколько знаков показывать. Округление у каждой точки вызова остаётся
    /// сегодняшним — три стиля описывают то, что уже нарисовано, а не новую
    /// вёрстку.
    enum Style {
        /// Всегда одна десятая, даже если она ноль: карточки ленты, итог
        /// поездки, плитка «Дистанция», плашка REC, восстановление, постер.
        ///
        /// «Даже если ноль» — это не небрежность, а работа стиля. Половина его
        /// мест — ЖИВОЙ счётчик (плашка REC, плитка записи, реплей), и ширина
        /// числа там не должна прыгать на символ каждый километр.
        case tenths
        /// Целое с разрядами по языку: одометр, статистика, регионы,
        /// путешествия, профиль.
        case grouped
        /// Столько знаков, сколько число заслуживает: десятые ниже
        /// `unit.tenthsBelow`, дальше целое с разрядами — и НИКОГДА хвост
        /// «.0». Отметки, строка поездки в гараже, плитка чужого профиля,
        /// виджет, «дороги края».
        ///
        /// Хвост здесь роняется по той же причине, по которой выше порога
        /// роняются все десятые: у числа, которое уже сложилось и больше не
        /// изменится, «142.0» — не десятая, а след форматтера. До 0.6.7 это
        /// делал `GarageFormat.fuel`, и вместе с ним правило потерялось в двух
        /// местах сразу.
        case adaptive
    }

    // MARK: - Расстояние

    /// «128 км» / «79 mi» — число и подпись, собранные вместе.
    ///
    /// Вместе, а не двумя вызовами: подпись склоняется по показанному числу
    /// («8,4 мили», но «5 миль»), и разлучить их — значит однажды сложить
    /// «5» с «мили».
    static func distance(
        metres: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language,
        style: Style = .adaptive
    ) -> String {
        let p = distanceParts(metres: metres, unit: unit, lang: lang, style: style)
        return "\(p.value) \(p.unit)"
    }

    /// То же самое, но врозь — для вёрстки, где число и подпись стоят разными
    /// `Text`: плитки итога поездки, плашка REC, спидометр, постер.
    ///
    /// Врозь их СОБИРАЕТ всё равно одна функция, и это не формальность:
    /// подпись склоняется по показанному числу («8,4 мили», но «5 миль»), а
    /// значит знать его она должна после округления, а не до. Сегодняшний
    /// постер — пример того, что бывает иначе: число считается на одном
    /// экране, подпись дописывается на другом, и они разъезжаются.
    static func distanceParts(
        metres: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language,
        style: Style = .adaptive
    ) -> Parts {
        let shown = number(unit.distance(fromMetres: metres), style: style, unit: unit, lang: lang)
        return Parts(
            value: shown.text,
            unit: AppStrings.unitDistanceShort(
                lang, unit: unit, value: shown.value, fractionDigits: shown.fractionDigits)
        )
    }

    /// Только число — для вёрстки, где подпись стоит отдельной строкой или
    /// своим шрифтом. Подпись к нему берут у `AppStrings.unitDistanceShort`,
    /// иначе форма разойдётся с числом.
    static func distanceValue(
        metres: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language,
        style: Style = .adaptive
    ) -> String {
        number(unit.distance(fromMetres: metres), style: style, unit: unit, lang: lang).text
    }

    /// Расстояние, которое пришло сюда УЖЕ в километрах.
    ///
    /// Мест, где так бывает, ровно два, и оба названы вслух: пробег машины
    /// (`Vehicle.odometerKm` хранится в километрах и в 0.6.7 в метры не
    /// мигрирует — против него уже записаны уровни машин в базе) и сводные
    /// счётчики статистики (`MeAggregates`, `StatsSlice`), которые копят
    /// километры десятком полей сразу.
    ///
    /// Оба входа МЕТРИЧЕСКИЕ по определению: километр здесь — внутренняя
    /// единица хранения, а не то, что человек выбрал. Перевод, как и везде,
    /// случается ровно здесь, на выходе.
    static func distance(
        km: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language,
        style: Style = .grouped
    ) -> String {
        distance(metres: km * 1000, unit: unit, lang: lang, style: style)
    }

    static func distanceValue(
        km: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language,
        style: Style = .grouped
    ) -> String {
        distanceValue(metres: km * 1000, unit: unit, lang: lang, style: style)
    }

    static func distanceParts(
        km: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language,
        style: Style = .grouped
    ) -> Parts {
        distanceParts(metres: km * 1000, unit: unit, lang: lang, style: style)
    }

    /// «38 420 км» — пробег машины, названный своим именем: в гараже это не
    /// «расстояние», а одометр, и читается он как одометр.
    static func odometer(
        km: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> String {
        distance(km: km, unit: unit, lang: lang, style: .grouped)
    }

    // MARK: - Скорость

    /// «68 км/ч» / «42 mph». На входе метры в секунду — то, чем скорость
    /// приезжает от CoreLocation и живёт в треке.
    static func speed(
        ms: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> String {
        let p = speedParts(ms: ms, unit: unit, lang: lang)
        return "\(p.value) \(p.unit)"
    }

    static func speedParts(
        ms: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> Parts {
        Parts(
            value: number(unit.speed(fromMetresPerSecond: ms), style: .grouped, unit: unit, lang: lang).text,
            unit: AppStrings.unitSpeedShort(lang, unit: unit)
        )
    }

    static func speedValue(
        ms: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> String {
        number(unit.speed(fromMetresPerSecond: ms), style: .grouped, unit: unit, lang: lang).text
    }

    // MARK: - Высота

    /// «640 м» / «2 100 ft». Отдельно от `odometer` НАРОЧНО: высота сегодня
    /// форматируется функцией про пробег, и встроенная в ту конверсия увезла
    /// бы метры в мили ×0.621 молча.
    static func elevation(
        metres: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> String {
        let p = elevationParts(metres: metres, unit: unit, lang: lang)
        return "\(p.value) \(p.unit)"
    }

    static func elevationParts(
        metres: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> Parts {
        let shown = number(unit.elevation(fromMetres: metres), style: .grouped, unit: unit, lang: lang)
        return Parts(
            value: shown.text,
            unit: AppStrings.unitElevationShort(
                lang, unit: unit, value: shown.value, fractionDigits: shown.fractionDigits)
        )
    }

    static func elevationValue(
        metres: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> String {
        number(unit.elevation(fromMetres: metres), style: .grouped, unit: unit, lang: lang).text
    }

    // MARK: - Радиус

    /// «500 м» / «1 640 ft» — радиус приватной зоны у дома (0.8.2).
    ///
    /// Своя функция, а не `elevation`, хотя печатают они сегодня одинаково.
    /// Урок 0.6.7 записан в CLAUDE.md буквой: высоту печатала функция про
    /// ПРОБЕГ, и конверсия, вставленная в неё «заодно», увезла бы метры в
    /// мили молча, без единой ошибки компилятора. Функция формата, названная
    /// по одной величине, но зовомая для двух, — это уже баг, просто ещё не
    /// сработавший.
    ///
    /// Шаги радиуса хранятся В МЕТРАХ и не переводятся (200/500/1000 — это
    /// контракт `HomeSettings.Radius` и ключ в `UserDefaults`); переводится
    /// только показ. В футах он округляется до 50 (17 ноября 2026): у зоны
    /// дома обратная связь — круг на карте, но тот же радиус спрашивает
    /// разовый вопрос о скрытии начала и конца, где карты нет, и человек с
    /// милями видел «656 ft, 1 640 ft, 3 281 ft» — пересчёт, а не выбор.
    /// Расхождение в шесть футов на зоне приватности ничего не значит.
    static func radius(
        metres: Double,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> String {
        let raw = unit.elevation(fromMetres: metres)
        let rounded = unit == .miles && raw >= 100 ? (raw / 50).rounded() * 50 : raw
        let shown = number(rounded, style: .grouped, unit: unit, lang: lang)
        let symbol = AppStrings.unitElevationShort(
            lang, unit: unit, value: shown.value, fractionDigits: shown.fractionDigits)
        return "\(shown.text) \(symbol)"
    }

    // MARK: - Числа

    /// Напечатанное число вместе с тем, что о нём нужно знать подписи: каким
    /// оно вышло после округления и сколько десятых у него ВИДНО. Второе —
    /// не то же самое, что первое: «2,0» и «2» это одно значение и две разные
    /// формы слова после него.
    private struct Shown {
        let text: String
        let value: Double
        let fractionDigits: Int
    }

    private static func number(
        _ raw: Double,
        style: Style,
        unit: DistanceUnit,
        lang: LanguageManager.Language
    ) -> Shown {
        // NaN и бесконечность приезжают из сломанного GPS-семпла и битой
        // записи, а `Int(nan)` — это не «0», это падение процесса. Форматтер
        // не имеет права ронять экран.
        let value = raw.isFinite ? raw : 0
        switch style {
        case .tenths:
            return tenths(value, lang)
        case .grouped:
            return grouped(value, lang)
        case .adaptive:
            guard unit.showsTenths(value) else { return grouped(value, lang) }
            let shown = tenths(value, lang)
            // Единственное место, где живёт правило «целое — без хвоста».
            // `grouped`, а не обрезание строки: вместе с хвостом обязано уйти и
            // `fractionDigits`, иначе подпись останется дробной формой — «5,0
            // мили» превратится в «5 мили» вместо «5 миль».
            return shown.value == shown.value.rounded() ? grouped(value, lang) : shown
        }
    }

    /// Печатает не сам, а зовёт `UnitNumber` — общую с виджетом таблицу.
    ///
    /// Общую нарочно: те же десятые и те же разряды обязан напечатать
    /// локскрин, а `Measure` в его таргет не приезжает (он знает `AppStrings`,
    /// которого в виджете нет). Своя копия правила по ту сторону границы у нас
    /// уже была — `String(format: "%.1f")` с точкой в любом языке.
    private static func tenths(_ value: Double, _ lang: LanguageManager.Language) -> Shown {
        let rounded = (value * 10).rounded() / 10
        return Shown(
            text: UnitNumber.tenths(value, code: lang.rawValue),
            value: rounded,
            fractionDigits: 1
        )
    }

    private static func grouped(_ value: Double, _ lang: LanguageManager.Language) -> Shown {
        let rounded = value.rounded()
        // Ограничение — не про наши расстояния, а про то, что `Int(_:)` от
        // числа за пределами Int падает, а не насыщается.
        let clamped = min(max(rounded, -1e15), 1e15)
        return Shown(
            text: UnitNumber.grouped(Int(clamped), code: lang.rawValue),
            value: clamped,
            fractionDigits: 0
        )
    }


}
