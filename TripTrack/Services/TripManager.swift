import Foundation
import CoreData
import Combine
import CoreLocation
import UIKit
import OSLog

/// Shares the `gps` category so recording-progress lines (points + km) sit next
/// to raw-fix diagnostics and watchdog restarts in the exported log.
private let gpsLog = Logger(subsystem: "com.triptrack", category: "gps")

final class TripManager: ObservableObject {
    @Published var activeTrip: Trip?
    @Published var isRecording = false {
        didSet {
            // Mirror to a static flag so non-instance-holding services
            // (SyncCoordinator, push handlers) can short-circuit without
            // pulling a TripManager reference through their hierarchy.
            Self.isAnyRecording = isRecording
        }
    }

    /// Process-wide "is any TripManager currently recording" flag. Read by
    /// SyncCoordinator to skip pulls that would clobber live state.
    static private(set) var isAnyRecording = false

    var isPaused: Bool = false {
        didSet {
            guard isPaused != oldValue else { return }
            // Drop the pre-pause fix so the first point after resume doesn't add a
            // cross-pause jump to the distance (a settling/drift fix while parked
            // could otherwise be measured from the spot where pause began).
            if isPaused {
                if isRecording, let entity = activeTripEntity {
                    // Save the boundary immediately: a later recalculation or
                    // process restart must not count movement while paused.
                    let now = recordingNow()
                    let breaks = RecordingBreaks.normalized(
                        CoreDataTripRepository.recordingBreaks(of: entity) + [now])
                    CoreDataTripRepository.setRecordingBreaks(breaks, on: entity)
                    entity.lastModifiedAt = now
                    activeTrip?.recordingBreaks = breaks
                    persistenceController.save()
                }
                lastLocation = nil
                lastDistanceLocation = nil
                recordingContinuity.reset()
                kalmanFilter.reset()
            }
        }
    }

    /// Kalman filter for GPS smoothing and gap prediction
    let kalmanFilter = KalmanLocationFilter()
    private var recordingContinuity = RecordingFixContinuity()
    private var rejectedRecordingFixes = 0
    private var lastRecordingRejectionLog = Date.distantPast
    private let recordedLocationSubject = PassthroughSubject<CLLocation, Never>()

    /// Only points admitted to the saved route may draw the live trail or
    /// discover territory. Raw provider updates still serve the idle GPS HUD.
    var recordedLocationPublisher: AnyPublisher<CLLocation, Never> {
        recordedLocationSubject.eraseToAnyPublisher()
    }

    let repository: TripRepository

    private let locationManager: LocationManager
    private let persistenceController: PersistenceController
    private let recordingNow: () -> Date
    private var cancellables = Set<AnyCancellable>()
    private var activeTripEntity: TripEntity?

    /// A force-quit recording found at launch (0.6.0 recovery prompt).
    /// Stashed by `cleanupOrphanedTrips`; consumed by `adoptRecoverableOrphan`
    /// when the user picks Continue or Finish&Save in the prompt.
    private(set) var recoverableOrphan: Trip?
    private(set) var recoverableOrphanDuration: TimeInterval = 0
    /// True when the recording stopped only moments ago — the app died while
    /// the person was still driving. See `silentResumeWindow`.
    private(set) var recoverableOrphanIsFresh = false

    /// How stale a recording has to be before we ask about it at all.
    ///
    /// The canon calls this a hybrid, and both extremes are wrong. Always
    /// resuming silently (pre-0.6.0) meant a trip you abandoned three hours
    /// ago quietly kept recording. Always asking (0.6.0 as shipped) meant a
    /// crash at a traffic light put a modal in front of a person who is still
    /// driving — the worst possible moment for a decision. Under fifteen
    /// minutes the answer is obvious enough to not ask for it.
    static let silentResumeWindow: TimeInterval = 15 * 60
    private var recoverableOrphanEntity: TripEntity?

    /// Adopts the stashed orphan as the ACTIVE recording (shared by both
    /// prompt actions — Finish&Save immediately runs the stop pipeline on
    /// top). Returns nil when there is nothing to recover, or when another
    /// recording already started meanwhile (adopting would overwrite the
    /// live activeTripEntity; the orphan stays stashed for the next launch).
    func adoptRecoverableOrphan() -> Trip? {
        guard !isRecording else { return nil }
        guard let entity = recoverableOrphanEntity, let trip = recoverableOrphan else { return nil }
        activeTripEntity = entity
        activeTrip = trip
        isRecording = true
        lastLocation = nil
        lastDistanceLocation = nil
        // Восстановленная запись уже может нести отметки — счётчик для Live
        // Activity берём по факту, иначе первое нажатие флажка показало бы «1»
        // при трёх отметках в базе.
        checkpointCount = activeTripEntity?.checkpoints?.count ?? 0
        unsavedPointCount = 0
        lastSaveTime = Date()
        kalmanFilter.reset()
        recordingContinuity.reset()
        rejectedRecordingFixes = 0
        locationManager.startTracking()
        // Журнал сырых фиксов переживает процесс на диске, а актор — нет:
        // после убийства это НОВЫЙ `RawFixLog`, который своего файла не
        // помнит. `resume` дописывает в существующий файл поездки, а не
        // затирает его, как сделал бы `begin`.
        Task { await RawFixLog.shared.resume(tripId: trip.id) }
        recoverableOrphan = nil
        recoverableOrphanEntity = nil
        return trip
    }

    /// Последняя ЗАПИСАННАЯ точка — якорь формы трека. Двигается часто.
    private var lastLocation: CLLocation?

    /// Последнее место, с которого считались километры, — якорь расстояния.
    /// Двигается редко, ровно теми же пятью метрами, что и до 0.6.5.
    ///
    /// Зачем два якоря вместо одного. До 0.6.5 «точка записана» и «километры
    /// посчитаны» были одним событием: пять метров — и то, и другое. В 0.6.5
    /// форма пишется втрое чаще, чтобы во дворе был виден каждый манёвр. Если
    /// бы километры поехали за формой, шум GPS начал бы копиться посекундно и
    /// одометр вырос бы сам собой — та самая беда, которую чинили в 0.5.7–0.5.8.
    /// Поэтому расстояние осталось при своём якоре и своих правилах, и его
    /// поведение не изменилось ни на метр.
    private var lastDistanceLocation: CLLocation?
    private var unsavedPointCount = 0
    private var lastSaveTime = Date()
    private let saveBatchSize = 10
    private let saveInterval: TimeInterval = 15

