import Foundation
import Combine
import UIKit
import CoreData
import OSLog

private let coordinatorLog = Logger(subsystem: "com.triptrack", category: "sync")

@MainActor
final class SyncCoordinator {
    static let shared = SyncCoordinator()

    private let client = APIClient.shared
    private let queue = SyncQueue.shared
    private let pullApplier = PullApplier()
    private var cancellables = Set<AnyCancellable>()
    private var foregroundTimer: Timer?
    private var isPulling = false

    func start() {
        recoverPendingEntities()

        NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)
            .sink { [weak self] _ in Task { await self?.runFullSync() } }
            .store(in: &cancellables)

        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in self?.stopForegroundTimer() }
            .store(in: &cancellables)

        CacheManager.shared.networkRestored
            .sink { [weak self] in Task { await self?.runFullSync() } }
            .store(in: &cancellables)

        CacheManager.shared.wifiConnected
            .sink { [weak self] in self?.enqueuePendingOriginals() }
            .store(in: &cancellables)

        startForegroundTimer()
    }

    func runFullSync() async {
        guard AuthService.shared.isSignedIn else { return }
        guard !CacheManager.shared.isOffline else { return }
        guard !isPulling else { return }
        let cloudOn = SettingsManager.shared.cloudSyncEnabled
        // Skip pulls while a trip is being recorded — `applyRemoteTrip`'s
        // skip-guard checks pendingUpload status, but a freshly-recovered
        // orphan trip may still be marked .synced (last upload succeeded)
        // while live mutation is happening; pulling that down would blow
        // away in-progress distance/maxSpeed/trackPoints. Push still runs
        // — outbound is safe.
        if TripManager.isAnyRecording {
            await queue.processQueue()
            await syncAccountProfile()
            return
        }
        // Cloud Sync OFF mode (privacy-first): we still process the queue —
        // it can hold .upload/.update/.unpublish ops for explicitly-public
        // trips, plus the photos that ride along — but we DO NOT pull or
        // reconcile. Pulling would either find nothing (the user has only
        // published one or two trips, server has nothing to send back) and
        // is just wasted bandwidth, or worse, the ownedCounts reconcile
        // would notice "local has 100 trips, server has 1" and re-upload
        // everything, defeating the privacy choice.
        guard cloudOn else {
            // Even at OFF a public trip's photo might still be missing the
            // original on R2 — re-enqueue so we keep trying on each sync.
            enqueuePendingOriginals()
            await queue.processQueue()
            await queue.retryFailed()
            await syncAccountProfile()
            return
        }
        isPulling = true
        defer { isPulling = false }
        await runPull()
        // Снимки машин приезжают отдельным заходом, а не в общем пуле: они
        // файлы, а не строки, и их путь вниз — скачивание, а не применение
        // полей. Без этого загрузка была односторонней, и на новом телефоне
        // от гаража оставались серые плитки.
        await VehiclePhotoRestore.run()
        // Re-enqueue photos whose original blob never landed (thumbnail OK,
        // remoteURL nil). Was previously only fired on wifiConnected events,
        // which never reach the SyncCoordinator if the device booted already
        // on Wi-Fi. Per-sync poll guarantees originals eventually upload.
        enqueuePendingOriginals()
        await queue.processQueue()
        // Without this, any op that failed once (transient auth glitch on
        // launch, refresh-token race, network blip) sits in `failedQueue`
        // forever — the queue's pendingCount stays at 1, the user sees a
        // permanent "0/1" until they manually tap Retry. retryFailed has
        // its own 2^maxRetry backoff sleep so we won't hot-spin.
        await queue.retryFailed()
        await syncAccountProfile()
    }

    /// Account-level identity rides every sync pass, whatever Cloud Sync
    /// says: progress, the profile card's «о себе» and «Витрина» when edited
    /// locally, and profile photos still waiting for upload. They are public
    /// identity like the avatar, not the trip library.
    private func syncAccountProfile() async {
        await AuthService.shared.syncProgressToServer()
        await ProfilePhotoStore.shared.sync()
        if SettingsManager.shared.profileBioDirty || SettingsManager.shared.pinnedTripsDirty {
            await AuthService.shared.syncProfileToServer(refreshFeedAfter: false)
        }
    }

    private func runPull() async {
        guard let accountId = TokenStore.shared.accountId else {
            coordinatorLog.debug("runPull skipped: no accountId")
            return
        }
        let since = LastSyncedAtStore.get(accountId: accountId)
        let req = SyncPullRequest(lastSyncedAt: since, entityTypes: nil)
        coordinatorLog.debug("pull start since=\(since?.description ?? "nil")")
        do {
            let res: SyncPullResponse = try await client.post(APIEndpoint.syncPull, body: req)
            coordinatorLog.debug("pull got trips=\(res.trips.upserted.count) vehicles=\(res.vehicles.upserted.count) photos=\(res.photos.upserted.count) settings=\(res.settings != nil) serverTime=\(res.serverTime)")
            let appliedTripIds = pullApplier.apply(res)
            if let serverTime = ISODate.parse(res.serverTime) {
                LastSyncedAtStore.set(serverTime, for: accountId)
                coordinatorLog.debug("lastSyncedAt advanced to \(serverTime)")
            } else {
                coordinatorLog.debug("⚠️ failed to parse serverTime=\(res.serverTime)")
            }
            // Detect server-side data loss: if the server reports fewer
            // non-deleted entities than we have marked `synced` locally, the
            // DB got wiped or rolled back. Re-push the missing ones so the
            // client stays the source of truth — "better than Google Timeline".
            if let counts = res.ownedCounts {
                await reconcileAfterPull(counts: counts)
                await healIfLibraryIsShort(counts: counts, accountId: accountId)
            }
            postPullCompleted(appliedTripIds)
        } catch {
            coordinatorLog.debug("pull failed: \(error)")
        }
    }

    /// Пул кончился — и говорит, ЧТО привёз.
    ///
    /// Ключ ставится всегда, в том числе пустым списком: «ничего не приехало»
    /// и «неизвестно, что приехало» — разные ответы, и второй стоит слушателю
    /// полного прохода по библиотеке на каждом заходе в приложение.
    private func postPullCompleted(_ appliedTripIds: [UUID]) {
        NotificationCenter.default.post(
            name: .syncPullCompleted,
            object: nil,
            userInfo: [SyncPullNotification.appliedTripIds: appliedTripIds]
        )
    }

    // MARK: - Client data-loss healing

    private static let healLatchKey = "com.triptrack.sync.healedForStore"

    /// "Is this store SHORT?" — the question the store-identity stamp cannot
    /// answer, because in this case the identity never changed: the rows went
    /// missing inside a store that is still the same one.
    ///
    /// Latched per store, so a payload that fails to apply costs exactly one
    /// extra full pull and then stops. A new store (a wipe, a reinstall) is a
    /// new latch, so a second loss is not silently written off.
    nonisolated static func shouldHeal(
        serverTrips: Int, localTrips: Int,
        latchedStoreIdentity: String?, currentStoreIdentity: String?
    ) -> Bool {
        guard let currentStoreIdentity else { return false }
        guard serverTrips > localTrips else { return false }
        return latchedStoreIdentity != currentStoreIdentity
    }

    /// The server has reported `ownedCounts` on every single pull, and the
    /// client only ever looked at it the other way round — for "the server lost
    /// data, re-push". The number that would have said "this phone is missing
    /// 107 trips" was already on the wire and thrown away.
    ///
    /// Known and accepted: a user who deliberately deleted trips back when
    /// those trips carried no `serverCreatedAt` never sent the delete to the
    /// server, so those rows are still live in `ownedCounts` and this heal
    /// brings them back — once. The client cannot tell that case from real loss,
    /// because no record survives either way; that is the same missing record
    /// the whole release is about. A returning trip is one tap to delete again
    /// (and after the `serverCreatedAt` stamp the delete finally propagates);
    /// 107 lost trips are not recoverable at all.
    private func healIfLibraryIsShort(
        counts: SyncPullResponse.OwnedCounts, accountId: UUID
    ) async {
        let identity = PersistenceController.shared.storeIdentity
        let latched = UserDefaults.standard.string(forKey: Self.healLatchKey)
        let local = CoreDataTripRepository().countLiveTrips()

        guard Self.shouldHeal(
            serverTrips: counts.trips, localTrips: local,
            latchedStoreIdentity: latched, currentStoreIdentity: identity
        ) else { return }

        coordinatorLog.warning(
            "library short — server=\(counts.trips) local=\(local); resetting cursor for one full pull")
        // Latch BEFORE the request: a pull that fails must not leave the door
        // open for an unbounded retry on every subsequent sync.
        UserDefaults.standard.set(identity, forKey: Self.healLatchKey)
        LastSyncedAtStore.reset(for: accountId)

        // Trips, vehicles, photos AND journeys. A full pull always carries the
        // settings row — `applyRemoteSettings` merges monotonically now, so it
        // would be survivable, but there is no reason to ask for it here.
        //
        // Anything left OUT of this list is lost for good, not merely delayed:
        // the cursor below jumps to the server's clock, so the rows the server
        // filtered away land BEFORE it and no later pull ever asks for them
        // again. Journeys learned that the hard way — a healed library came
        // back without a single one of them. Add an entity type to sync and
        // you add it here, or heal quietly eats it.
        let req = SyncPullRequest(
            lastSyncedAt: nil,
            entityTypes: ["trip", "vehicle", "photo", "journey", "discovery"])
        do {
            let res: SyncPullResponse = try await client.post(APIEndpoint.syncPull, body: req)
            let appliedTripIds = pullApplier.apply(res)
            if let serverTime = ISODate.parse(res.serverTime) {
                LastSyncedAtStore.set(serverTime, for: accountId)
            }
            // The garage has to follow the library home. Odometers are derived
            // from trips, and the trips just changed wholesale — without this
            // the user gets his drives back and a garage still reading the
            // mileage it had before the loss.
            CoreDataTripRepository().recomputeAllVehicleOdometers()
            coordinatorLog.warning("heal applied trips=\(res.trips.upserted.count)")
            postPullCompleted(appliedTripIds)
        } catch {
            coordinatorLog.error("heal pull failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Server data-loss reconciliation

    /// Compares server's owned-entity counts against what the client thinks
    /// is synced. On mismatch (server < local) fetches the full manifest of
    /// server-owned UUIDs and marks any local `synced` entity that's missing
    /// as `pendingUpload`, so the queue re-pushes it. Local authoritative.
    private func reconcileAfterPull(counts: SyncPullResponse.OwnedCounts) async {
        let ctx = PersistenceController.shared.container.viewContext
        // The counts run on a background context. On the view context they waited for the store on the
        // main thread after every pull, and Sentry caught a two-second hang right here (APPLE-IOS-1K, 0.9.5).
        let counter = PersistenceController.shared.container.newBackgroundContext()
        let (localTrips, localVehicles, localPhotos) = await counter.perform {
            (Self.countSyncedAlive(counter, entity: TripEntity.fetchRequest()),
             Self.countSyncedAlive(counter, entity: VehicleEntity.fetchRequest()),
             Self.countSyncedAlive(counter, entity: TripPhotoEntity.fetchRequest()))
        }

        let tripsLost = localTrips > counts.trips
        let vehiclesLost = localVehicles > counts.vehicles
        let photosLost = localPhotos > counts.photos
        guard tripsLost || vehiclesLost || photosLost else { return }

        coordinatorLog.warning(
            "server data-loss suspected — local synced trips=\(localTrips)/srv=\(counts.trips) vehicles=\(localVehicles)/srv=\(counts.vehicles) photos=\(localPhotos)/srv=\(counts.photos); fetching manifest"
        )

        let manifest: SyncManifestResponse
        do {
            manifest = try await client.post(APIEndpoint.syncManifest, body: EmptyRequest())
        } catch {
            coordinatorLog.error("manifest fetch failed: \(error.localizedDescription)")
            return
        }

        // Server's manifest was truncated by its per-type cap — the ID list
        // is incomplete. Reconciliation would false-positive every legit
        // entity beyond the cap as "missing" and re-upload them, inflicting
        // the exact DoS the cap is meant to prevent. Abort safely.
        if manifest.truncated ?? false {
            coordinatorLog.warning("manifest truncated — skipping reconciliation to avoid false re-upload")
            return
        }

        var repushed = 0
        if tripsLost {
            repushed += reuploadMissing(
                ctx, type: .trip, serverSet: Set(manifest.trips),
                request: TripEntity.fetchRequest() as NSFetchRequest<TripEntity>,
            )
        }
        if vehiclesLost {
            repushed += reuploadMissing(
                ctx, type: .vehicle, serverSet: Set(manifest.vehicles),
                request: VehicleEntity.fetchRequest() as NSFetchRequest<VehicleEntity>,
            )
        }
        if photosLost {
            repushed += reuploadMissing(
                ctx, type: .photo, serverSet: Set(manifest.photos),
                request: TripPhotoEntity.fetchRequest() as NSFetchRequest<TripPhotoEntity>,
            )
        }
        if repushed > 0 {
            do {
                try ctx.save()
                coordinatorLog.warning("reconciliation queued \(repushed) entities for re-upload")
                // Loud warning when the re-upload set is large — helps catch
                // a misbehaving/compromised server that falsely reports
                // `ownedCounts = 0`; the user/developer sees the log and can
                // intervene before egress spikes.
                if repushed >= 100 {
                    coordinatorLog.error("reconciliation LARGE set (\(repushed)) — verify server integrity if unexpected")
                }
            } catch {
                // If save fails, the in-memory flip is lost on relaunch —
                // better to log loudly than silently `try?`-swallow.
                coordinatorLog.error("reconciliation save failed: \(error.localizedDescription)")
            }
        }
    }

    private nonisolated static func countSyncedAlive<T: NSManagedObject>(
        _ ctx: NSManagedObjectContext, entity request: NSFetchRequest<T>,
    ) -> Int {
        request.predicate = NSPredicate(
            format: "syncStatus == %d", SyncStatus.synced.rawValue,
        )
        return (try? ctx.count(for: request)) ?? 0
    }

    /// Flips local `synced` entities not present in `serverSet` to
    /// `pendingUpload` and enqueues an upload op for each. Generic over any
    /// entity that conforms to `SyncStatusHolding` — compile-time access to
    /// `syncStatus` and `id` (replaces brittle KVC setValue calls).
    private func reuploadMissing<T: SyncStatusHolding>(
        _ ctx: NSManagedObjectContext,
        type: SyncOperation.EntityType,
        serverSet: Set<UUID>,
        request: NSFetchRequest<T>,
    ) -> Int {
        request.predicate = NSPredicate(format: "syncStatus == %d", SyncStatus.synced.rawValue)
        let rows = (try? ctx.fetch(request)) ?? []
        var count = 0
        for row in rows {
            guard let id = row.id, !serverSet.contains(id) else { continue }
            row.syncStatus = SyncStatus.pendingUpload.rawValue
            SyncEnqueuer.enqueue(SyncOperation(entityType: type, entityId: id, action: .upload))
            count += 1
        }
        return count
    }

    private func enqueuePendingOriginals() {
        for id in PhotoStorageService.pendingOriginalUploads() {
            SyncEnqueuer.enqueue(SyncOperation(entityType: .photo, entityId: id, action: .upload))
        }
    }

    /// After app relaunch, CoreData may contain entities with syncStatus=pendingUpload
    /// that weren't re-enqueued (SyncQueue is in-memory, gets wiped on process kill).
    /// Scan once on start and re-enqueue them.
    private func recoverPendingEntities() {
        let ctx = PersistenceController.shared.container.viewContext
        let pending = SyncStatus.pendingUpload.rawValue
        let pendingDelete = SyncStatus.pendingDelete.rawValue
        // Scope to current localUserId so a fresh sign-in doesn't drag a
        // previous account's leftover ops into the queue. With the privacy
        // gate this would mostly fail-deny anyway, but defense in depth.
        let userId = SettingsManager.shared.localUserId

        let tripReq: NSFetchRequest<TripEntity> = TripEntity.fetchRequest()
        tripReq.predicate = NSPredicate(
            format: "(syncStatus == %d OR syncStatus == %d) AND userId == %@",
            pending, pendingDelete, userId as CVarArg
        )
        let trips = (try? ctx.fetch(tripReq)) ?? []
        for t in trips {
            guard let id = t.id else { continue }
            let action: SyncOperation.Action = t.syncStatus == pendingDelete ? .delete : .upload
            SyncEnqueuer.enqueue(SyncOperation(entityType: .trip, entityId: id, action: action))
        }

        let vehReq: NSFetchRequest<VehicleEntity> = VehicleEntity.fetchRequest()
        vehReq.predicate = NSPredicate(
            format: "syncStatus == %d AND userId == %@", pending, userId as CVarArg
        )
        let vehicles = (try? ctx.fetch(vehReq)) ?? []
        for v in vehicles {
            guard let id = v.id else { continue }
            SyncEnqueuer.enqueue(SyncOperation(entityType: .vehicle, entityId: id, action: .upload))
        }

        // TripPhotoEntity has no `userId` column — scope by parent trip's userId instead.
        let photoReq: NSFetchRequest<TripPhotoEntity> = TripPhotoEntity.fetchRequest()
        photoReq.predicate = NSPredicate(
            format: "syncStatus == %d AND trip.userId == %@", pending, userId as CVarArg
        )
        let photos = (try? ctx.fetch(photoReq)) ?? []
        for p in photos {
            guard let id = p.id else { continue }
            SyncEnqueuer.enqueue(SyncOperation(entityType: .photo, entityId: id, action: .upload))
        }

        let setReq: NSFetchRequest<UserSettingsEntity> = UserSettingsEntity.fetchRequest()
        setReq.predicate = NSPredicate(format: "syncStatus == %d", pending)
        if let s = (try? ctx.fetch(setReq))?.first, let id = s.id {
            SyncEnqueuer.enqueue(SyncOperation(entityType: .settings, entityId: id, action: .upload))
        }

        // Путешествия — через тот же `SyncEnqueuer`, что и соседи: привратник
        // сам решит, уезжает ли это (личные данные, без Cloud Sync — нет).
        let journeys = Self.pendingJourneyOperations(in: ctx, userId: userId)
        for op in journeys { SyncEnqueuer.enqueue(op) }

        // Снимки машин — тем же способом и по той же причине.
        let vehiclePhotos = Self.pendingVehiclePhotoOperations(in: ctx)
        for op in vehiclePhotos { SyncEnqueuer.enqueue(op) }

        let total = trips.count + vehicles.count + photos.count
            + journeys.count + vehiclePhotos.count
        if total > 0 {
            coordinatorLog.debug("recovered \(total) pending entities after relaunch")
        }
    }

    /// Путешествия, ждущие отправки, — своей функцией, чтобы правило
    /// («pendingUpload → `.update`, pendingDelete → `.delete`, synced → никуда»)
    /// проверялось тестом на своём in-memory сторе, а не запуском приложения:
    /// `recoverPendingEntities` ходит в общий стор и в живую очередь.
    ///
    /// ПОЧЕМУ ветка вообще нужна. `SyncQueue` живёт в памяти и умирает вместе
    /// с процессом; каскада от `TripEntity` у `JourneyEntity` нет; а в очередь
    /// `.journey` попадает ровно из одного места — `JourneyManager`, в момент
    /// правки руками. Значит правка, сделанная в самолёте (или упавшая в
    /// `failedQueue`, пока бэкенд не выкачен), после перезапуска приложения
    /// оставалась бы на телефоне НАВСЕГДА: переотправить её было бы некому.
    ///
    /// `.update`, а не `.upload`, потому что на проводе это одна и та же
    /// операция (`APISyncTransport`: upsert), а «обновление» честнее описывает
    /// строку, которая уже полежала в базе.
    nonisolated static func pendingJourneyOperations(
        in ctx: NSManagedObjectContext,
        userId: UUID
    ) -> [SyncOperation] {
        let pendingDelete = SyncStatus.pendingDelete.rawValue
        let req: NSFetchRequest<JourneyEntity> = JourneyEntity.fetchRequest()
        req.predicate = NSPredicate(
            format: "(syncStatus == %d OR syncStatus == %d) AND userId == %@",
            SyncStatus.pendingUpload.rawValue, pendingDelete, userId as CVarArg
        )
        return ((try? ctx.fetch(req)) ?? []).compactMap { j in
            guard let id = j.id else { return nil }
            let action: SyncOperation.Action = j.syncStatus == pendingDelete ? .delete : .update
            return SyncOperation(entityType: .journey, entityId: id, action: action)
        }
    }

    /// Снимки машины, которым ещё некому было переотправиться.
    ///
    /// ПОЧЕМУ ветка вообще нужна. `.vehiclePhoto` попадает в очередь ровно из
    /// двух мест (`VehiclePhotoStore.add` и `makeMain`), очередь живёт в памяти
    /// и умирает вместе с процессом, а привратник (`SyncEnqueuer`) держит
    /// снимок машины в личных данных и с выключенным облаком не выпускает
    /// вовсе. Значит снимок, добавленный в самолёте, до входа или при
    /// выключенной синхронизации, не уезжал НИКОГДА — ни на следующем запуске,
    /// ни при включении облака. А каталог `VehiclePhotos/` исключён из
    /// резервной копии: смена телефона стирала такой снимок насовсем.
    ///
    /// «Ещё не уехал» спрашивается не у `syncStatus`, а у ссылок: у снимка два
    /// размера и две колонки, и пока пуста хоть одна — на сервере лежит не весь
    /// снимок. Тот же признак читает `uploadVehiclePhoto`, и он идемпотентен:
    /// размер, который уже уехал, второй раз не грузится.
    ///
    /// Строки МЁРТВОЙ машины отсеиваются, и это не украшение: сервер ответит на
    /// такую загрузку отказом в доступе, операция уйдёт в `failedQueue` и
    /// останется там навсегда — лечение стало бы новой болезнью.
    ///
    /// А вот по `userId` здесь не сужаем, в отличие от поездок и машин.
    /// У `VehiclePhotoEntity` своего `userId` нет, а у `VehicleEntity` он
    /// проставляется ОДНОЙ разовой миграцией (`migrateUserIdIfNeeded`) и у
    /// машин, заведённых после неё, пуст. Фильтр по нему отсеял бы почти весь
    /// гараж — то есть ровно те снимки, ради которых этот проход и написан.
    nonisolated static func pendingVehiclePhotoOperations(
        in ctx: NSManagedObjectContext
    ) -> [SyncOperation] {
        let vehReq = NSFetchRequest<NSManagedObject>(entityName: "VehicleEntity")
        let alive = Set(((try? ctx.fetch(vehReq)) ?? [])
            .compactMap { $0.value(forKey: "id") as? UUID })
        guard !alive.isEmpty else { return [] }

        let req = NSFetchRequest<NSManagedObject>(entityName: "VehiclePhotoEntity")
        req.predicate = NSPredicate(format: "remoteURL == nil OR thumbnailURL == nil")
        let rows = (try? ctx.fetch(req)) ?? []
        let ops = rows.compactMap { row -> SyncOperation? in
            guard let id = row.value(forKey: "id") as? UUID,
                  let vehicleId = row.value(forKey: "vehicleId") as? UUID,
                  alive.contains(vehicleId) else { return nil }
            return SyncOperation(entityType: .vehiclePhoto, entityId: id, action: .upload)
        }
        return Array(ops.prefix(maxVehiclePhotosPerPass))
    }

    /// Потолок за один проход. Не про выборку — она стоит копейки (6 мс на
    /// двух тысячах строк), а про `SyncQueue.enqueue`: тот на каждой операции
    /// линейно ищет дубль и заново публикует снимок очереди, то есть растёт
    /// квадратично. Замерено на симуляторе, Debug: 500 операций — 32 мс,
    /// 2000 — 462 мс, и это главный поток на запуске приложения.
    ///
    /// Урезать здесь ничего не теряет: это ОПРОС, а не разовая пометка.
    /// Признак «ещё не уехал» живёт в самой строке (пустая ссылка), уехавший
    /// снимок из выборки уходит навсегда, и остаток подберётся следующим
    /// проходом. Очередь всё равно разбирается по одной операции, так что
    /// поставить две тысячи разом быстрее, чем двести, не сделало бы ничего.
    ///
    /// `nonisolated`: читается из `pendingVehiclePhotoOperations`, тоже
    /// `nonisolated` — простое число, изоляция актора ему не нужна.
    private nonisolated static let maxVehiclePhotosPerPass = 200

    private func startForegroundTimer() {
        foregroundTimer?.invalidate()
        foregroundTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { _ in
            Task { await SyncCoordinator.shared.runFullSync() }
        }
    }

    private func stopForegroundTimer() {
        foregroundTimer?.invalidate()
        foregroundTimer = nil
    }
}
