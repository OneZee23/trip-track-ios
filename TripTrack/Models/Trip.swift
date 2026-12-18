import Foundation
import CoreLocation

struct Trip: Identifiable, Codable {
    let id: UUID
    var startDate: Date
    var endDate: Date?
    var distance: Double // meters
    var maxSpeed: Double // m/s
    var averageSpeed: Double // m/s
    var trackPoints: [TrackPoint]
    /// Explicit recording pauses, persisted separately from GPS gaps. A point
    /// at or after a boundary belongs to the next recording segment.
    private var storedRecordingBreaks: [Date]?
    var recordingBreaks: [Date] {
        get { RecordingBreaks.normalized(storedRecordingBreaks ?? []) }
        set {
            storedRecordingBreaks = RecordingBreaks.normalized(newValue)
            trackPoints = RecordingBreaks.annotate(trackPoints, breaks: newValue)
        }
    }
    var photos: [TripPhoto]
    /// Отметки на маршруте — «до моря 2:14». Пустой массив у поездок, которых
    /// это ещё не касалось, поэтому значение по умолчанию обязательно: инициализатор
    /// зовут из полутора десятков мест, включая ленту и синк.
    var checkpoints: [TripCheckpoint] = []
    /// Отрезки между парами отметок — «от заправки до перевала». Живут
    /// JSON-колонкой у поездки, а не сущностью: своих колонок для выборок у
    /// сегмента нет, а связь на две отметки одной поездки — это две строки
    /// JSON. Сегменты с отметкой, которой больше нет, чтение молча отбрасывает.
    var segments: [TripSegment] = []
    var hiddenParts: TripHiddenParts? = nil

    var title: String?
    /// Whether a PERSON put that title there, as opposed to the app stamping
    /// the start date at save time.
    ///
    /// Saving a trip always writes a title («14 Jun, 12:31»), so "has a title"
    /// never meant "is named". The screens used to tell the two apart by
    /// re-formatting `startDate` and string-matching it — a guess, and one that
    /// erased a name the moment someone deliberately typed that exact string.
    /// Intent is not derivable from the text, so it is stored: false for the
    /// app's stamp, true for anything saved through the editor. Trips saved
    /// before the flag existed carry `false`, so they are still classified at
    /// read time by `TripAutoTitle.isAuto` — see `hasDisplayableName`. Nothing
    /// guesses about a trip named since.
    var titleIsCustom: Bool = false
    var tripDescription: String?
    var fuelUsed: Double
    var elevation: Double
    var region: String?
    var isPrivate: Bool
    /// 0.9.7: публичная поездка видна в профиле, гараже и «Подписках», но не
    /// участвует в ранжированной витрине «Интересное» (аналог Strava Mute from
    /// Home Feed). Игнорируется, когда `isPrivate == true`.
    var excludeFromDiscovery: Bool = false

