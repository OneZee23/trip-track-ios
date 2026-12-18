import Combine
import CoreLocation
import MapKit
import Metal
import QuartzCore

@MainActor
final class AtlasTimelapseModel: NSObject, ObservableObject {
    @Published private(set) var mesh: FogTimedMesh?
    @Published private(set) var cutoff: Float = 0
    @Published private(set) var currentDate: Date?
    @Published private(set) var openedKm: Double = 0
    @Published private(set) var isPlaying = false
    @Published private(set) var isPrepared = false
    @Published private(set) var isLoading = false
    @Published private(set) var showsWholeAtlas = false
    @Published private(set) var routeRect: MKMapRect?
    /// Вспышка законченного рисунка: 0 — её нет, иначе сила прямо сейчас. Живёт
    /// `TimelapseClock.flashDuration` после того, как линия дошла до конца, и только на ходу.
    @Published private(set) var flash: Float = 0
    var hasFocusedTrip: Bool { focusedTripID != nil }
    /// Меш собран, а открывать на нём нечего: кнопок ролика и «Весь атлас» нет.
    var revealsNothing: Bool { isPrepared && (mesh?.isEmpty ?? true) }
    private var reduceMotion = false

    private let mapViewModel: MyMapViewModel?
    private let tripManager: TripManager?
    private let focusedTripID: UUID?
    private let year: Int?
    private let initialTimelineTrips: [FogTimelineTrip]?
    private var allTrips: [FogTimelineTrip] = []
    private var hasLoadedWholeAtlas = false
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval?
    private var elapsed: TimeInterval = 0
    private var playbackStart: Float = 0
    private var playbackEnd: Float = 1
    private var meshGeneration = 0
    private var isClosed = false

    init(mapViewModel: MyMapViewModel, tripManager: TripManager, focusedTripID: UUID? = nil, year: Int? = nil) {
        self.mapViewModel = mapViewModel
        self.tripManager = tripManager
        self.focusedTripID = focusedTripID
        self.year = year
        self.initialTimelineTrips = nil
        super.init()
    }

    init(timelineTrips: [FogTimelineTrip], focusedTripID: UUID? = nil) {
        self.mapViewModel = nil
        self.tripManager = nil
        self.focusedTripID = focusedTripID
        self.year = nil
        self.initialTimelineTrips = timelineTrips
        self.hasLoadedWholeAtlas = true
        super.init()
    }

    func prepare() async {
        isLoading = true
        defer { isLoading = false }
        var trips: [FogTimelineTrip]
        if let initialTimelineTrips {
            trips = initialTimelineTrips
            hasLoadedWholeAtlas = true
        } else if let mapViewModel, let tripManager {
            let publicTrips: [Trip]
            if let focusedTripID {
                // Одна поездка — грузим только её свежую копию; весь атлас
                // подгрузится лениво, если человек нажмёт «Весь атлас».
                publicTrips = await mapViewModel.publicPreviewTrips(tripManager: tripManager, only: focusedTripID)
                hasLoadedWholeAtlas = false
            } else {
                publicTrips = await mapViewModel.publicPreviewTrips(tripManager: tripManager, year: year)
                hasLoadedWholeAtlas = true
            }
            trips = await Task.detached(priority: .userInitiated) {
                FogTimelineFactory.makeTrips(from: publicTrips)
            }.value
        } else {
            return
        }
        allTrips = trips.sorted {
            if $0.startDate != $1.startDate { return $0.startDate < $1.startDate }
            return $0.id.uuidString < $1.id.uuidString
        }
        await installMesh(for: initialTrips)
        // Экран закрыли, пока собирался меш: запускать часы на ушедшем экране
        // незачем (ревью 0.9.6).
        guard !Task.isCancelled, !isClosed else { return }
        play()
    }

    func prepare(timelineTrips: [FogTimelineTrip], device: MTLDevice) async {
        hasLoadedWholeAtlas = true
        allTrips = timelineTrips.sorted {
            if $0.startDate != $1.startDate { return $0.startDate < $1.startDate }
            return $0.id.uuidString < $1.id.uuidString
        }
        await installMesh(for: initialTrips, device: device)
        play()
    }

    func setWholeAtlas(_ enabled: Bool) async {
        guard focusedTripID != nil, enabled != showsWholeAtlas else { return }
        let resume = isPlaying
        pause()
        showsWholeAtlas = enabled
        if enabled, !hasLoadedWholeAtlas, let mapViewModel, let tripManager, let focusedTripID {
            isLoading = true
            var publicTrips = await mapViewModel.publicPreviewTrips(tripManager: tripManager, year: year)
            publicTrips.removeAll { $0.id == focusedTripID }
            publicTrips += await mapViewModel.publicPreviewTrips(tripManager: tripManager, only: focusedTripID)
            let rebuilt = await Task.detached(priority: .userInitiated) {
                FogTimelineFactory.makeTrips(from: publicTrips)
            }.value
            isLoading = false
            guard !Task.isCancelled, !isClosed else { return }
            allTrips = rebuilt.sorted {
                if $0.startDate != $1.startDate { return $0.startDate < $1.startDate }
                return $0.id.uuidString < $1.id.uuidString
            }
            hasLoadedWholeAtlas = true
        }
        await installMesh(for: initialTrips)
        if resume, !isClosed { play() }
    }