    init(locationManager: LocationManager, persistenceController: PersistenceController = .shared,
         repository: TripRepository? = nil, recordingNow: @escaping () -> Date = Date.init) {
        self.locationManager = locationManager
        self.persistenceController = persistenceController
        self.repository = repository ?? CoreDataTripRepository(persistenceController: persistenceController)
        self.recordingNow = recordingNow

        locationManager.$currentLocation
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] (update: LocationUpdate) in
                self?.handleNewLocation(update.toCLLocation())
            }
            .store(in: &cancellables)

        // Auto-retry geocoding when network comes back
        CacheManager.shared.networkRestored
            .sink { [weak self] in
                self?.retryGeocodingForUntitledTrips()
            }
            .store(in: &cancellables)

        cleanupOrphanedTrips()
    }

    /// `isTransfer` штампуется ЗДЕСЬ, а не через `setTransfer` после старта:
    /// тот обнуляет `vehicleId` и пересчитывает одометры, а делать это на
    /// поездке нулевой длины незачем — и один из двух вызовов обязательно
    /// оказался бы не в том порядке.
    func startTrip(vehicleId: UUID? = nil, isTransfer: Bool = false,
                   confirmation: TripConfirmation = .confirmed) {
        let context = persistenceController.container.viewContext
        let entity = TripEntity(context: context)
        entity.id = UUID()
        entity.startDate = Date()
        entity.distance = 0
        entity.maxSpeed = 0
        entity.averageSpeed = 0
        entity.vehicleId = vehicleId
        entity.isTransfer = isTransfer
        entity.fuelCurrency = FuelCurrency.current
        entity.lastModifiedAt = Date()
        entity.userId = SettingsManager.shared.localUserId
        // New trips are private by default; owner can toggle visibility from the trip detail.
        entity.isPrivate = true
        entity.confirmation = confirmation.rawValue
        persistenceController.save()

        activeTripEntity = entity
        guard let tripId = entity.id, let startDate = entity.startDate else { return }
        // Журнал сырых фиксов открывается вместе с поездкой (спека §2.7):
        // без файла на диске «GPS не работал» и «GPS работал, но фиксы
        // выбросили» неразличимы даже по экспорту лога.
        Task { await RawFixLog.shared.begin(tripId: tripId) }
        // Carry the vehicle into the in-memory Trip too — it's already stamped
        // on the entity above, but consumers reading activeTrip.vehicleId (e.g.
        // the recording UI) would otherwise see nil.
        activeTrip = Trip(
            id: tripId,
            startDate: startDate,
            isTransfer: isTransfer,
            vehicleId: vehicleId,
            confirmation: confirmation
        )
        isRecording = true
        lastLocation = nil
        lastDistanceLocation = nil
        checkpointCount = 0
        unsavedPointCount = 0
        lastSaveTime = Date()
        kalmanFilter.reset()
        recordingContinuity.reset()
        rejectedRecordingFixes = 0
        locationManager.startTracking()
        ProductAnalytics.shared.recordingStarted(id: tripId)
    }

    /// Backdate the active trip's start time (for auto-start recovery)
    func backdateTrip(to date: Date) {
        guard let entity = activeTripEntity else { return }
        entity.startDate = date
        activeTrip = activeTrip.map { trip in
            var updated = trip
            updated.startDate = date
            return updated
        }
        persistenceController.save()
        // Notify the live UI (MapViewModel) so its `recordingStartDate`
        // and the duration timer match the entity's new wall-clock start.
        // Without this, the on-screen timer reads ~0:00 for an auto-trip
        // that actually began 5–10 minutes ago.
        NotificationCenter.default.post(
            name: .tripStartDateBackdated,
            object: date,
        )
    }

    /// Restamp the currently recording trip's vehicle (e.g. when a linked
    /// Bluetooth stereo connects seconds after motion auto-start).
    func restampActiveTripVehicle(_ vehicleId: UUID) {
        guard isRecording, let entity = activeTripEntity, !entity.isTransfer else { return }
        guard entity.vehicleId != vehicleId else { return }
        entity.vehicleId = vehicleId
        entity.lastModifiedAt = Date()
        activeTrip = activeTrip.map { trip in
            var updated = trip
            updated.vehicleId = vehicleId
            return updated
        }
        persistenceController.save()
    }

    @discardableResult
    func stopTrip(suggestedEndDate: Date? = nil) -> Trip? {
        let saveStartedAt = Date()
        locationManager.stopTracking()
        Task { await RawFixLog.shared.end() }
        isRecording = false

        guard let entity = activeTripEntity else { return nil }
        // Priority: trimmed tail (most precise — uses actual track point
        // timestamps) → caller-supplied hint (e.g. AutoTripService passes the
        // last distance-change time when auto-stopping after stale window) →
        // now. The hint matters when the trip stopped moving but no
        // stationary track points were recorded — `TripManager.handleNewLocation`
        // filters out drift / sub-5m points so a parked-and-quiet tail can
        // contain zero new points, leaving `trimmedEndDate` unable to detect
        // it. Without the hint, an auto-stop fired 15 min after the user
        // really parked would record a 65-min trip for a 50-min drive.
        // Clamped to the start: `suggestedEndDate` comes from the auto-stop's
        // last-movement timestamp, and a stale tracker could hand back a moment
        // from BEFORE this trip began — which persisted a negative duration and
        // a negative average speed, and drew a trip that ended before it
        // started everywhere those two numbers are shown.
        entity.endDate = recordingEndDate(for: entity, suggested: suggestedEndDate, now: Date())
        entity.lastModifiedAt = Date()
        updateEntityStats(entity)
        generatePreviewPolyline(for: entity)
        let savedLocally = persistenceController.save()

        let completedTrip = entity.id.flatMap { repository.fetchTripDetail(id: $0) }
        if let id = entity.id {
            ProductAnalytics.shared.recordingFinished(
                id: id, saved: savedLocally,
                eligible: completedTrip.map { $0.finishDiscardReason == nil } ?? false,
                elapsed: max(0, Date().timeIntervalSince(saveStartedAt)))
        }

        geocodeAndNameTrip(entity: entity)
        deleteDemoTripIfNeeded()

        activeTrip = nil
        activeTripEntity = nil
        lastLocation = nil
        lastDistanceLocation = nil
        checkpointCount = 0

        return completedTrip
    }

    /// Compute only when the confirmation opens or is accepted; recalculating
    /// the full odometer in a SwiftUI body would walk a long track every second.
    func recordingFinishPreview(now: Date = Date(), suggestedEndDate: Date? = nil) -> RecordingFinishPreview? {
        guard isRecording, let entity = activeTripEntity, let id = entity.id else { return nil }
        let end = recordingEndDate(for: entity, suggested: suggestedEndDate, now: now)
        let stats = finalRecordingStats(entity)
        return RecordingFinishPreview(tripID: id, endDate: end, distance: stats.distance,
                                      duration: end.timeIntervalSince(entity.startDate ?? end),
                                      maxSpeed: stats.maxSpeed,
                                      trackPointCount: entity.trackPoints?.count ?? 0)
    }

    private func recordingEndDate(for entity: TripEntity, suggested: Date?, now: Date) -> Date {
        let proposed = trimmedEndDate(for: entity) ?? suggested ?? now
        return max(proposed, entity.startDate ?? proposed)
    }

    /// Returns a trimmed endDate if the trip ends with a stationary tail.
    /// Walks the track points backwards and returns the timestamp of the last
    /// meaningful movement (≥7 km/h, confirmed by an adjacent point also moving).
    /// Only trims when the stationary tail exceeds 60 seconds — short stops at
    /// lights/parking are preserved.
    private func trimmedEndDate(for entity: TripEntity) -> Date? {
        let points = entity.orderedTrackPoints
        guard points.count > 2 else { return nil }

        let movingThresholdMs: Double = 2.0 // ~7.2 km/h — clearly driving, not parking
        let minTailToTrim: TimeInterval = 60

        // Find the last index where the point AND its predecessor are both moving.
        var lastMovingIdx: Int?
        for i in stride(from: points.count - 1, through: 1, by: -1) {
            if points[i].speed > movingThresholdMs && points[i - 1].speed > movingThresholdMs {
                lastMovingIdx = i
                break
            }
        }

        guard let idx = lastMovingIdx,
              let lastMovingTs = points[idx].timestamp,
              let tailTs = points.last?.timestamp else { return nil }

        let tailDuration = tailTs.timeIntervalSince(lastMovingTs)
        return tailDuration >= minTailToTrim ? lastMovingTs : nil
    }

    func fetchTrips() -> [Trip] {
        repository.fetchAllTrips()
    }

    func fetchDraftTrips() -> [Trip] {
        repository.fetchDraftTrips()
    }

    /// Async variant of `fetchTrips()` for callers that can wait — like the
    /// Feed view's pull-to-refresh handler. Off-loads the CoreData read from
    /// the main thread so the refresh spinner doesn't freeze on iPhone 12+
    /// with sizable trip libraries. Falls back to the sync path for mocked
    /// `TripRepository` implementations in tests.
    func fetchTripsAsync() async -> [Trip] {
        if let coreRepo = repository as? CoreDataTripRepository {
            return await coreRepo.fetchAllTripsAsync()
        }
        return repository.fetchAllTrips()
    }

    func hasAnyPrivateTrip() -> Bool {
        repository.hasAnyPrivateTrip()
    }

    func fetchTrips(limit: Int, offset: Int) -> [Trip] {
        repository.fetchTrips(limit: limit, offset: offset)
    }

    func fetchTripsModifiedSince(_ date: Date) -> [Trip] {
        repository.fetchTripsModifiedSince(date)
    }

    /// Поездки в окне дат, без точек трека. Нужна раскладке энергии гибрида:
    /// запас хода тратится по дню, и соседей по дню надо знать (0.8.3).
    func fetchTrips(from start: Date, to end: Date) -> [Trip] {
        repository.fetchTrips(from: start, to: end)
    }

    func fetchTripsForMap() -> [Trip] {
        repository.fetchTripsForMap()
    }

    func fetchTripCount() -> Int {
        repository.fetchTripCount()
    }

    func fetchLastTripDate() -> Date? {
        repository.fetchLastTripDate()
    }

    func fetchTripStats() -> (count: Int, totalDistance: Double) {
        repository.fetchTripStats()
    }

    func fetchTotalDistance() -> Double {
        repository.fetchTotalDistance()
    }

    func deleteTrip(id: UUID) {
        // Snapshot photo IDs BEFORE the soft-delete so we can cancel any
        // queued uploads for them. Without this, a `.photo .upload` could
        // run AFTER the trip was deleted client-side, landing a permanent
        // orphan blob in R2 (server cascade only deletes the photo *row*,
        // not the R2 object since the upload pre-creates that key).
        let photoIds = repository.fetchTripDetail(id: id)?.photos.map(\.id) ?? []
        Task { @MainActor in
            SyncQueue.shared.cancelOperations(for: id, entityType: .trip)
            for pid in photoIds {
                SyncQueue.shared.cancelOperations(for: pid, entityType: .photo)
            }
        }
        Task { @MainActor in
            PlaceManager.shared.forget(tripId: id)
            // A deleted trip leaves «Витрина» here and now: absent trips are
            // otherwise kept as pins from another phone, and three of them
            // would block pinning anything else, with nothing left to unpin.
            SettingsManager.shared.unpinTrip(id)
        }
        // Сырой лог фиксов уезжает вместе с поездкой (спека §3.2): «Удалить»
        // черновика — это, возможно, чей-то чужой путь, и координаты не
        // должны остаться на диске оттого, что их нашли в CSV, а не в базе.
        Task { await RawFixLog.shared.remove(tripId: id) }
        // «Твоя?» этой поездки — ОДНОЙ дверью на ЛЮБОЙ путь удаления (баннер
        // на экране поездки, «…», `DraftDecisionQueue`), а не только на выход
        // через очередь: иначе «Удалить» с экрана поездки оставляло бы
        // позади доставленное уведомление с мёртвыми кнопками и тапом в
        // удалённую поездку (ревью раунда 1 фикса №1). Нет такого
        // уведомления — вызов no-op.
        NotificationManager.shared.clearDraftPrompt(tripId: id)
        // Общее «Пишу поездку» — только когда СЕЙЧАС ничего не пишется:
        // иначе удаление старого черновика погасило бы уведомление о
        // поездке, которая едет прямо сейчас.
        if activeTrip == nil {
            NotificationManager.shared.clearDraftStartedNotice()
        }
        repository.deleteTrip(id: id)
    }

    /// Перевести черновик в подтверждённые. `false` — поездки нет или она уже
    /// подтверждена: вход в мир дважды недопустим.
    @discardableResult
    func setConfirmation(_ confirmation: TripConfirmation, tripId: UUID) -> Bool {
        guard confirmation == .confirmed,
              let entity = repository.fetchEntity(id: tripId),
              entity.confirmation == TripConfirmation.draft.rawValue else { return false }
        entity.confirmation = confirmation.rawValue
        entity.lastModifiedAt = Date()
        persistenceController.save()
        return true
    }

    /// Удалить черновик без следа. На сервере его не было никогда
    /// (`serverCreatedAt == nil`), поэтому `deleteTrip` удаляет строку сразу,
    /// без надгробия. Подтверждённую поездку не трогает.
    @discardableResult
    func discardDraft(id: UUID) -> Bool {
        guard repository.fetchEntity(id: id)?.confirmation == TripConfirmation.draft.rawValue else { return false }
        deleteTrip(id: id)
        return true
    }

    func purgeSoftDeletedTrips() {
        repository.purgeSoftDeletedTrips()
    }

    func tripDetail(id: UUID) -> Trip? {
        repository.fetchTripDetail(id: id)
    }

    func tripDetailAsync(id: UUID) async -> Trip? {
        await repository.fetchTripDetailAsync(id: id)
    }

    func fetchTripsForMapAsync() async -> [Trip] {
        await repository.fetchTripsForMapAsync()
    }

    func fetchTripDetailsAsync(ids: [UUID]) async -> [UUID: Trip] {
        await repository.fetchTripDetailsAsync(ids: ids)
    }

    // MARK: - Orphan Cleanup & Recovery

    /// Max age for a restorable orphan trip. Raised 1h→6h so a long road trip
    /// whose app was killed mid-drive (memory pressure / reboot) still resumes as
    /// ONE track when reopened later the same day, instead of silently splitting.
    /// During a manual pause, location stays active and keeps the app alive, so an
    /// overnight pause survives without needing recovery at all. 6h bounds the
    /// "forgot to stop" case (a far-older orphan is treated as genuinely abandoned).
    private static let maxRestorableAge: TimeInterval = 6 * 3600

    /// Called on init: finds trips with no endDate (app was killed mid-recording).
    /// Recent orphans (< maxRestorableAge) are restored as active recording.
    /// Old orphans are closed or deleted (junk).
    private func cleanupOrphanedTrips() {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        request.predicate = NSPredicate(format: "endDate == nil")

        // NOTE: orphan absence must NOT short-circuit the Live Activity sweep
        // below — a trip stopped cleanly (endDate set) leaves zero orphans yet a
        // lingering Lock-Screen card can still outlive the process. So we fetch
        // (possibly empty) and only gate the orphan PROCESSING on non-empty.
        let orphans = (try? context.fetch(request)) ?? []

        if !orphans.isEmpty {
            // First pass: drop empty/junk orphans, collect the rest with their last point time.
            var candidates: [(entity: TripEntity, lastTimestamp: Date)] = []
            for entity in orphans {
                let points = entity.orderedTrackPoints

                if points.isEmpty {
                    context.delete(entity)
                    continue
                }

                let lastTimestamp = points.compactMap { $0.timestamp }.max() ?? Date()
                let actualDuration = max(0, entity.startDate.map { lastTimestamp.timeIntervalSince($0) } ?? 0)
                // Классификатор говорит в СИ — как и сама сущность, у которой
                // `maxSpeed` метры в секунду. Перевода между ними больше нет.
                let isJunk = TripJunkClassifier.isJunk(
                    distanceMeters: entity.distance,
                    durationSeconds: actualDuration,
                    maxSpeedMS: entity.maxSpeed
                )

                if isJunk {
                    context.delete(entity)
                    continue
                }
                candidates.append((entity, lastTimestamp))
            }

            // Stash at most ONE orphan — the most recent — as RECOVERABLE.
            // 0.6.0 (Figma 505:119): the app no longer silently resumes the
            // recording; a launch-time prompt offers «Продолжить запись» /
            // «Завершить и сохранить» (never discard — non-junk orphans are
            // always preserved). Every OTHER orphan is closed (endDate set)
            // so it can never linger as a zombie that re-triggers recovery.
            let mostRecent = candidates.max { $0.lastTimestamp < $1.lastTimestamp }
            for (entity, lastTimestamp) in candidates {
                let isTheOne = entity === mostRecent?.entity
                let age = Date().timeIntervalSince(lastTimestamp)
                guard isTheOne, age < Self.maxRestorableAge, let tripId = entity.id, let startDate = entity.startDate else {
                    entity.endDate = lastTimestamp // older / too-old / malformed → close it
                    continue
                }
                recoverableOrphanEntity = entity
                recoverableOrphan = Trip(
                    id: tripId,
                    startDate: startDate,
                    distance: entity.distance,
                    maxSpeed: entity.maxSpeed,
                    averageSpeed: entity.averageSpeed,
                    vehicleId: entity.vehicleId,
                    confirmation: CoreDataTripRepository.confirmation(of: entity),
                    recordingBreaks: CoreDataTripRepository.recordingBreaks(of: entity)
                )
                recoverableOrphanDuration = lastTimestamp.timeIntervalSince(startDate)
                recoverableOrphanIsFresh = age < Self.silentResumeWindow
            }

            persistenceController.save()
        }

        // Sweep ANY lingering Live Activities on launch when we're not
        // actively recording — without this a force-quit leaves the prior
        // banner on Lock Screen / Dynamic Island until iOS times it out (~8h).
        // Runs even with zero orphans (the clean-stop case), which the old
        // early-return skipped. When we DID restore a recording above,
        // isRecording is true, so the live card is correctly left intact.
        // `endActivity()` walks `Activity<TripActivityAttributes>.activities`
        // off the main thread: at cold start ActivityKit can take seconds to
        // answer (see `LiveActivityManager.sweepLingering`).
        if !isRecording {
            Task { @MainActor in
                LiveActivityManager.shared.endActivity()
            }
        }
    }

    // MARK: - Отметки на маршруте

    /// Поставить отметку прямо на ходу — кнопкой на Live Activity или на экране записи.
    ///
    /// Километры берём из накопленного одометра поездки, а не пересчитываем по
    /// точкам: он уже посчитан пятиметровым шагом и по определению сходится с
    /// итогом поездки. Пересчёт дал бы то же число дороже и с риском разойтись.
    @discardableResult
    func markCheckpoint(name: String? = nil) -> TripCheckpoint? {
        guard isRecording, let entity = activeTripEntity,
              let tripId = entity.id, let start = entity.startDate else { return nil }
        // Место берём последнее записанное: оно уже прошло фильтр точности и
        // Калмана, в отличие от сырого фикса.
        guard let here = lastLocation ?? locationManager.currentLocation.map({
            CLLocation(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude)
        }) else { return nil }

        let now = Date()
        let checkpoint = TripCheckpoint(
            timestamp: now,
            latitude: here.coordinate.latitude,
            longitude: here.coordinate.longitude,
            distanceFromStart: entity.distance,
            elapsedFromStart: now.timeIntervalSince(start),
            name: name
        )
        let saved = repository.addCheckpoint(checkpoint, to: tripId)
        if saved != nil {
            checkpointCount += 1
            nameCheckpointFromPlace(id: checkpoint.id, tripId: tripId, coordinate: here.coordinate)
            // За рулём история нового места не считается — см.
            // `PlaceManager.deferHistory`.
            let recording = isRecording
            Task { @MainActor in
                PlaceManager.shared.registerCheckpoint(checkpoint, tripId: tripId, recording: recording)
            }
        }
        return saved
    }

    func updateCheckpoint(id: UUID, name: String?, photoId: UUID?, photoIds: [UUID]) {
        guard let tripId = repository.updateCheckpoint(
            id: id, name: name, photoId: photoId, photoIds: photoIds) else { return }
        enqueueTripUpdate(tripId)
    }

    /// Прикрепить снимок к отметке и сделать его обложкой — «Отметить это
    /// место» из просмотрщика. Прочие прикреплённые остаются.
    func attachPhoto(_ photoId: UUID, toCheckpoint checkpoint: TripCheckpoint) {
        var ids = checkpoint.photoIds
        if !ids.contains(photoId) { ids.append(photoId) }
        updateCheckpoint(id: checkpoint.id, name: checkpoint.name, photoId: photoId, photoIds: ids)
    }

    func deleteCheckpoint(id: UUID) {
        guard let tripId = repository.deleteCheckpoint(id: id) else { return }
        enqueueTripUpdate(tripId)
    }

    /// Как ехал плагин-гибрид — правка поездки, и уезжает она той же дверью,
    /// что отметки и отрезки: репозиторий взводит `pendingUpload`, очередь
    /// ставит сюда. Соседние поездки того же дня пересчитывать не нужно —
    /// раскладка нигде не хранится, её считает `EnergyEstimate` при показе.
    func setEnergyMode(_ mode: TripEnergyMode, forTrip tripId: UUID) {
        repository.setEnergyMode(mode, forTrip: tripId)
        enqueueTripUpdate(tripId)
    }

    // MARK: - Отрезки между отметками (0.6.8)

    /// Отрезки едут внутри поездки, как отметки, — значит любая правка отрезка
    /// это правка поездки, и её надо поставить в очередь синка. Без этого
    /// отрезок жил бы до первого pull: сервер вернул бы список без него и
    /// «заменил целиком».
    @discardableResult
    func addSegment(tripId: UUID, from: UUID, to: UUID) -> TripSegment? {
        // Та же пара в любом направлении — тот же отрезок: репозиторий вернёт
        // прежний и ничего не запишет. Ставить поездку в очередь синка тогда
        // не за чем: апсерт уехал бы с теми же сегментами, что и в прошлый раз.
        let before = repository.segments(forTrip: tripId)
        guard let segment = repository.addSegment(
            tripId: tripId, fromCheckpointId: from, toCheckpointId: to) else { return nil }
        guard !before.contains(where: { $0.id == segment.id }) else { return segment }
        enqueueTripUpdate(tripId)
        return segment
    }

    func updateSegment(id: UUID, name: String?) {
        guard let tripId = repository.updateSegment(id: id, name: name) else { return }
        enqueueTripUpdate(tripId)
    }

    func deleteSegment(id: UUID) {
        guard let tripId = repository.deleteSegment(id: id) else { return }
        enqueueTripUpdate(tripId)
    }

    /// Как у названия и заметок: правка поездки → операция в очередь синка.
    private func enqueueTripUpdate(_ tripId: UUID) {
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: tripId, action: .update))
        }
    }

    /// Поставить отметку на УЖЕ записанной поездке — пальцем по маршруту.
    @discardableResult
    func addCheckpoint(
        to tripId: UUID, at fix: TripRouteLocator.Fix, name: String? = nil, photoId: UUID? = nil
    ) -> TripCheckpoint? {
        let checkpoint = TripCheckpoint(
            timestamp: fix.timestamp,
            latitude: fix.coordinate.latitude,
            longitude: fix.coordinate.longitude,
            distanceFromStart: fix.distanceFromStart,
            elapsedFromStart: fix.elapsedFromStart,
            name: name,
            photoId: photoId,
            photoIds: photoId.map { [$0] } ?? []
        )
        let saved = repository.addCheckpoint(checkpoint, to: tripId)
        if saved != nil {
            enqueueTripUpdate(tripId)
            nameCheckpointFromPlace(id: checkpoint.id, tripId: tripId, coordinate: fix.coordinate)
            // Отметку пальцем по карте ставят и во время чужой записи — тогда
            // история тоже ждёт финиша.
            let recording = isRecording
            Task { @MainActor in
                PlaceManager.shared.registerCheckpoint(checkpoint, tripId: tripId, recording: recording)
            }
        }
        return saved
    }

    /// Дать отметке имя по месту: «Джубга», «Дивноморское».
    ///
    /// Человек ставит отметку ради «сколько до моря» — и на ролике должно быть
    /// написано «Джубга · 1:30», а не «#2 · 1:30». Печатать имя за рулём
    /// некогда, значит его должен принести геокодер. Сначала спрашиваем свой
    /// кэш (он же наполняется названиями поездок), потом систему. Всё
    /// лучшее-по-возможности: нет сети — отметка остаётся с номером, и это
    /// нормально.
    func nameCheckpointFromPlace(id: UUID, tripId: UUID, coordinate: CLLocationCoordinate2D) {
        if let cached = lookupGeocodeCache(for: coordinate)?.locality, !cached.isEmpty {
            applyPlaceName(cached, toCheckpoint: id, tripId: tripId)
            return
        }
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        CLGeocoder().reverseGeocodeLocation(location, preferredLocale: Self.geocodeLocale) { [weak self] placemarks, _ in
            guard let self, let mark = placemarks?.first else { return }
            let name = mark.locality ?? mark.subLocality ?? mark.name
            guard let name, !name.isEmpty else { return }
            Task { @MainActor in
                self.saveGeocodeCache(for: coordinate, locality: mark.locality, region: mark.administrativeArea)
                self.applyPlaceName(name, toCheckpoint: id, tripId: tripId)
            }
        }
    }

    /// Имя от человека — священно. Дефолтное «Отметка N» и пустое — можно менять.
    private func applyPlaceName(_ name: String, toCheckpoint id: UUID, tripId: UUID) {
        guard let trip = repository.fetchTripDetail(id: tripId),
              let checkpoint = trip.checkpoints.first(where: { $0.id == id }) else { return }
        // Дефолтное имя — ровно «Отметка 7» на любом языке, не «Отметка у моря»:
        // второе написал человек, и его геокодер не трогает.
        let current = checkpoint.name ?? ""
        guard CheckpointDefaultName.looksLikeDefaultCheckpointName(current) else { return }
        repository.updateCheckpoint(
            id: id, name: name, photoId: checkpoint.photoId, photoIds: checkpoint.photoIds)
        Task { @MainActor in
            PlaceManager.shared.adoptName(name, forCheckpoint: id, tripId: tripId)
        }
        enqueueTripUpdate(tripId)
        NotificationCenter.default.post(name: .tripCheckpointsChanged, object: tripId)
    }

    /// Сколько отметок у текущей записи — для отклика на Live Activity.
    @Published private(set) var checkpointCount: Int = 0

    // MARK: - Private

    private let minRecordDistance: Double = 5.0   // ignore points closer than 5m to last
    private let driftSpeedThreshold: Double = 1.0  // m/s — GPS reports "stationary"
    private let driftCalcSpeedLimit: Double = 5.0  // m/s — but distance says "moving"

    // MARK: Плотность формы трека (0.6.5)

    /// Ниже этой скорости точки формы не пишем: машина стоит, а рисовать её
    /// дрожание на парковке — значит рисовать кляксу вместо места стоянки.
    ///
    /// Спрашиваем СЫРУЮ скорость от GPS, а не оценку фильтра, и это выбор, а не
    /// небрежность. На малом ходу они меряют разное: сырая приходит с доплера и
    /// у стоящей машины честно равна нулю, а оценка фильтра на стоянке гуляет
    /// от шума позиции — до полуметра в секунду и выше. Порог по фильтру
    /// пришлось бы поднимать до метра в секунду, а это 3,6 км/ч, то есть
    /// быстрее, чем паркуются задним ходом: самый нужный манёвр опять остался
    /// бы без точек. Проверено тестами `testAParkedCarWritesNothing` и
    /// `testTheSlowestParkingCrawlIsRecordedToo` — они держат эти два края.
    ///
    /// Когда GPS скорости не знает (отрицательная), правило просто не
    /// срабатывает, и остаётся прежнее пятиметровое — то есть поведение до
    /// 0.6.5. Отступать в заведомо рабочее лучше, чем гадать.
    private let shapeMinSpeed: Double = 0.5
    /// Метр — пол смещения для частых точек. Меньше метра — это уже шум.
    private let shapeMinDistance: Double = 1.0
    /// Не чаще трёх точек в секунду, что бы ни присылала система.
    private let shapeMinInterval: TimeInterval = 1.0 / 3.0
    /// Поворот на столько градусов — повод записать точку не дожидаясь секунды.
    private let shapeCourseDelta: Double = 12.0

    /// Писать ли точку ФОРМЫ трека.
    ///
    /// Правило расширено ровно в одну сторону: всё, что писалось до 0.6.5,
    /// пишется и сейчас (первая же строка — прежние пять метров), а сверху
    /// добавились частые точки на ходу. Это и есть гарантия, что новая запись
    /// не может потерять ничего из старой — только добавить.
    ///
    /// Добавляет она там, где раньше было пусто. Пятиметровый порог считает
    /// точки в метрах, а не в секундах, поэтому на трассе он тратил бюджет
    /// впустую, а во дворе на пяти километрах в час отдавал одну точку в три с
    /// половиной секунды — за которые машина успевала развернуться. Отсюда и
    /// «срезанные углы»: их некому было нарисовать.
    private func shouldStoreShapePoint(
        _ candidate: CLLocation,
        since last: CLLocation,
        rawSpeed: Double
    ) -> Bool {
        let meters = candidate.distance(from: last)
        if meters >= minRecordDistance { return true }

        guard rawSpeed >= shapeMinSpeed, meters >= shapeMinDistance else { return false }

        let dt = candidate.timestamp.timeIntervalSince(last.timestamp)
        guard dt >= shapeMinInterval else { return false }
        if dt >= 1.0 { return true }

        return GeometryUtils.courseDelta(candidate.course, last.course) >= shapeCourseDelta
    }

    /// Не `private` ровно затем, чтобы тест мог позвать его напрямую:
    /// настоящий путь идёт через `@Published private(set) currentLocation`,
    /// которое извне не выставить, а пересборка `activeTrip` здесь уже дважды
    /// теряла поля поездки, и ловить это на устройстве дорого.
    func handleNewLocation(_ location: CLLocation) {
        guard isRecording, !isPaused, let entity = activeTripEntity else { return }

        // Мусор отсеял шлюз провайдера (`FixGate`); здесь та же граница для
        // иных источников (симулятор, стенд), чтобы запись не приняла больше,
        // чем пропускает шлюз.
        guard location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= FixGate.recordingAccuracyLimit else { return }

        // The provider's accuracy/speed checks cannot catch a position jump
        // with a plausible reported speed. Reject it before Kalman assimilates
        // it: removing the odometer segment afterwards still corrupts the map
        // and the filter's next velocity estimate.
        if let reason = recordingContinuity.rejection(for: location) {
            rejectedRecordingFixes += 1
            let now = Date()
            if rejectedRecordingFixes == 1 || now.timeIntervalSince(lastRecordingRejectionLog) >= 30 {
                lastRecordingRejectionLog = now
                gpsLog.notice("recording rejected raw fix: reason=\(reason.rawValue, privacy: .public) total=\(self.rejectedRecordingFixes)")
            }
            return
        }

        // Грубый фикс (хуже 65 м) рисует форму, но в километры не идёт
        // (спека §2.2). Фильтр Калмана его видит: дисперсия измерения у него
        // `accuracy²`, и такой фикс сдвигает оценку во много раз слабее
        // хорошего. Живой фикс никогда не интерполирован.
        let countsForDistance = TripDistanceGate.countsForDistance(
            horizontalAccuracy: location.horizontalAccuracy, isInterpolated: false)

        // Smooth through Kalman filter
        let filtered = kalmanFilter.processGPSUpdate(location)
        // The smoother returns its last observation for correlated duplicate
        // deliveries. It must not create another stored point at that old time.
        if let last = lastLocation, filtered.timestamp <= last.timestamp { return }
        let recordingSpeed: Double
        if TripDistanceGate.isPlausibleSpeed(filtered.speed) {
            recordingSpeed = filtered.speed
        } else if TripDistanceGate.isPlausibleSpeed(location.speed) {
            recordingSpeed = location.speed
        } else if countsForDistance, let anchor = lastDistanceLocation {
            // No measured speed after reacquisition: retain the plausible
            // chord-average estimate instead of turning "unknown" into a stop.
            let dt = filtered.timestamp.timeIntervalSince(anchor.timestamp)
            let estimate = dt > 0 ? filtered.distance(from: anchor) / dt : -1
            recordingSpeed = TripDistanceGate.isPlausibleSpeed(estimate) ? estimate : 0
        } else {
            recordingSpeed = 0
        }

        // --- Километры ---
        // Свой якорь и прежние правила: пять метров, защита от дрейфа, проверка
        // правдоподобия. Считается ДО решения о записи точки, потому что путь
        // пройден независимо от того, попала точка в трек или нет.
        if countsForDistance {
            if let anchor = lastDistanceLocation {
                let delta = filtered.distance(from: anchor)
                // Flat 5m floor. We deliberately do NOT scale this by accuracy: a higher
                // floor on poor (taiga) fixes silently DROPS real slow-movement segments
                // AND their incremental distance, under-counting the odometer exactly
                // where this release is trying to capture more. Jitter is rejected by the
                // drift filter below, not by inflating the distance floor.
                if delta >= minRecordDistance {
                    // Filter: GPS drift — the Kalman velocity says near-stationary but the
                    // point-to-point calculated speed is high (parked-but-jittering). Applied
                    // UNCONDITIONALLY: `filtered.speed` is the Kalman velocity estimate derived
                    // from position (raw GPS speed only refines it when known), so this keeps
                    // genuine movement and drops stationary jitter at any accuracy — including
                    // 35–65m taiga fixes, where leaving it off would let jitter inflate distance.
                    let timeDelta = filtered.timestamp.timeIntervalSince(anchor.timestamp)
                    if timeDelta > 0 {
                        let calculatedSpeed = delta / timeDelta
                        if !kalmanFilter.lastUpdateResetAfterGap,
                           filtered.speed >= 0, filtered.speed < driftSpeedThreshold,
                           calculatedSpeed > driftCalcSpeedLimit {
                            // Как и до 0.6.5, дрейф отменяет фикс целиком: ни в
                            // километры, ни в форму. Якорь остаётся на месте.
                            return
                        }
                    }

                    // Update distance (use filtered position, not raw GPS). Accept the segment
                    // when the IMPLIED speed is plausible — a sparse-GPS / dead-zone bridge
                    // (minutes apart in the taiga) can exceed 1km yet be real. A genuine GPS
                    // teleport has a tiny dt → impossible implied speed → rejected. Only fall
                    // back to the absolute cap when there's no usable time delta.
                    if TripDistanceGate.isPlausibleSegment(meters: delta, dt: timeDelta) {
                        entity.distance += delta
                        // Persist the same long-gap speed evidence as the
                        // final calculation. Orphan recovery must not discard
                        // a real drive that regained GPS after stopping.
                        let gapMaximum = TripDistanceGate.maximumRecordedSpeed([
                            .init(latitude: anchor.coordinate.latitude, longitude: anchor.coordinate.longitude,
                                  timestamp: anchor.timestamp),
                            .init(latitude: filtered.coordinate.latitude, longitude: filtered.coordinate.longitude,
                                  timestamp: filtered.timestamp)
                        ])
                        entity.maxSpeed = max(entity.maxSpeed, gapMaximum)
                    }
                    lastDistanceLocation = filtered
                }
            } else {
                lastDistanceLocation = filtered
            }
        }

        // --- Форма ---
        // Грубая точка пишется только на ходу — по СЫРОЙ скорости и тем же
        // порогом, что частые точки формы: стоящая машина под плохим небом
        // иначе рисовала бы клубок из точек, которые фильтр растаскивает шумом.
        if !countsForDistance, location.speed < shapeMinSpeed { return }
        if let last = lastLocation,
           !shouldStoreShapePoint(filtered, since: last, rawSpeed: location.speed) { return }

        let context = persistenceController.container.viewContext
        let point = TrackPointEntity(context: context)
        point.id = UUID()
        point.latitude = filtered.coordinate.latitude
        point.longitude = filtered.coordinate.longitude
        point.altitude = filtered.altitude
        point.speed = recordingSpeed
        point.course = filtered.course
        // Сырая точность GPS, а не оценка фильтра (спека §2.2): по ней одометр
        // отличает грубые точки, её же честно показывает экспорт.
        point.horizontalAccuracy = location.horizontalAccuracy
        point.timestamp = filtered.timestamp
        point.trip = entity

        lastLocation = filtered
        recordedLocationSubject.send(filtered)

        // Update speeds — рекорд только по точкам, которым можно верить.
        let speed = recordingSpeed
        if countsForDistance, TripDistanceGate.isPlausibleSpeed(speed), speed > entity.maxSpeed {
            entity.maxSpeed = speed
        }

        // Calculate average speed from distance/time
        if let start = entity.startDate {
            let elapsed = Date().timeIntervalSince(start)
            if elapsed > 0 {
                entity.averageSpeed = entity.distance / elapsed
            }
        }

        // Update published trip immediately
        guard let tripId = entity.id, let tripStart = entity.startDate else { return }
        activeTrip = Trip(
            id: tripId,
            startDate: tripStart,
            distance: entity.distance,
            maxSpeed: entity.maxSpeed,
            averageSpeed: entity.averageSpeed,
            trackPoints: [], // don't load all points during tracking
            // Обе пометки переносим из записи. Машину сюда дописали, когда
            // выяснилось, что пересборка обнуляет её на каждом фиксе; про
            // «ехал пассажиром» тогда речи не было, и она обнулялась ровно так
            // же — через секунду после старта поездка в памяти переставала
            // быть пассажирской, хотя в базе оставалась ею. Дальше по цепочке
            // это стоило дорого: чип называл машину для поездки на такси, а
            // проверка в шторке читала уже ложное `false` и не снимала метку —
            // поездка получала И метку трансфера, И машину, и пассажирские
            // километры наматывались на её одометр.
            isTransfer: entity.isTransfer,
            vehicleId: entity.vehicleId,
            // Черновик переносим так же, как машину и «ехал пассажиром»: без
            // него поездка в памяти через секунду после старта переставала бы
            // быть черновиком, и её завершали бы по правилам человека, а не
            // приложения.
            confirmation: CoreDataTripRepository.confirmation(of: entity),
            recordingBreaks: CoreDataTripRepository.recordingBreaks(of: entity)
        )

        // Batch saves: persist every N points or every M seconds
        unsavedPointCount += 1
        let timeSinceLastSave = Date().timeIntervalSince(lastSaveTime)
        if unsavedPointCount >= saveBatchSize || timeSinceLastSave >= saveInterval {
            unsavedPointCount = 0
            lastSaveTime = Date()
            persistenceController.saveAsync()
            // Recording progress (throttled to the batch cadence): ties accepted
            // fixes to actually-recorded output, so a "GPS dropped" export shows
            // whether distance kept growing or flatlined.
            gpsLog.notice("recording: dist=\(String(format: "%.2f", entity.distance / 1000))km maxSpeed=\(String(format: "%.0f", DistanceUnit.km.speed(fromMetresPerSecond: entity.maxSpeed)))km/h")
        }
    }

    private func updateEntityStats(_ entity: TripEntity) {
        let points = entity.orderedTrackPoints
        guard points.count > 1 else { return }

        let stats = finalRecordingStats(entity)
        entity.distance = stats.distance
        entity.maxSpeed = stats.maxSpeed

        if let start = entity.startDate, let end = entity.endDate {
            let elapsed = end.timeIntervalSince(start)
            entity.averageSpeed = elapsed > 0 ? stats.distance / elapsed : 0
        }
    }

    /// Shared with the stop preview: live UI distance/maxSpeed can differ from
    /// the final trusted-point calculation, so they cannot decide the warning.
    private func finalRecordingStats(_ entity: TripEntity) -> (distance: Double, maxSpeed: Double) {
        let points = entity.orderedTrackPoints
        guard points.count > 1 else { return (entity.distance, entity.maxSpeed) }

        // Пятиметровым шагом, а не «каждая точка минус предыдущая». Эта функция
        // ПЕРЕЗАПИСЫВАЕТ километры, набранные во время записи, — то есть именно
        // она и есть одометр поездки. Считай она подряд по плотным точкам 0.6.5,
        // весь разговор про «расстояние не меняется» кончился бы здесь.
        let trusted = points.filter {
            TripDistanceGate.countsForDistance(horizontalAccuracy: $0.horizontalAccuracy,
                                               isInterpolated: $0.isInterpolated)
        }
        let recordingBreaks = CoreDataTripRepository.recordingBreaks(of: entity)
        let samples = trusted.map {
                TripDistanceGate.Sample(
                    latitude: $0.latitude, longitude: $0.longitude, timestamp: $0.timestamp,
                    recordingSegmentIndex: RecordingBreaks.segmentIndex(
                        at: $0.timestamp ?? .distantPast,
                        breaks: recordingBreaks), speed: $0.speed)
            }
        let totalDistance = TripDistanceGate.totalDistance(samples)
        let maxSpeed = TripDistanceGate.maximumRecordedSpeed(samples)

        return (totalDistance, maxSpeed)
    }

    // MARK: - Geocoding (with persistent cache)

    private func geocodeAndNameTrip(entity: TripEntity) {
        let points = entity.orderedTrackPoints
        guard let first = points.first, let last = points.last else { return }

        let startCoord = CLLocationCoordinate2D(latitude: first.latitude, longitude: first.longitude)
        let endCoord = CLLocationCoordinate2D(latitude: last.latitude, longitude: last.longitude)
        let startLoc = CLLocation(latitude: first.latitude, longitude: first.longitude)
        let endLoc = CLLocation(latitude: last.latitude, longitude: last.longitude)

        // Try cache first
        let cachedStart = lookupGeocodeCache(for: startCoord)
        let cachedEnd = lookupGeocodeCache(for: endCoord)

        // If both cached, skip network entirely
        if let cs = cachedStart {
            let isCircular = startLoc.distance(from: endLoc) < 20_000
            if isCircular {
                Task { @MainActor [weak self] in
                    guard !entity.isDeleted else { return }
                    entity.title = cs.locality ?? Self.dateFallbackTitle(for: entity.startDate)
                    entity.region = cs.region
                    entity.lastModifiedAt = Date()
                    self?.persistenceController.save()
                    if let id = entity.id {
                        SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: id, action: .update))
                    }
                }
                return
            }
            if let ce = cachedEnd {
                let title = Self.buildTitle(start: cs.locality, end: ce.locality, fallbackDate: entity.startDate)
                Task { @MainActor [weak self] in
                    guard !entity.isDeleted else { return }
                    entity.title = title
                    entity.region = cs.region
                    entity.lastModifiedAt = Date()
                    self?.persistenceController.save()
                    if let id = entity.id {
                        SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: id, action: .update))
                    }
                }
                return
            }
        }

        // Skip network if offline
        if CacheManager.shared.isOffline { return }

        CLGeocoder().reverseGeocodeLocation(startLoc, preferredLocale: Self.geocodeLocale) { [weak self] startPMs, _ in
            let startName = Self.localityName(from: startPMs?.first)
            let startRegion = Self.regionName(from: startPMs?.first)

            Task { @MainActor [weak self] in
                self?.saveGeocodeCache(for: startCoord, locality: startName, region: startRegion)

                // Circular route (< 20 km between start and finish)
                if startLoc.distance(from: endLoc) < 20_000 {
                    guard !entity.isDeleted else { return }
                    entity.title = startName ?? Self.dateFallbackTitle(for: entity.startDate)
                    entity.region = startRegion
                    entity.lastModifiedAt = Date()
                    self?.persistenceController.save()
                    if let id = entity.id {
                        SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: id, action: .update))
                    }
                    return
                }

                // Check end cache before making second network call
                if let ce = cachedEnd {
                    guard !entity.isDeleted else { return }
                    entity.title = Self.buildTitle(start: startName, end: ce.locality, fallbackDate: entity.startDate)
                    entity.region = startRegion
                    entity.lastModifiedAt = Date()
                    self?.persistenceController.save()
                    if let id = entity.id {
                        SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: id, action: .update))
                    }
                    return
                }

                // A → B route — geocode end point
                CLGeocoder().reverseGeocodeLocation(endLoc, preferredLocale: Self.geocodeLocale) { [weak self] endPMs, _ in
                    let endName = Self.localityName(from: endPMs?.first)

                    Task { @MainActor [weak self] in
                        self?.saveGeocodeCache(for: endCoord, locality: endName, region: Self.regionName(from: endPMs?.first))

                        guard !entity.isDeleted else { return }
                        entity.title = Self.buildTitle(start: startName, end: endName, fallbackDate: entity.startDate)
                        entity.region = startRegion
                        entity.lastModifiedAt = Date()
                        self?.persistenceController.save()
                        if let id = entity.id {
                            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: id, action: .update))
                        }
                    }
                }
            }
        }
    }

    /// Названия мест — на языке ПРИЛОЖЕНИЯ, а не системы (17 ноября 2026).
    /// Без этого телефон с английской системой и русским TripTrack писал в
    /// заголовки «Krasnodar», а русский поиск по «Истории» их не находил.
    /// Записанное раньше остаётся как было: заголовок — уже история.
    static var geocodeLocale: Locale { LanguageManager.currentLanguage.locale }

    private static func localityName(from placemark: CLPlacemark?) -> String? {
        placemark?.locality ?? placemark?.subAdministrativeArea ?? placemark?.administrativeArea
    }

    private static func regionName(from placemark: CLPlacemark?) -> String? {
        placemark?.administrativeArea
    }

    private static func buildTitle(start: String?, end: String?, fallbackDate: Date?) -> String {
        switch (start, end) {
        case let (s?, e?): "\(s) → \(e)"
        case let (s?, nil): s
        case let (nil, e?): e
        case (nil, nil): dateFallbackTitle(for: fallbackDate)
        }
    }

    /// Reverse-geocode only the region for an entity's first track point.
    private func geocodeRegion(for entity: TripEntity, completion: @escaping () -> Void) {
        guard !entity.isDeleted,
              let first = entity.orderedTrackPoints.first else {
            completion()
            return
        }

        let coord = CLLocationCoordinate2D(latitude: first.latitude, longitude: first.longitude)

        // Check cache first
        if let cached = lookupGeocodeCache(for: coord), cached.region != nil {
            Task { @MainActor [weak self] in
                guard !entity.isDeleted else { return }
                entity.region = cached.region
                entity.lastModifiedAt = Date()
                self?.persistenceController.save()
            }
            completion()
            return
        }

        // Skip network if offline
        guard !CacheManager.shared.isOffline else {
            completion()
            return
        }

        let location = CLLocation(latitude: first.latitude, longitude: first.longitude)
        CLGeocoder().reverseGeocodeLocation(location, preferredLocale: Self.geocodeLocale) { [weak self] placemarks, _ in
            let adminArea = placemarks?.first?.administrativeArea
            let locality = Self.localityName(from: placemarks?.first)

            Task { @MainActor [weak self] in
                self?.saveGeocodeCache(for: coord, locality: locality, region: adminArea)

                if let adminArea {
                    guard !entity.isDeleted else { return }
                    entity.region = adminArea
                    entity.lastModifiedAt = Date()
                    self?.persistenceController.save()
                }
                completion()
            }
        }
    }

    // MARK: - Geocode Cache (CoreData)

    /// Имя места из СВОЕГО кэша — без сети и без ожидания.
    ///
    /// Экрану путешествия нужны «Краснодар» и «Тбилиси»: для имени по
    /// умолчанию и для подписи свёрнутой стоянки. Кэш уже наполнен именами
    /// поездок, а чего в нём нет — того экран просто не покажет: имя места это
    /// украшение, ради которого не стоит ни ходить в сеть, ни держать экран.
    ///
    /// С 0.6.8 сам запрос живёт в `repository.cachedLocality` (экрану места он
    /// нужен без `TripManager`) — этот метод остался тонкой обёрткой, чтобы не
    /// трогать вызывающих (`JourneyCardView`, `ProfileView`, …).
    func cachedLocality(for coordinate: CLLocationCoordinate2D) -> String? {
        repository.cachedLocality(for: coordinate)
    }

    /// Имена мест сразу для пачки координат — ОДНИМ запросом и не на главном
    /// потоке. Ключ ответа — geohash-5 той же точности, что и кэш.
    ///
    /// `cachedLocality(for:)` спрашивает `viewContext`, то есть главный поток,
    /// и по одной координате за раз. Подсказке «Похоже на путешествие» это
    /// стоило похода в базу на КАЖДОЕ плечо цепочки — ровно в тот момент,
    /// когда «Мои» рисуются. Здесь свой фоновый контекст и один `IN`-запрос.
    ///
    /// Протухшая запись просто не попадает в ответ, а не удаляется: чистка —
    /// дело `lookupGeocodeCache`, и удалять из фонового контекста то, что
    /// главный, возможно, держит в этот же миг, незачем.
    func cachedLocalities(for coordinates: [CLLocationCoordinate2D]) async -> [String: String] {
        let geohashes = Set(coordinates.map {
            GeohashEncoder.encode(latitude: $0.latitude, longitude: $0.longitude, precision: 5)
        })
        guard !geohashes.isEmpty else { return [:] }
        let context = persistenceController.container.newBackgroundContext()
        let ttl = GeocodeCacheResult.ttl
        return await withCheckedContinuation { (cont: CheckedContinuation<[String: String], Never>) in
            context.perform {
                let request: NSFetchRequest<GeocodeCacheEntity> = GeocodeCacheEntity.fetchRequest()
                request.predicate = NSPredicate(format: "geohash5 IN %@", geohashes)
                var names: [String: String] = [:]
                for entity in (try? context.fetch(request)) ?? [] {
                    guard let hash = entity.geohash5,
                          let locality = entity.locality, !locality.isEmpty else { continue }
                    if let cachedAt = entity.cachedAt,
                       Date().timeIntervalSince(cachedAt) > ttl { continue }
                    names[hash] = locality
                }
                cont.resume(returning: names)
            }
        }
    }

    /// Ключ, которым `cachedLocalities` подписывает координату.
    static func geocodeCacheKey(for coordinate: CLLocationCoordinate2D) -> String {
        GeohashEncoder.encode(latitude: coordinate.latitude,
                              longitude: coordinate.longitude, precision: 5)
    }

    /// Тонкая обёртка над `repository.cachedGeocode` — четыре вызывающих
    /// внутри этого файла (именование мест, регион, заголовок поездки) ничего
    /// не заметили при переносе самого запроса в `CoreDataTripRepository`.
    private func lookupGeocodeCache(for coord: CLLocationCoordinate2D) -> GeocodeCacheResult? {
        repository.cachedGeocode(for: coord)
    }

    private func saveGeocodeCache(for coord: CLLocationCoordinate2D, locality: String?, region: String?) {
        let geohash = GeohashEncoder.encode(latitude: coord.latitude, longitude: coord.longitude, precision: 5)
        let context = persistenceController.container.viewContext

        // Upsert: check if entry already exists
        let request: NSFetchRequest<GeocodeCacheEntity> = GeocodeCacheEntity.fetchRequest()
        request.predicate = NSPredicate(format: "geohash5 == %@", geohash)
        request.fetchLimit = 1

        let entity: GeocodeCacheEntity
        if let existing = try? context.fetch(request).first {
            entity = existing
        } else {
            entity = GeocodeCacheEntity(context: context)
            entity.geohash5 = geohash
        }

        entity.locality = locality
        entity.region = region
        entity.cachedAt = Date()
        persistenceController.save()
    }

    // MARK: - Track Processing Migration

    /// Mark all existing trips as track-processed (one-time migration).
    /// Without this, the new isTrackProcessed field defaults to false,
    /// causing PostTripTrackProcessor to incorrectly process all old trips.
    func migrateMarkExistingTripsProcessed() {
        let key = "didMigrateTrackProcessed"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        let context = persistenceController.container.viewContext

        // 1. Remove any incorrectly added interpolated points from all trips
        let pointRequest: NSFetchRequest<TrackPointEntity> = TrackPointEntity.fetchRequest()
        pointRequest.predicate = NSPredicate(format: "isInterpolated == YES")
        if let interpolatedPoints = try? context.fetch(pointRequest), !interpolatedPoints.isEmpty {
            for point in interpolatedPoints {
                context.delete(point)
            }
        }

        // 2. Mark all existing completed trips as processed
        let tripRequest: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        tripRequest.predicate = NSPredicate(format: "endDate != nil AND isTrackProcessed == NO")
        if let entities = try? context.fetch(tripRequest), !entities.isEmpty {
            for entity in entities {
                entity.isTrackProcessed = true
            }
        }

        persistenceController.save()

        // 3. Regenerate preview polylines (in case some were corrupted by interpolated points)
        backfillPreviewPolylines()

        UserDefaults.standard.set(true, forKey: key)
    }

    /// Re-process all trips with spike removal (one-time, v2 of track processing).
    func migrateReprocessTripsWithSpikeRemoval() {
        let key = "didMigrateTrackSpikeRemovalV2"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        let context = persistenceController.container.viewContext

        // 1. Remove old interpolated points
        let pointRequest: NSFetchRequest<TrackPointEntity> = TrackPointEntity.fetchRequest()
        pointRequest.predicate = NSPredicate(format: "isInterpolated == YES")
        if let interpolatedPoints = try? context.fetch(pointRequest), !interpolatedPoints.isEmpty {
            for point in interpolatedPoints {
                context.delete(point)
            }
        }

        // 2. Reset isTrackProcessed on all trips so PostTripTrackProcessor reprocesses them
        let tripRequest: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        tripRequest.predicate = NSPredicate(format: "endDate != nil AND isTrackProcessed == YES")
        if let entities = try? context.fetch(tripRequest), !entities.isEmpty {
            for entity in entities {
                entity.isTrackProcessed = false
            }
        }

        persistenceController.save()
        UserDefaults.standard.set(true, forKey: key)
    }

    // MARK: - Ремонт вписанных поездок (0.9.0)

    /// Вписанная поездка сохранялась без отметки «трек обработан» (до 0.9.0),
    /// и запуск принимал её за запись GPS: точки маршрута Apple лежат дальше
    /// порога дыры, и между ними вставали прямые достройки — на экране
    /// поездки это серый пунктир вместо маршрута. Убираем ровно их: точки
    /// `isInterpolated` у вписанной поездки появиться иначе не могли.
    /// Километры не трогаем — достроенные точки в них не входили
    /// (`TripDistanceGate.countsForDistance`). Латч ставится только после
    /// удачного сохранения.
    func repairManualTripFills() {
        let key = "didRepairManualTripFills"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        request.predicate = NSPredicate(format: "source == %@", TripOrigin.manual.rawValue)
        let trips = (try? context.fetch(request)) ?? []
        var repaired: [UUID] = []
        for trip in trips {
            let fills = trip.orderedTrackPoints.filter(\.isInterpolated)
            trip.isTrackProcessed = true
            trip.roadFillState = RoadFillState.done.rawValue
            guard !fills.isEmpty else { continue }
            fills.forEach(context.delete)
            context.processPendingChanges()
            PostTripTrackProcessor.regeneratePreviewPolyline(for: trip)
            trip.lastModifiedAt = Date()
            if CoreDataTripRepository.flipsPendingUpload(
                isPrivate: trip.isPrivate,
                cloudSyncEnabled: SettingsManager.shared.cloudSyncEnabled) {
                trip.syncStatus = SyncStatus.pendingUpload.rawValue
            }
            if let id = trip.id { repaired.append(id) }
        }
        do {
            if context.hasChanges { try context.save() }
            UserDefaults.standard.set(true, forKey: key)
        } catch {
            context.rollback()
            return
        }
        Task { @MainActor in
            for id in repaired {
                SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: id, action: .update))
            }
        }
    }

    // MARK: - Region Migration

    /// Re-geocode region field for trips missing region data
    func migrateRegionsIfNeeded() {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        request.predicate = NSPredicate(format: "endDate != nil AND region == nil AND syncStatus != %d", SyncStatus.pendingDelete.rawValue)

        guard let entities = try? context.fetch(request), !entities.isEmpty else { return }

        migrateRegionSequentially(entities: entities, index: 0)
    }

    private func migrateRegionSequentially(entities: [TripEntity], index: Int) {
        guard index < entities.count else { return }

        geocodeRegion(for: entities[index]) { [weak self] in
            // CLGeocoder recommends max 1 request per second
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(1.5))
                self?.migrateRegionSequentially(entities: entities, index: index + 1)
            }
        }
    }

    /// APP-language auto-title («5 авг, 17:41» in RU) — the old formatter
    /// followed the SYSTEM locale, so an EN-system device stamped English
    /// titles into a Russian app (and they synced up verbatim).
    private static func dateFallbackTitle(for date: Date?) -> String {
        TripAutoTitle.generate(for: date, language: LanguageManager.currentLanguage)
    }

    // MARK: - Demo Trip

    private static let demoTripIdKey = "demoTripId"
    // Shared by createDemoTrip and the one-shot content sweep so the signature
    // they match on can't drift apart.
    private static let demoTripTitle = "Demo trip"
    private static let demoTripRegion = "Demo"

    // MARK: - Demo Trip (debug only, not used in production since 0.1.1)

    func createDemoTrip() {
        let context = persistenceController.container.viewContext
        let entity = TripEntity(context: context)
        let tripId = UUID()
        entity.id = tripId
        entity.startDate = Calendar.current.date(byAdding: .hour, value: -2, to: Date())
        entity.endDate = Calendar.current.date(byAdding: .hour, value: -1, to: Date())
        entity.title = Self.demoTripTitle
        entity.region = Self.demoTripRegion
        entity.distance = 42_500
        entity.maxSpeed = 28.0
        entity.averageSpeed = 12.0

        // ~20 points along a scenic route
        let demoCoords: [(Double, Double)] = [
            (55.7558, 37.6173), (55.7600, 37.6250), (55.7650, 37.6350),
            (55.7700, 37.6450), (55.7750, 37.6550), (55.7800, 37.6650),
            (55.7850, 37.6750), (55.7900, 37.6850), (55.7950, 37.6950),
            (55.8000, 37.7050), (55.8050, 37.7150), (55.8100, 37.7250),
            (55.8150, 37.7350), (55.8200, 37.7450), (55.8250, 37.7550),
            (55.8300, 37.7650), (55.8350, 37.7750), (55.8400, 37.7850),
            (55.8450, 37.7950), (55.8500, 37.8050),
        ]

        guard let startTime = entity.startDate else { return }
        for (i, coord) in demoCoords.enumerated() {
            let point = TrackPointEntity(context: context)
            point.id = UUID()
            point.latitude = coord.0
            point.longitude = coord.1
            point.altitude = 150.0 + Double(i) * 2
            point.speed = Double.random(in: 8...28)
            point.course = 45.0
            point.horizontalAccuracy = 5.0
            point.timestamp = startTime.addingTimeInterval(Double(i) * 180)
            point.trip = entity
        }

        persistenceController.save()
        UserDefaults.standard.set(tripId.uuidString, forKey: Self.demoTripIdKey)
    }

    func deleteDemoTripIfNeeded() {
        // Primary: delete by the stored id (set by createDemoTrip in legacy builds).
        if let demoIdString = UserDefaults.standard.string(forKey: Self.demoTripIdKey),
           let demoId = UUID(uuidString: demoIdString) {
            deleteTrip(id: demoId)
            UserDefaults.standard.removeObject(forKey: Self.demoTripIdKey)
        }

        // Fallback (one-shot): some older installs lost the `demoTripId` key while
        // the seeded "Demo trip" row survived and polluted stats (a tester hit this).
        // Sweep any trip matching the exact createDemoTrip signature — region "Demo"
        // is never produced by real geocoding, so this can't touch a genuine trip.
        let sweepKey = "demoTripContentSweepV057Done"
        guard !UserDefaults.standard.bool(forKey: sweepKey) else { return }
        UserDefaults.standard.set(true, forKey: sweepKey)

        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        request.predicate = NSPredicate(format: "title == %@ AND region == %@", Self.demoTripTitle, Self.demoTripRegion)
        guard let demoTrips = try? context.fetch(request), !demoTrips.isEmpty else { return }
        for entity in demoTrips {
            if let id = entity.id { deleteTrip(id: id) }
        }
    }

    // MARK: - Per-Trip Badges

    func saveBadgesJSON(tripId: UUID, badgeIds: [String]) {
        repository.saveBadgesJSON(tripId: tripId, badgeIds: badgeIds)
    }

    // MARK: - Preview Polyline

    /// Generate a simplified polyline (~20 points) for feed card previews.
    private func generatePreviewPolyline(for entity: TripEntity) {
        let points = entity.orderedTrackPoints
        guard points.count >= 2 else { return }

        let sorted = points.sorted {
            ($0.timestamp ?? .distantPast) < ($1.timestamp ?? .distantPast)
        }
        let coords = sorted.map {
            CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude)
        }
        let simplified = GeometryUtils.simplifyRDP(coords, epsilon: 0.00003)
        entity.previewPolyline = Trip.encodePolyline(simplified)
    }

    /// Backfill preview polylines for existing trips that don't have one.
    func backfillPreviewPolylines() {
        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        request.predicate = NSPredicate(format: "endDate != nil AND previewPolyline == nil")

        guard let entities = try? context.fetch(request), !entities.isEmpty else { return }

        for entity in entities {
            generatePreviewPolyline(for: entity)
        }
        persistenceController.save()
    }

    /// One-time migration: regenerate all preview polylines with correct timestamp sorting.
    func migrateRegeneratePreviewPolylines() {
        let key = "didMigratePreviewPolylinesSorted"
        guard !UserDefaults.standard.bool(forKey: key) else { return }

        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        request.predicate = NSPredicate(format: "endDate != nil AND previewPolyline != nil")

        guard let entities = try? context.fetch(request), !entities.isEmpty else {
            UserDefaults.standard.set(true, forKey: key)
            return
        }

        for entity in entities {
            generatePreviewPolyline(for: entity)
        }
        persistenceController.save()
        UserDefaults.standard.set(true, forKey: key)
    }

    // MARK: - Photos

    func addPhoto(
        to tripId: UUID, image: UIImage, caption: String? = nil,
        capturedAt: Date? = nil, latitude: Double? = nil, longitude: Double? = nil
    ) -> TripPhoto? {
        repository.addPhoto(
            to: tripId, image: image, caption: caption,
            capturedAt: capturedAt, latitude: latitude, longitude: longitude)
    }

    func deletePhoto(id: UUID, from tripId: UUID) {
        repository.deletePhoto(id: id, from: tripId)
    }

    func updateNotes(for tripId: UUID, notes: String) {
        repository.updateNotes(for: tripId, notes: notes)
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: tripId, action: .update))
        }
    }

    func updateTitle(for tripId: UUID, title: String) {
        repository.updateTitle(for: tripId, title: title)
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: tripId, action: .update))
        }
    }

    func updateVehicle(for tripId: UUID, vehicleId: UUID?) {
        repository.updateVehicle(for: tripId, vehicleId: vehicleId)
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: tripId, action: .update))
        }
    }

    /// Пометить поездку трансфером — человек ехал пассажиром.
    ///
    /// Снимает машину: держать её было бы враньём, она никуда не ехала.
    /// Километры остаются в статистике, но уходят с одометра машины.
    func setTransfer(for tripId: UUID, isTransfer: Bool) {
        repository.updateTransfer(for: tripId, isTransfer: isTransfer)
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: tripId, action: .update))
        }
    }

    /// Local-only, so no sync enqueue — see `updateCompanions` in the repo.
    ///
    /// NOTE: `CompanionsStore` — the actual writer of this cache after Task
    /// 7 — is a standalone `@MainActor` singleton with no reference to a
    /// `TripManager` instance (`TripManager` isn't a singleton; it's owned
    /// per-`MapViewModel`). It calls `TripRepository.updateCompanions`
    /// directly instead of through here, the same way `APISyncTransport`
    /// takes its own `TripRepository` rather than a `TripManager`. This
    /// method is kept for API parity with the rest of `TripManager`'s
    /// update* methods and as a stable entry point for any future caller
    /// that DOES hold a `TripManager`, but has no callers of its own today.
    func updateCompanions(for tripId: UUID, companions: [TripCompanion]) {
        repository.updateCompanions(for: tripId, companions: companions)
    }

    func updatePrivacy(for tripId: UUID, isPrivate: Bool) {
        repository.updatePrivacy(for: tripId, isPrivate: isPrivate)
    }

    func updateVisibility(for tripId: UUID, isPrivate: Bool, excludeFromDiscovery: Bool) {
        repository.updateVisibility(for: tripId, isPrivate: isPrivate, excludeFromDiscovery: excludeFromDiscovery)
    }

    // MARK: - Ручная поездка (0.8.0)

    /// Кладёт в базу поездку, собранную `ManualTripBuilder`, и заводит её ровно
    /// так же, как заводит себя запись на финише: превью, `pendingUpload`,
    /// очередь синка, имя от геокодера.
    ///
    /// Чего здесь НЕТ и не будет:
    /// - `PostTripTrackProcessor` — он чинит разрывы и выбросы GPS, а у
    ///   вписанной рукой поездки нет ни того, ни другого; его пересчёт
    ///   ПЕРЕЗАПИСАЛ бы километры, набранные пятиметровым шагом по линии
    ///   маршрута, своим проходом по тем же точкам с другим результатом.
    /// - `GamificationManager`, `BadgeManager`, `DiscoveryProcessor` — опыт,
    ///   уровни, значки и находки ручная поездка не даёт (спека §2). Гейт стоит
    ///   у каждого из них, здесь его нет НАРОЧНО: дверь, закрытая только тем,
    ///   что в неё не стучатся, откроется на первом же новом вызывающем.
    ///
    /// А `RevealedLayerStore.ingest` и `PlaceManager.process` зовёт ВЫЗЫВАЮЩИЙ
    /// (лист) — той же цепочкой, что `MapViewModel` на финише: километры,
    /// регионы, атлас и места у вписанной поездки настоящие.
    /// - Parameter namesFromGeocoder: спрашивать ли у `CLGeocoder` имя и
    ///   регион. `false` передаёт только тест: геокодер отвечает ПОЗЖЕ и
    ///   держит при себе `TripEntity`, а тест к тому времени уже закончился —
    ///   из такого хвоста процесс падает в ЧУЖОМ классе через полалфавита
    ///   (CLAUDE.md, «Ловушки»). В приложении параметр не передаётся никогда.
    @discardableResult
    func createManualTrip(_ trip: Trip, namesFromGeocoder: Bool = true) -> Trip? {
        guard trip.trackPoints.count > 1, let endDate = trip.endDate else { return nil }

        let context = persistenceController.container.viewContext
        let entity = TripEntity(context: context)
        entity.id = trip.id
        entity.startDate = trip.startDate
        entity.endDate = endDate
        entity.distance = trip.distance
        entity.maxSpeed = trip.maxSpeed
        entity.averageSpeed = trip.averageSpeed
        entity.elevation = trip.elevation
        entity.title = trip.title
        entity.titleIsCustom = trip.titleIsCustom
        // Последний рубеж перед штампом — тот же, что у записи
        // (`MapViewModel`): архивная или проданная машина не принимает новых
        // поездок НИГДЕ (CLAUDE.md). Лист предлагает правильный список, но
        // правило, которое держится только листом, проедет мимо на первом же
        // новом вызывающем — сид, «Команды», архивация при открытом листе.
        entity.vehicleId = repository.recordableVehicleId(trip.vehicleId)
        // Штампуется вместе с машиной, а не через `setTransfer`: тот
        // обнуляет `vehicleId` и пересчитывает одометры, и на ещё не
        // сохранённой поездке один из двух вызовов обязательно встал бы не в
        // том порядке (та же причина, что у `startTrip`).
        entity.isTransfer = trip.isTransfer
        entity.isPrivate = trip.isPrivate
        entity.excludeFromDiscovery = trip.excludeFromDiscovery
        entity.source = trip.source.rawValue
        // Построенная линия — не запись GPS: чистить выбросы, достраивать
        // «дыры» и пересчитывать километры в ней нечего (`ManualTripAftermath`).
        // Без отметки `processUnprocessedTrips` на следующем запуске принимал
        // её за запись — и редкие точки дальней трассы становились серым
        // пунктиром достройки. Пул ставит ту же отметку (`applyRemoteTrip`).
        entity.isTrackProcessed = true
        entity.roadFillState = RoadFillState.done.rawValue
        entity.fuelCurrency = FuelCurrency.current
        entity.userId = SettingsManager.shared.localUserId
        entity.lastModifiedAt = Date()
        entity.syncStatus = SyncStatus.pendingUpload.rawValue

        for point in trip.trackPoints {
            let pointEntity = TrackPointEntity(context: context)
            pointEntity.id = point.id
            pointEntity.latitude = point.latitude
            pointEntity.longitude = point.longitude
            pointEntity.altitude = point.altitude
            pointEntity.speed = point.speed
            pointEntity.course = point.course
            pointEntity.horizontalAccuracy = point.horizontalAccuracy
            pointEntity.timestamp = point.timestamp
            pointEntity.trip = entity
        }

        generatePreviewPolyline(for: entity)
        persistenceController.save()

        // Одометр машины — ЕДИНСТВЕННАЯ награда, которую вписанная поездка
        // даёт (спека §2: «одометр машины — ДА»), и взводить его здесь надо
        // руками. У записанной поездки его двигает `processCompletedTrip` по
        // дороге к опыту и значкам, а ручная всю ту цепочку пропускает
        // нарочно — без этой строки пробег и уровень машины оставались бы
        // вчерашними до чужого события (удаления другой поездки, смены
        // машины, полного пула), то есть у человека без облака — «никогда».
        if let vehicleId = entity.vehicleId, !trip.isTransfer {
            repository.recomputeOdometers(forVehicles: [vehicleId])
            persistenceController.save()
        }

        // Имя человека сильнее подсказки геокодера — то же правило, что у
        // `Place.rename`/`adoptName`. Без имени спрашиваем «откуда → куда»;
        // с именем берём у геокодера только регион, без которого поездка
        // выпала бы из статистики по регионам и из бонуса за новый край.
        if namesFromGeocoder {
            if trip.titleIsCustom {
                geocodeRegion(for: entity) {}
            } else {
                geocodeAndNameTrip(entity: entity)
            }
        }

        let created = repository.fetchTripDetail(id: trip.id)

        let tripId = trip.id
        Task { @MainActor in
            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: tripId, action: .upload))
        }

        // НЕ `.tripRecordingEnded`: у того есть побочные дела финиша —
        // `ContentView` по нему переключает вкладку на карточку итогов, а
        // `MyMapViewModel` ждёт следом `.revealedLayerChanged` и
        // `.territoryRebuilt` одним пакетом. Своё уведомление, и подписаны на
        // него те же, кому есть что перечитать.
        NotificationCenter.default.post(name: .manualTripCreated, object: tripId)

        return created
    }

    /// Which of these trips this device holds a PRIVATE local row for.
    ///
    /// The feed asks before drawing: a trip taken private here is still served
    /// publicly by the server until the queued unpublish lands, and putting it
    /// back in front of the person who just hid it is the one thing that
    /// screen must not do.
    static func locallyPrivateTripIds(among ids: [UUID]) -> Set<UUID> {
        locallyHiddenTripIds(among: ids, includeDiscoveryExcluded: false)
    }

    /// Which of these trips this device holds locally hidden for the given feed:
    /// - Always includes `isPrivate == YES`
    /// - For the «Интересное» (discovery) feed (`includeDiscoveryExcluded: true`),
    ///   also includes `excludeFromDiscovery == YES` so toggling a trip to
    ///   «Профиль и подписки» hides it from «Интересное» immediately even before
    ///   the queued sync upload finishes.
    static func locallyHiddenTripIds(
        among ids: [UUID],
        includeDiscoveryExcluded: Bool,
        in context: NSManagedObjectContext = PersistenceController.shared.container.viewContext
    ) -> Set<UUID> {
        guard !ids.isEmpty else { return [] }
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        // `syncStatus`, not an `isDeleted` flag: there isn't one. Deletion here
        // is soft and lives in the sync state, and naming a key the entity does
        // not have does not return nothing — it throws, which is a crash on
        // every launch that reaches the feed.
        if includeDiscoveryExcluded {
            request.predicate = NSPredicate(
                format: "id IN %@ AND (isPrivate == YES OR excludeFromDiscovery == YES) AND syncStatus != %d",
                ids, SyncStatus.pendingDelete.rawValue
            )
        } else {
            request.predicate = NSPredicate(
                format: "id IN %@ AND isPrivate == YES AND syncStatus != %d",
                ids, SyncStatus.pendingDelete.rawValue
            )
        }
        request.propertiesToFetch = ["id"]
        guard let rows = try? context.fetch(request) else { return [] }
        return Set(rows.compactMap { $0.id })
    }

    // MARK: - Geocoding Retry

    private var lastGeocodingRetry: Date = .distantPast

    func retryGeocodingForUntitledTrips() {
        // Don't attempt if offline — will be retried automatically on network restore
        guard !CacheManager.shared.isOffline else { return }
        // Throttle: skip if retried less than 60s ago
        guard Date().timeIntervalSince(lastGeocodingRetry) > 60 else { return }
        lastGeocodingRetry = Date()

        let context = persistenceController.container.viewContext
        let request: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        request.predicate = NSPredicate(format: "title == nil AND trackPoints.@count > 0")

        guard let entities = try? context.fetch(request), !entities.isEmpty else { return }
        // Serialize geocoding to avoid CLGeocoder rate limiting
        geocodeSequentially(entities: entities, index: 0)
    }

    private func geocodeSequentially(entities: [TripEntity], index: Int) {
        guard index < entities.count else { return }
        geocodeAndNameTrip(entity: entities[index])
        // CLGeocoder recommends max 1 request per second
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.5))
            self?.geocodeSequentially(entities: entities, index: index + 1)
        }
    }
}
