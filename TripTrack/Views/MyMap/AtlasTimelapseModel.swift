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
    @Published private(set) var showsWholeAtlas = false
    @Published private(set) var routeRect: MKMapRect?
    /// Вспышка законченного рисунка: 0 — её нет, иначе сила прямо сейчас. Живёт
    /// `flashDuration` после того, как линия дошла до конца, и только на ходу.
    @Published private(set) var flash: Float = 0
    var hasFocusedTrip: Bool { focusedTripID != nil }
    private var reduceMotion = false

    private let mapViewModel: MyMapViewModel?
    private let tripManager: TripManager?
    private let focusedTripID: UUID?
    private let initialTimelineTrips: [FogTimelineTrip]?
    private var allTrips: [FogTimelineTrip] = []
    private var displayLink: CADisplayLink?
    private var lastTimestamp: CFTimeInterval?
    private var elapsed: TimeInterval = 0
    private var playbackStart: Float = 0
    private var playbackEnd: Float = 1
    private var meshGeneration = 0

    init(mapViewModel: MyMapViewModel, tripManager: TripManager, focusedTripID: UUID? = nil) {
        self.mapViewModel = mapViewModel
        self.tripManager = tripManager
        self.focusedTripID = focusedTripID
        self.initialTimelineTrips = nil
        super.init()
    }

    init(timelineTrips: [FogTimelineTrip], focusedTripID: UUID? = nil) {
        self.mapViewModel = nil
        self.tripManager = nil
        self.focusedTripID = focusedTripID
        self.initialTimelineTrips = timelineTrips
        super.init()
    }

    func prepare() async {
        var trips: [FogTimelineTrip]
        if let initialTimelineTrips {
            trips = initialTimelineTrips
        } else if let mapViewModel, let tripManager {
            var publicTrips = await mapViewModel.publicPreviewTrips(tripManager: tripManager)
            if let focusedTripID, !publicTrips.contains(where: { $0.id == focusedTripID }),
               let missingTrip = await mapViewModel.publicPreviewTrips(
                tripManager: tripManager, only: focusedTripID).first {
                publicTrips.append(missingTrip)
            }
            trips = FogTimelineFactory.makeTrips(from: publicTrips)
        } else {
            return
        }
        allTrips = trips.sorted {
            if $0.startDate != $1.startDate { return $0.startDate < $1.startDate }
            return $0.id.uuidString < $1.id.uuidString
        }
        await installMesh(for: initialTrips)
        play()
    }

    func prepare(timelineTrips: [FogTimelineTrip], device: MTLDevice) async {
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
        await installMesh(for: initialTrips)
        if resume { play() }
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
        let flashes = !reduceMotion
        let total = duration + (flashes ? Self.flashDuration : 0)
        elapsed = min(total, elapsed + max(0, delta))
        let progress = min(1, elapsed / duration)
        let eased = reduceMotion ? progress : progress * progress * (3 - 2 * progress)
        update(cutoff: playbackStart + Float(eased) * (playbackEnd - playbackStart))
        if flashes, elapsed > duration {
            flash = Self.flashEnvelope(Float((elapsed - duration) / Self.flashDuration))
        }
        if elapsed >= total { pause() }
    }

    /// Перемотка пальцем. Проигрывание встаёт, линия встаёт ровно туда, куда
    /// показали, а следующее «Играть» продолжает с этого места: время пересчитано
    /// обратно через ту же плавность, что ведёт линию на ходу.
    func scrub(to fraction: Double) {
        guard isPrepared else { return }
        if isPlaying { pause() }
        let drawn = min(1, max(0, fraction))
        elapsed = (reduceMotion ? drawn : Self.inverseSmoothstep(drawn)) * duration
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

    /// Вспышка короче секунды: дольше она спорит с законченной картой, ради
    /// которой всё и смотрели.
    static let flashDuration: TimeInterval = 0.9
    static let flashPeak: Float = 0.5

    /// Быстрый подъём за четверть вспышки и медленный спад: рисунок вспыхивает и
    /// остывает, а не мигает.
    static func flashEnvelope(_ phase: Float) -> Float {
        let p = min(max(phase, 0), 1)
        let rise: Float = 0.25
        let shape = p < rise ? p / rise : pow(1 - (p - rise) / (1 - rise), 2)
        return flashPeak * shape
    }

    /// Обратная к `3x² − 2x³` на 0…1: из доли рисунка — доля времени.
    static func inverseSmoothstep(_ value: Double) -> Double {
        let y = min(1, max(0, value))
        return 0.5 - sin(asin(1 - 2 * y) / 3)
    }

    /// Свечение головы: десятая часть проигрываемого отрезка (у одной поездки отрезок
    /// узкий, и общее окно накрыло бы её целиком). Во вспышке окно — весь отрезок, и
    /// только он: поездки до этой у «Всего атласа» остаются ровными.
    var glowWindow: Float {
        if flash > 0 { return max(1e-6, (playbackEnd - playbackStart) * 0.9999) }
        return max(0.0015, 0.1 * (playbackEnd - playbackStart))
    }

    /// Во вспышке окно светится ровно, без хвоста фитиля.
    var glowFloor: Float { flash > 0 ? 1 : 0 }

    /// Сила свечения: полная на ходу и плавно гаснет в последние 8 % отрезка, чтобы
    /// законченная карта стояла без фитиля; потом — вспышка.
    var glowGain: Float {
        if flash > 0 { return flash }
        let range = max(playbackEnd - playbackStart, 1e-6)
        let progress = (cutoff - playbackStart) / range
        guard progress > 0 else { return 0 }
        return 0.6 * min(1, max(0, (1 - progress) / 0.08))
    }

    private var initialTrips: [FogTimelineTrip] {
        guard let focusedTripID,
              let index = allTrips.firstIndex(where: { $0.id == focusedTripID }) else {
            return allTrips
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
        let active = mesh.spans.last(where: { $0.t0 <= normalized }) ?? mesh.spans.first
        currentDate = active?.date
        openedKm = mesh.spans.reduce(0) { total, span in
            if normalized >= span.t1 { return total + span.km }
            guard normalized > span.t0, span.t1 > span.t0 else { return total }
            let fraction = Double(normalized - span.t0) / Double(span.t1 - span.t0)
            return total + span.km * min(max(fraction, 0), 1)
        }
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