    /// Три уровня видимости поездки (0.9.7), разложенные на совместимую пару
    /// флагов `(isPrivate, excludeFromDiscovery)`.
    var visibility: TripVisibility {
        get { TripVisibility(isPrivate: isPrivate, excludeFromDiscovery: excludeFromDiscovery) }
        set {
            isPrivate = newValue.isPrivate
            excludeFromDiscovery = newValue.excludeFromDiscovery
        }
    }
    /// Поездка, где человек был ПАССАЖИРОМ: такси, автобус, чужая машина.
    ///
    /// Отдельная сущность от «Без транспорта»: то означает «не указал машину»,
    /// а это — «ехал не за рулём». Разница видна в пробеге: такие километры
    /// идут в статистику (человек там был), но не наматывают ничью машину.
    var isTransfer: Bool = false
    var vehicleId: UUID?
    var fuelCurrency: String?
    var previewPolyline: Data?
    var previewBreaks: [Int]? = nil
    var earnedBadgeIds: [String]
    /// XP this single trip was worth, stamped when it finished.
    ///
    /// Kept on the trip rather than only summed into the profile because it is
    /// the only way to answer «what level was I when I drove this?» — the
    /// profile stores one running total and cannot be rewound. Zero for trips
    /// written before the field existed and for anything restored from a
    /// server that does not send it.
    var xpEarned: Int
    /// Offline CACHE of the server's companion roster, for the viewer's OWN
    /// trips only — see `TripCompanion`. Not the source of truth
    /// (`/companions/list` via `CompanionsStore` is); this is what lets the
    /// companions card draw something when that request has no network.
    var companions: [TripCompanion] = []
    /// Whether this trip actually has a row on the server —
    /// `TripEntity.serverCreatedAt != nil` for a local trip (see
    /// `CoreDataTripRepository.tripFromEntity`), always `true` for a trip
    /// adapted from the feed/social API (`Trip(social:)`) since it could
    /// only have arrived here BY existing server-side.
    ///
    /// Exists so a screen can tell "this trip cannot possibly have
    /// server-only state yet" (companions, a companion's remote-only
    /// photos) apart from "it can, and today's fetch just came back empty
    /// or failed" — asking the server about either for a trip that was
    /// never published (cloud sync starts OFF; new trips are created
    /// private) always answers `TRIP_NOT_FOUND`, which used to render as a
    /// permanent, unfixable error on what is the app's DEFAULT state, not
    /// an edge case. Defaults `false`: a freshly recorded trip has no
    /// `serverCreatedAt` until it actually uploads.
    var isOnServer: Bool = false

    /// Записана треком или вписана рукой (0.8.0). См. `TripOrigin` — почему
    /// не `TripSource`. Умолчание `.recorded`: каждая поездка до 0.8.0 была
    /// такой, и незнакомая строка с сервера читается так же.
    var source: TripOrigin = .recorded

    /// Подтверждена ли поездка — см. `TripConfirmation`.
    var confirmation: TripConfirmation = .confirmed
    /// Где поездка в достройке дыр — см. `RoadFillState`.
    var roadFillState: RoadFillState = .unchecked

    /// Как ехал плагин-гибрид — см. `TripEnergyMode`. Умолчание `.auto`:
    /// считает приложение, пока человек не поправил.
    ///
    /// Раскладка (километры, киловатт-часы, литры, деньги) НЕ хранится —
    /// её считает `EnergyEstimate` при показе. Хранится только этот выбор.
    var energyMode: TripEnergyMode = .auto

    /// Черновик в мир не выходит (спека §3.2).
    var isDraft: Bool { confirmation == .draft }

    /// Decoded simplified coordinates for feed card route previews.
    /// Hits an `NSCache` keyed by trip id so a feed scroll past 30 cards
    /// doesn't redecode 30 polylines × 60Hz. Cache is bounded so memory
    /// stays in check across long sessions; eviction is automatic on
    /// memory pressure.
    var previewCoordinates: [CLLocationCoordinate2D] {
        guard let data = previewPolyline else { return trackPoints.map(\.coordinate) }
        if let cached = Self.previewCache.object(forKey: id as NSUUID) {
            return cached.coords
        }
        let coords = Self.decodePolyline(data)
        Self.previewCache.setObject(CoordsBox(coords: coords), forKey: id as NSUUID)
        return coords
    }

    /// Wrapper class because `NSCache` requires an `AnyObject` value type.
    private final class CoordsBox {
        let coords: [CLLocationCoordinate2D]
        init(coords: [CLLocationCoordinate2D]) { self.coords = coords }
    }

    private static let previewCache: NSCache<NSUUID, CoordsBox> = {
        let cache = NSCache<NSUUID, CoordsBox>()
        cache.countLimit = 200
        return cache
    }()

    /// Drops cached coords for a single trip — called when the trip is
    /// edited / its polyline regenerated. Without this, the next feed
    /// render shows the stale pre-edit shape until app relaunch.
    static func invalidatePreviewCache(for tripId: UUID) {
        previewCache.removeObject(forKey: tripId as NSUUID)
    }