    /// Экран ушёл. Сборка меша, начатая до этого, дорабатывает, но часы после неё
    /// не запускает ни подготовка, ни «Весь атлас».
    func close() {
        isClosed = true
        pause()
    }

    func play() {
        guard isPrepared, !isPlaying else { return }
        if cutoff >= playbackEnd { replay() }
        isPlaying = true
        lastTimestamp = nil
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 30, maximum: 60, preferred: 60)
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func pause() {
        isPlaying = false
        lastTimestamp = nil
        displayLink?.invalidate()
        displayLink = nil
        // Пауза посреди вспышки не оставляет рисунок гореть: вспышка — это конец
        // проигрывания, а не его состояние.
        if flash > 0 { flash = 0 }
    }

    func replay() {
        pause()
        elapsed = 0
        update(cutoff: playbackStart)
    }

    func setReduceMotion(_ enabled: Bool) {
        reduceMotion = enabled
    }

    func advance(by delta: TimeInterval) {
        guard isPrepared, isPlaying else { return }
        let clock = clock
        elapsed = min(clock.totalDuration, elapsed + max(0, delta))
        update(cutoff: clock.cutoff(at: elapsed))
        let nextFlash = clock.flash(at: elapsed)
        if nextFlash != flash { flash = nextFlash }
        if elapsed >= clock.totalDuration { pause() }
    }

    /// Перемотка пальцем. Проигрывание встаёт, линия встаёт ровно туда, куда
    /// показали, а следующее «Играть» продолжает с этого места: время пересчитано
    /// обратно через ту же плавность, что ведёт линию на ходу.
    func scrub(to fraction: Double) {
        guard isPrepared else { return }
        if isPlaying { pause() }
        let drawn = min(1, max(0, fraction))
        elapsed = (reduceMotion ? drawn : TimelapseClock.inverseSmoothstep(drawn)) * duration
        update(cutoff: playbackStart + Float(drawn) * (playbackEnd - playbackStart))
    }

    /// Сколько рисунка уже проявлено, 0…1 по проигрываемому отрезку. Это и
    /// положение ползунка перемотки.
    var drawnFraction: Double {
        let range = Double(playbackEnd - playbackStart)
        guard range > 0 else { return 0 }
        return min(1, max(0, Double(cutoff - playbackStart) / range))
    }

    private var duration: TimeInterval { focusedTripID == nil ? 12 : 8 }

    /// Часы проявления с нынешним отрезком. Их же берёт ролик (`AtlasTimelapseExporter`),
    /// поэтому снаружи они видны.
    var clock: TimelapseClock {
        TimelapseClock(playbackStart: playbackStart, playbackEnd: playbackEnd,
                       duration: duration, reduceMotion: reduceMotion)
    }

    /// Свечение считается от СОСТОЯНИЯ — порога и вспышки, — а не от времени: порог
    /// ставит и палец, а пауза посреди вспышки обязана её погасить.
    var glowWindow: Float { currentTimeline.glowWindow }
    var glowGain: Float { currentTimeline.glowGain }
    var glowFloor: Float { currentTimeline.glowFloor }

    private var currentTimeline: FogTimeline { clock.timeline(cutoff: cutoff, flash: flash) }

    private var initialTrips: [FogTimelineTrip] {
        guard let focusedTripID else { return allTrips }
        // Просили одну поездку, а публичного маршрута у неё нет (скрыта целиком,
        // старая без превью): проявлять нечего. Весь атлас вместо неё человек
        // не просил, и в ролик он уехал бы молча (ревью 0.9.6).
        guard let index = allTrips.firstIndex(where: { $0.id == focusedTripID }) else {
            return []
        }
        if showsWholeAtlas { return Array(allTrips[...index]) }
        return [allTrips[index]]
    }

    private func installMesh(for trips: [FogTimelineTrip], device suppliedDevice: MTLDevice? = nil) async {
        meshGeneration += 1
        let generation = meshGeneration
        guard let device = suppliedDevice ?? MTLCreateSystemDefaultDevice() else {
            mesh = nil
            isPrepared = false
            return
        }
        let bounds = FogTimelineFactory.routeRect(for: trips)
        let built = await Task.detached(priority: .userInitiated) {
            FogTimedMesh.build(trips: trips, device: device)
        }.value
        guard generation == meshGeneration else { return }
        mesh = built
        routeRect = bounds
        let focusedSpan = focusedTripID.flatMap { id in built.spans.first { $0.id == id } }
        playbackStart = showsWholeAtlas ? (focusedSpan?.t0 ?? 0) : 0
        playbackEnd = focusedSpan?.t1 ?? 1
        if focusedTripID == nil { playbackStart = 0; playbackEnd = 1 }
        elapsed = 0
        isPrepared = true
        update(cutoff: playbackStart)
    }

    private func update(cutoff value: Float) {
        let normalized = min(max(value, 0), 1)
        cutoff = normalized
        guard let mesh else {
            currentDate = nil
            openedKm = 0
            return
        }
        let caption = mesh.caption(at: normalized)
        currentDate = caption.date
        openedKm = caption.openedKm
    }

    @objc private func tick(_ link: CADisplayLink) {
        guard let lastTimestamp else {
            self.lastTimestamp = link.timestamp
            return
        }
        self.lastTimestamp = link.timestamp
        advance(by: link.timestamp - lastTimestamp)
    }
}