    /// Encode an array of coordinates into compact binary data (pairs of Float32).
    static func encodePolyline(_ coords: [CLLocationCoordinate2D]) -> Data {
        var data = Data(capacity: coords.count * 8)
        for coord in coords {
            var lat = Float32(coord.latitude)
            var lon = Float32(coord.longitude)
            data.append(Data(bytes: &lat, count: 4))
            data.append(Data(bytes: &lon, count: 4))
        }
        return data
    }

    /// Decode binary polyline data back into coordinates. Bulk-binds the
    /// whole `Data` blob as `Float32` once instead of per-coord
    /// `withUnsafeMutableBytes` round-trips.
    static func decodePolyline(_ data: Data) -> [CLLocationCoordinate2D] {
        guard data.count >= 8, data.count % 8 == 0 else { return [] }
        let count = data.count / 8
        var coords: [CLLocationCoordinate2D] = []
        coords.reserveCapacity(count)
        data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            let buffer = raw.bindMemory(to: Float32.self)
            // Two Float32 per coord: lat, lon. Iterate paired indices.
            for i in stride(from: 0, to: buffer.count, by: 2) {
                let lat = Double(buffer[i])
                let lon = Double(buffer[i + 1])
                coords.append(CLLocationCoordinate2D(latitude: lat, longitude: lon))
            }
        }
        return coords
    }

    var isActive: Bool {
        endDate == nil
    }

    var duration: TimeInterval {
        let end = endDate ?? Date()
        return end.timeIntervalSince(startDate)
    }

    /// Километры для НАГРАД и одометра. Всегда метрические, при любой
    /// настройке. На экран не показывать: для показа есть `Measure`.
    ///
    /// Это единственный наследник удалённого `distanceKm`, и назван он так
    /// нарочно — чтобы в наградном коде нельзя было написать «расстояние», не
    /// сказав вслух, ЗАЧЕМ оно берётся. Опыт (`Int(scoringKm)`), порог бонуса
    /// в 200 км, «марафон» на 42.195, «железная задница» на 500, шаг уровня
    /// машины в 100 — это правила игры, одинаковые для всех. Число, приехавшее
    /// сюда в милях, сдвинуло бы их у ВСЕХ задним числом, а опыт и уровень
    /// лежат в базе: следующий релиз это не чинит.
    ///
    /// Звать её имеют право только награды и одометр: `GamificationManager`,
    /// `BadgeManager`, `VehicleOdometer`. Место, которому нужны ПОКАЗАННЫЕ
    /// метры, соберётся с ней молча и будет врать — компилятор разницы не
    /// видит, её видит только читатель.
    var scoringKm: Double {
        distance / 1000.0
    }

    /// Километры для НАГРАД — опыта, уровня человека, значков и уровня
    /// машины. Метрические всегда, как и `scoringKm`, и на экран не идут.
    ///
    /// Отличается от `scoringKm` ровно одним: у вписанной рукой поездки
    /// (0.8.0, «Плюс») он НОЛЬ. Разница между этими двумя числами и есть
    /// правило «километры настоящие, награды нет»: одометр машины,
    /// статистика, атлас и места зовут `scoringKm`/`distance` и считают
    /// вписанное наравне, а наградные места зовут `rewardKm` и не считают
    /// вовсе. Пока правило жило отдельной строкой `guard trip.source ==
    /// .recorded` в каждой двери, одну дверь забыли — уровень машины, — и
    /// нарисованный по карте маршрут поднимал его до цифры, которая копится
    /// годами. Пишешь новую награду — бери отсюда, и забыть будет нечего.
    var rewardKm: Double {
        source.earnsRewards ? scoringKm : 0
    }

    /// Точки, которым можно верить для чисел: без грубых и без достроенных.
    /// Форму маршрута рисуют ВСЕ точки, считают — только эти (спека §2.4).
    var measuredPoints: [TrackPoint] {
        RecordingBreaks.annotate(trackPoints, breaks: recordingBreaks).filter(\.countsForDistance)
    }

    /// Time spent actually moving vs sitting stationary (engine running but
    /// not making progress — traffic, lights, parked-but-recording). Computed
    /// from track points: walks pairs of points, classifies each gap by the
    /// pair's speed, and ignores gaps >60s as pauses/GPS dropouts so a
    /// lunch-break-with-pause-pressed doesn't inflate stoppedTime.
    ///
    /// Why a stat split instead of a smarter fuel formula: any GPS-only fuel
    /// model has ±30% intrinsic error (cold-start, idle rate variance per
    /// engine, acceleration profile). Showing "Driving 1h / Stopped 4h" is
    /// honest data the user calibrates their own intuition against.
    private var movementSplit: (driving: TimeInterval, stopped: TimeInterval, movingDistance: Double) {
        // Только точки, которым можно верить: у достройки скорости нет вовсе,
        // а грубая точка принесла бы в «среднюю в движении» метры, которых
        // одометр не видел.
        let points = measuredPoints
        guard points.count >= 2 else { return (0, 0, 0) }
        // 5 км/ч, записанные в СИ: порог остаётся тем же физическим, а сравнение
        // идёт с тем, в чём скорость лежит в точке — метрами в секунду. Умножать
        // каждую пару точек на 3.6, чтобы сравнить с числом «5», значило бы
        // держать в модели единицу показа.
        let idleSpeedMS = 5.0 / 3.6
        let maxGap: TimeInterval = 60
        var drv: TimeInterval = 0
        var stp: TimeInterval = 0
        var movingDist: Double = 0
        // Километры и здесь набираются пятиметровым шагом, а не по каждой паре
        // соседних точек. С 0.6.5 точек втрое больше, и на медленном ходу шаг
        // между ними — метр с небольшим при шуме GPS в те же метры: сложи такие
        // отрезки подряд, и «средняя в движении» поедет вверх, разойдясь с
        // одометром, который считает по-другому. Якорь сбрасывается на каждой
        // остановке и на каждом разрыве — там отсчёт начинается заново.
        var movingAnchor: TrackPoint?
        for i in 1..<points.count {
            guard points[i].recordingSegmentIndex == points[i - 1].recordingSegmentIndex else {
                movingAnchor = nil
                continue
            }
            let dt = points[i].timestamp.timeIntervalSince(points[i - 1].timestamp)
            guard dt > 0, dt <= maxGap else { movingAnchor = nil; continue }
            let avgMS = (points[i].speed + points[i - 1].speed) / 2.0
            if avgMS < idleSpeedMS {
                stp += dt
                movingAnchor = nil
            } else {
                // Accumulate distance ONLY over the same <=60s moving segments that
                // drivingTime counts, so the moving average stays consistent on
                // sparse-GPS trips (the full trip distance includes long cross-gap
                // segments that drivingTime excludes — dividing by it would inflate).
                let anchor = movingAnchor ?? points[i - 1]
                let a = CLLocation(latitude: anchor.latitude, longitude: anchor.longitude)
                let b = CLLocation(latitude: points[i].latitude, longitude: points[i].longitude)
                let segDist = b.distance(from: a)
                // Reject GPS-teleport segments: a stale/low reported .speed paired
                // with a huge geometric jump (multipath, dropout snap-back) would
                // otherwise inflate BOTH drivingTime and movingDist, spiking the
                // moving average. Shared teleport ceiling (TripDistanceGate) — dt is
                // already guaranteed > 0 here (guarded above), so this is the
                // implied-speed gate, identical to the distance-stat paths.
                // dt берём до ЯКОРЯ, а не до соседней точки: отрезок теперь
                // может охватывать несколько шагов, и подставить сюда чужую
                // секунду значило бы объявить телепортом честный разгон.
                let anchorDt = points[i].timestamp.timeIntervalSince(anchor.timestamp)
                if !TripDistanceGate.isPlausibleSegment(meters: segDist, dt: anchorDt) {
                    movingAnchor = nil
                    continue
                }
                // Время идёт всегда, а метры — только когда машина отошла от
                // якоря на шаг. Иначе на плотных точках делимое росло бы от
                // шума, а делитель — нет.
                drv += dt
                if segDist >= TripDistanceGate.minStep {
                    movingDist += segDist
                    movingAnchor = points[i]
                } else if movingAnchor == nil {
                    movingAnchor = points[i - 1]
                }
            }
        }
        return (drv, stp, movingDist)
    }

    var drivingTime: TimeInterval { movementSplit.driving }
    var stoppedTime: TimeInterval { movementSplit.stopped }

    /// Average speed over moving time only — distance covered WHILE MOVING divided
    /// by driving time (both exclude idle stretches and >60s gaps). The
    /// "технической / чистого хода" speed. Falls back to the overall average when
    /// there are no track points to split (e.g. a trip synced from another device
    /// with preview-only geometry).
    var movingAverageSpeedMS: Double {
        let split = movementSplit
        return split.driving > 0 ? split.movingDistance / split.driving : averageSpeed
    }

    /// Average speed for display, honoring the user's chosen mode. Метры в
    /// секунду — в чём её и показывать, решает `Measure` на границе экрана.
    func displayAverageSpeedMS(_ mode: AvgSpeedMode) -> Double {
        mode == .moving ? movingAverageSpeedMS : averageSpeed
    }

    var formattedDuration: String {
        let totalSeconds = Int(duration)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let seconds = totalSeconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    func formattedDurationHuman(_ lang: LanguageManager.Language) -> String {
        Self.formattedTimeHuman(duration, lang: lang)
    }

    /// Formats an arbitrary time interval the same way `formattedDurationHuman`
    /// does — for the trip's drivingTime / stoppedTime split which needs the
    /// same compact "X ч Y мин" rendering as the duration card next to it.
    static func formattedTimeHuman(_ seconds: TimeInterval, lang: LanguageManager.Language) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        let secs = totalSeconds % 60
        // A zero component is noise, not precision: «4 мин 0 сек» and «2 ч 0
        // мин» both spend a word saying nothing.
        let h = AppStrings.hoursUnitShort(lang)
        let m = AppStrings.minutesUnitShort(lang)
        let s = AppStrings.secondsUnitShort(lang)
        if hours > 0 {
            if minutes == 0 { return "\(hours) \(h)" }
            return "\(hours) \(h) \(minutes) \(m)"
        }
        if minutes > 0 {
            if secs == 0 { return "\(minutes) \(m)" }
            return "\(minutes) \(m) \(secs) \(s)"
        }
        return "\(secs) \(s)"
    }

    init(id: UUID = UUID(), startDate: Date = Date(), endDate: Date? = nil,
         distance: Double = 0, maxSpeed: Double = 0, averageSpeed: Double = 0,
         trackPoints: [TrackPoint] = [], photos: [TripPhoto] = [],
         checkpoints: [TripCheckpoint] = [],
         segments: [TripSegment] = [],
         hiddenParts: TripHiddenParts? = nil,
         title: String? = nil, titleIsCustom: Bool = false,
         tripDescription: String? = nil,
         fuelUsed: Double = 0, elevation: Double = 0,
         region: String? = nil, isPrivate: Bool = true,
         excludeFromDiscovery: Bool = false,
         isTransfer: Bool = false, vehicleId: UUID? = nil,
         fuelCurrency: String? = nil,
         previewPolyline: Data? = nil, previewBreaks: [Int]? = nil, earnedBadgeIds: [String] = [],
         xpEarned: Int = 0,
         companions: [TripCompanion] = [], isOnServer: Bool = false,
         source: TripOrigin = .recorded,
         confirmation: TripConfirmation = .confirmed,
         roadFillState: RoadFillState = .unchecked,
         energyMode: TripEnergyMode = .auto,
         recordingBreaks: [Date] = []) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.distance = distance
        self.maxSpeed = maxSpeed
        self.averageSpeed = averageSpeed
        self.trackPoints = RecordingBreaks.annotate(trackPoints, breaks: recordingBreaks)
        self.storedRecordingBreaks = RecordingBreaks.normalized(recordingBreaks)
        self.photos = photos
        self.checkpoints = checkpoints
        self.segments = segments
        self.hiddenParts = hiddenParts
        self.title = title
        self.titleIsCustom = titleIsCustom
        self.tripDescription = tripDescription
        self.fuelUsed = fuelUsed
        self.elevation = elevation
        self.region = region
        self.isPrivate = isPrivate
        self.excludeFromDiscovery = excludeFromDiscovery
        self.isTransfer = isTransfer
        self.vehicleId = vehicleId
        self.fuelCurrency = fuelCurrency
        self.previewPolyline = previewPolyline
        self.previewBreaks = previewBreaks
        self.earnedBadgeIds = earnedBadgeIds
        self.xpEarned = xpEarned
        self.companions = companions
        self.isOnServer = isOnServer
        self.source = source
        self.confirmation = confirmation
        self.roadFillState = roadFillState
        self.energyMode = energyMode
    }

    // The optional backing field keeps cached trips from older builds
    // decodable without changing the existing wire names of other fields.
    private enum CodingKeys: String, CodingKey {
        case id, startDate, endDate, distance, maxSpeed, averageSpeed, trackPoints
        case storedRecordingBreaks = "recordingBreaks"
        case photos, checkpoints, segments, hiddenParts, title, titleIsCustom, tripDescription
        case fuelUsed, elevation, region, isPrivate, excludeFromDiscovery, isTransfer, vehicleId
        case fuelCurrency, previewPolyline, previewBreaks, earnedBadgeIds, xpEarned, companions
        case isOnServer, source, confirmation, roadFillState, energyMode
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try c.decode(UUID.self, forKey: .id),
            startDate: try c.decode(Date.self, forKey: .startDate),
            endDate: try c.decodeIfPresent(Date.self, forKey: .endDate),
            distance: try c.decode(Double.self, forKey: .distance),
            maxSpeed: try c.decode(Double.self, forKey: .maxSpeed),
            averageSpeed: try c.decode(Double.self, forKey: .averageSpeed),
            trackPoints: try c.decode([TrackPoint].self, forKey: .trackPoints),
            photos: try c.decode([TripPhoto].self, forKey: .photos),
            checkpoints: try c.decodeIfPresent([TripCheckpoint].self, forKey: .checkpoints) ?? [],
            segments: try c.decodeIfPresent([TripSegment].self, forKey: .segments) ?? [],
            hiddenParts: try c.decodeIfPresent(TripHiddenParts.self, forKey: .hiddenParts),
            title: try c.decodeIfPresent(String.self, forKey: .title),
            titleIsCustom: try c.decodeIfPresent(Bool.self, forKey: .titleIsCustom) ?? false,
            tripDescription: try c.decodeIfPresent(String.self, forKey: .tripDescription),
            fuelUsed: try c.decode(Double.self, forKey: .fuelUsed),
            elevation: try c.decode(Double.self, forKey: .elevation),
            region: try c.decodeIfPresent(String.self, forKey: .region),
            isPrivate: try c.decode(Bool.self, forKey: .isPrivate),
            excludeFromDiscovery: try c.decodeIfPresent(Bool.self, forKey: .excludeFromDiscovery) ?? false,
            isTransfer: try c.decodeIfPresent(Bool.self, forKey: .isTransfer) ?? false,
            vehicleId: try c.decodeIfPresent(UUID.self, forKey: .vehicleId),
            fuelCurrency: try c.decodeIfPresent(String.self, forKey: .fuelCurrency),
            previewPolyline: try c.decodeIfPresent(Data.self, forKey: .previewPolyline),
            previewBreaks: try c.decodeIfPresent([Int].self, forKey: .previewBreaks),
            earnedBadgeIds: try c.decode([String].self, forKey: .earnedBadgeIds),
            xpEarned: try c.decode(Int.self, forKey: .xpEarned),
            companions: try c.decodeIfPresent([TripCompanion].self, forKey: .companions) ?? [],
            isOnServer: try c.decodeIfPresent(Bool.self, forKey: .isOnServer) ?? false,
            source: try c.decodeIfPresent(TripOrigin.self, forKey: .source) ?? .recorded,
            confirmation: try c.decodeIfPresent(TripConfirmation.self, forKey: .confirmation) ?? .confirmed,
            roadFillState: try c.decodeIfPresent(RoadFillState.self, forKey: .roadFillState) ?? .unchecked,
            energyMode: try c.decodeIfPresent(TripEnergyMode.self, forKey: .energyMode) ?? .auto,
            recordingBreaks: try c.decodeIfPresent([Date].self, forKey: .storedRecordingBreaks) ?? []
        )
    }

    var earnedBadges: [Badge] {
        let allBadges = Badge.all
        return earnedBadgeIds.compactMap { id in allBadges.first { $0.id == id } }
    }

    /// Whether this trip carries a NAME — something to print as a heading —
    /// rather than just the date the app stamped on it at save time.
    ///
    /// Three kinds of title reach this property, and only one of them is not a
    /// name:
    ///   • typed by a person in the editor      → a name, whatever it says
    ///   • written by geocoding («Краснодар → Геленджик») → a name
    ///   • the start date, stamped when no place could be resolved → NOT a name
    ///
    /// `titleIsCustom` settles the first case as a fact, which a string
    /// comparison never could: someone who deliberately types «14 Jun, 12:31»
    /// means it, and used to have it silently swallowed. The date check still
    /// covers the third, because that string is one the app wrote itself.
    var hasDisplayableName: Bool {
        guard let t = title?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else {
            return false
        }
        if titleIsCustom { return true }
        return !TripAutoTitle.isAuto(t, startDate: startDate)
    }
}

extension Trip {
    /// Trips classified as junk are auto-discarded after recording. Two cases:
    /// 1. Parking-lot manoeuvres — short distance AND short duration.
    /// 2. CMMotion misfires — capped at walking speed but recorded for long
    ///    enough that they're clearly not a real drive.
    var isJunk: Bool {
        TripJunkClassifier.isJunk(
            distanceMeters: distance,
            durationSeconds: duration,
            maxSpeedMS: maxSpeed
        )
    }

    /// Тот же вопрос на ФИНИШЕ записи, где точки поездки при себе. Отдельно от
    /// `isJunk`, потому что тот зовут и у лёгких поездок из списка, у которых
    /// точек нет ни у одной: правило по точкам выбросило бы там всю историю.
    var finishDiscardReason: TripJunkClassifier.Reason? {
        TripJunkClassifier.finishReason(
            distanceMeters: distance,
            durationSeconds: duration,
            maxSpeedMS: maxSpeed,
            trackPointCount: trackPoints.count
        )
    }
}

/// Shared classifier so post-trip cleanup (MapViewModel.stopRecording) and
/// orphan recovery (TripManager.cleanupOrphanedTrips) can't drift apart.
enum TripJunkClassifier {
    enum Reason: Equatable {
        case tooShort
        case noDrivingSpeed
        /// Ни одной точки GPS. Решается только на финише (`finishReason`).
        case noTrackPoints
    }

    /// Всё в СИ: это ПОРОГИ ЗАПИСИ, а не показ. Мусорная поездка одинакова у
    /// всех, и её границы человеку нигде не называются — тост про удаление
    /// чисел не приводит.
    static func isJunk(distanceMeters: Double, durationSeconds: TimeInterval, maxSpeedMS: Double) -> Bool {
        reason(distanceMeters: distanceMeters, durationSeconds: durationSeconds, maxSpeedMS: maxSpeedMS) != nil
    }

    /// The confirmation and the actual finish share these exact boundaries.
    static func reason(distanceMeters: Double, durationSeconds: TimeInterval, maxSpeedMS: Double) -> Reason? {
        let isParkingManeuver = distanceMeters < AutoTripPolicy.junkTripMinDistance
            && durationSeconds < AutoTripPolicy.junkTripMinDuration
        let isWalkingMisfire = maxSpeedMS * 3.6 < AutoTripPolicy.junkTripWalkingSpeedKmh
            && durationSeconds > AutoTripPolicy.junkTripWalkingMinDuration
        if isParkingManeuver { return .tooShort }
        if isWalkingMisfire { return .noDrivingSpeed }
        return nil
    }

    /// Решение на финише записи, где известно число точек.
    ///
    /// Запись без единой точки GPS не поездка при любой длительности. Правила
    /// по числам её не ловили между двумя и тремя минутами: «слишком короткая»
    /// кончается на 120 с, «пешком» начинается после 180 с, и пустая запись
    /// на 2:30 сохранялась в историю. Android убрал её в сборке 19, правило то
    /// же. Сироту без точек `cleanupOrphanedTrips` удаляет и так.
    static func finishReason(distanceMeters: Double, durationSeconds: TimeInterval,
                             maxSpeedMS: Double, trackPointCount: Int) -> Reason? {
        if trackPointCount == 0 { return .noTrackPoints }
        return reason(distanceMeters: distanceMeters, durationSeconds: durationSeconds, maxSpeedMS: maxSpeedMS)
    }
}

// Manual Equatable: excludes trackPoints (large array kills SwiftUI diffing)
// and rarely-changing fields (tripDescription, vehicleId, fuelUsed,
// elevation, maxSpeed, averageSpeed) that don't affect feed card rendering.
// Includes previewPolyline because async backfill updates it.
extension Trip: Equatable {
    static func == (lhs: Trip, rhs: Trip) -> Bool {
        lhs.id == rhs.id &&
        lhs.title == rhs.title &&
        lhs.distance == rhs.distance &&
        lhs.startDate == rhs.startDate &&
        lhs.endDate == rhs.endDate &&
        lhs.region == rhs.region &&
        lhs.isPrivate == rhs.isPrivate &&
        lhs.excludeFromDiscovery == rhs.excludeFromDiscovery &&
        lhs.photos.count == rhs.photos.count &&
        lhs.previewPolyline == rhs.previewPolyline
    }
}

/// Три уровня видимости поездки (0.9.7), разложенные на обратно совместимую
/// пару флагов `(isPrivate, excludeFromDiscovery)`:
/// - `.onlyMe` — только у себя на устройстве (и в облачном бэкапе, если включён)
/// - `.profileAndFollowers` — публичная в профиле, гараже и «Подписках», но без «Интересного»
/// - `.profileAndDiscovery` — публичная везде, включая ранжированную ленту «Интересное»
enum TripVisibility: String, CaseIterable, Equatable, Hashable, Codable {
    case onlyMe
    case profileAndFollowers
    case profileAndDiscovery

    init(isPrivate: Bool, excludeFromDiscovery: Bool) {
        if isPrivate {
            self = .onlyMe
        } else if excludeFromDiscovery {
            self = .profileAndFollowers
        } else {
            self = .profileAndDiscovery
        }
    }

    var isPrivate: Bool {
        self == .onlyMe
    }

    var excludeFromDiscovery: Bool {
        self == .profileAndFollowers
    }

    var isPublic: Bool {
        !isPrivate
    }

    var systemImage: String {
        switch self {
        case .onlyMe: return "lock.fill"
        case .profileAndFollowers: return "person.2.fill"
        case .profileAndDiscovery: return "globe"
        }
    }
}
