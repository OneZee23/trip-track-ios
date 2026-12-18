import CoreData
import CoreLocation
import MapKit
import Metal
import XCTest
@testable import TripTrack

final class Release098FixesTests: XCTestCase {

    // MARK: - P0: photoIsHidden Home Privacy Zone & fallthrough

    func testPhotoInsideHomeZoneIsHiddenEvenWhenCapturedAtIsOutsideHiddenRanges() {
        let base = Date(timeIntervalSince1970: 1_770_000_000)
        let home = CLLocationCoordinate2D(latitude: 55.7558, longitude: 37.6173)
        let far = CLLocationCoordinate2D(latitude: 55.8000, longitude: 37.6173)
        let p0 = TrackPoint(latitude: home.latitude, longitude: home.longitude, timestamp: base)
        let p1 = TrackPoint(latitude: far.latitude, longitude: far.longitude, timestamp: base.addingTimeInterval(300))
        let zone = Zone(centre: home, radius: 500)
        let resolution = HiddenPartsResolver.resolve(
            points: [p0, p1], recordingBreaks: [],
            startMetres: 0, endMetres: 0, sections: [], zone: zone)

        // Photo captured at a timestamp outside hiddenRanges, yet EXIF is inside Home Zone.
        let hidden = HiddenPartsResolver.photoIsHidden(
            capturedAt: base.addingTimeInterval(300),
            coordinate: CLLocationCoordinate2D(latitude: 55.7560, longitude: 37.6175),
            resolution: resolution,
            points: [p0, p1],
            zone: zone
        )
        XCTAssertTrue(hidden, "Photo with EXIF inside Home Zone must stay hidden regardless of capturedAt")
    }

    func testPhotoNearHiddenTrackPointIsHiddenEvenWhenCapturedAtMissesHiddenRange() {
        let base = Date(timeIntervalSince1970: 1_770_000_000)
        let hiddenPoint = CLLocationCoordinate2D(latitude: 55.7558, longitude: 37.6173)
        let midPoint = CLLocationCoordinate2D(latitude: 55.7700, longitude: 37.6173)
        let farPoint = CLLocationCoordinate2D(latitude: 55.7900, longitude: 37.6173)
        let p0 = TrackPoint(latitude: hiddenPoint.latitude, longitude: hiddenPoint.longitude, timestamp: base)
        let p1 = TrackPoint(latitude: midPoint.latitude, longitude: midPoint.longitude, timestamp: base.addingTimeInterval(120))
        let p2 = TrackPoint(latitude: farPoint.latitude, longitude: farPoint.longitude, timestamp: base.addingTimeInterval(240))

        let resolution = HiddenPartsResolver.resolve(
            points: [p0, p1, p2], recordingBreaks: [],
            startMetres: 500, endMetres: 0, sections: [], zone: nil)

        // Photo taken 30s after the hidden segment ended, but physically 20m from the hidden start point.
        let hidden = HiddenPartsResolver.photoIsHidden(
            capturedAt: base.addingTimeInterval(150),
            coordinate: CLLocationCoordinate2D(latitude: 55.7559, longitude: 37.6174),
            resolution: resolution,
            points: [p0, p1, p2],
            zone: nil
        )
        XCTAssertTrue(hidden, "Photo within 150m of a hidden point must stay hidden even if capturedAt falls outside hiddenRanges")
    }

    func testTripSyncPayloadHidesHomeZonePhotoWhenTrackPointsNotLoaded() {
        let persistence = PersistenceController(inMemory: true)
        let context = persistence.container.viewContext

        let tripEntity = TripEntity(context: context)
        let tripId = UUID()
        let now = Date(timeIntervalSince1970: 1_770_000_000)
        tripEntity.id = tripId
        tripEntity.startDate = now
        tripEntity.endDate = now.addingTimeInterval(600)
        tripEntity.distance = 12_000
        tripEntity.source = TripOrigin.manual.rawValue
        tripEntity.serverCreatedAt = now

        let home = CLLocationCoordinate2D(latitude: 55.7558, longitude: 37.6173)
        let far = CLLocationCoordinate2D(latitude: 55.8500, longitude: 37.7500)

        let homePhoto = TripPhotoEntity(context: context)
        homePhoto.id = UUID()
        homePhoto.filename = "home.jpg"
        homePhoto.timestamp = now.addingTimeInterval(10)
        homePhoto.capturedAt = now.addingTimeInterval(10)
        homePhoto.exifLatitude = NSNumber(value: home.latitude)
        homePhoto.exifLongitude = NSNumber(value: home.longitude)
        homePhoto.sortOrder = 0
        homePhoto.trip = tripEntity

        let roadPhoto = TripPhotoEntity(context: context)
        roadPhoto.id = UUID()
        roadPhoto.filename = "road.jpg"
        roadPhoto.timestamp = now.addingTimeInterval(300)
        roadPhoto.capturedAt = now.addingTimeInterval(300)
        roadPhoto.exifLatitude = NSNumber(value: far.latitude)
        roadPhoto.exifLongitude = NSNumber(value: far.longitude)
        roadPhoto.sortOrder = 1
        roadPhoto.trip = tripEntity

        let trip = Trip(
            id: tripId,
            startDate: now,
            endDate: now.addingTimeInterval(600),
            distance: 12_000,
            maxSpeed: 0,
            averageSpeed: 0,
            trackPoints: [],
            fuelUsed: 0,
            elevation: 0,
            isPrivate: false,
            earnedBadgeIds: [],
            xpEarned: 0,
            isOnServer: true,
            source: .manual
        )

        let zone = Zone(centre: home, radius: 500)
        let payload = TripSyncPayload(trip: trip, entity: tripEntity, zone: zone)
        let uploadedFilenames = payload.photos?.map { $0.filename } ?? []

        XCTAssertEqual(uploadedFilenames, ["road.jpg"], "Photo inside Home Zone must be omitted even when trackPoints are not loaded")
    }

    // MARK: - P1: Badge countriesCount & veteran_2026 persistence

    func testBadgeStatsComputesCountriesCountAndUnlocksAmbassadorAndGlobetrotter() {
        let now = Date(timeIntervalSince1970: 1_770_000_000)
        let coords: [(Double, Double, String)] = [
            (55.75, 37.61, "RU"),
            (52.52, 13.40, "DE"),
            (48.85, 2.35, "FR"),
            (41.90, 12.49, "IT"),
            (40.41, -3.70, "ES"),
        ]

        let trips: [Trip] = coords.enumerated().map { idx, item in
            let start = now.addingTimeInterval(Double(idx) * 86_400)
            let p0 = TrackPoint(latitude: item.0, longitude: item.1, timestamp: start)
            let p1 = TrackPoint(latitude: item.0 + 0.05, longitude: item.1 + 0.05, timestamp: start.addingTimeInterval(600))
            return Trip(
                startDate: start,
                endDate: start.addingTimeInterval(600),
                distance: 8_000,
                maxSpeed: 20,
                averageSpeed: 13,
                trackPoints: [p0, p1],
                fuelUsed: 0,
                elevation: 0,
                isPrivate: false,
                earnedBadgeIds: [],
                xpEarned: 0
            )
        }

        let resolver: (CLLocationCoordinate2D) -> String? = { coord in
            coords.first { abs($0.0 - coord.latitude) < 1 && abs($0.1 - coord.longitude) < 1 }?.2
        }

        let twoStats = BadgeManager.computeStats(from: Array(trips.prefix(2)), countryCode: resolver)
        XCTAssertEqual(twoStats.countriesCount, 2)
        XCTAssertTrue(Badge.all.first { $0.id == "ambassador" }!.checkUnlocked(twoStats))
        XCTAssertFalse(Badge.all.first { $0.id == "globetrotter" }!.checkUnlocked(twoStats))

        let fiveStats = BadgeManager.computeStats(from: trips, countryCode: resolver)
        XCTAssertEqual(fiveStats.countriesCount, 5)
        XCTAssertTrue(Badge.all.first { $0.id == "globetrotter" }!.checkUnlocked(fiveStats))
    }

    func testVeteran2026IsExternallyUnlockedAndPreserved() {
        XCTAssertTrue(Badge.externallyUnlockedIds.contains("veteran_2026"))
        XCTAssertNotNil(Badge.all.first { $0.id == "veteran_2026" })
    }

    // MARK: - P1: Multi-vehicle Bluetooth & Sold vehicle handling

    @MainActor
    func testBluetoothLookupPrefersRecordableVehicleAndReassignsUUID() {
        let settings = SettingsManager.shared
        let savedVehicles = settings.vehicles
        let savedDevices = settings.savedBluetoothDevices
        defer {
            settings.vehicles = savedVehicles
            settings.savedBluetoothDevices = savedDevices
        }

        var soldCar = Vehicle(name: "Old Polo", type: .car)
        soldCar.soldAt = Date()
        let activeCar = Vehicle(name: "Daily Golf", type: .car)
        settings.vehicles = [soldCar, activeCar]
        settings.savedBluetoothDevices = [
            SavedBluetoothDevice(uuid: "bt-old", name: "Car Audio", vehicleId: soldCar.id),
            SavedBluetoothDevice(uuid: "bt-new", name: "Car Audio", vehicleId: activeCar.id),
        ]

        XCTAssertEqual(settings.vehicleId(forDeviceName: "Car Audio"), activeCar.id)
        XCTAssertTrue(settings.hasLinkedRecordableStereo)

        // Re-adding the same UUID updates its vehicle binding instead of duplicating.
        settings.addBluetoothDevice(SavedBluetoothDevice(uuid: "bt-new", name: "Car Audio", vehicleId: activeCar.id))
        XCTAssertEqual(settings.savedBluetoothDevices.filter { $0.uuid == "bt-new" }.count, 1)

        // Removing the active vehicle's stereo leaves only the sold car's leftover, so hasLinkedRecordableStereo is false.
        settings.removeBluetoothDevice(forVehicle: activeCar.id)
        XCTAssertNil(settings.bluetoothDevice(forVehicle: activeCar.id))
        XCTAssertFalse(settings.hasLinkedRecordableStereo)
    }

    // MARK: - P1: AtlasTimelapseExporter captionTag

    func testTimelapseExporterJobAcceptsOptionalCaptionTag() throws {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("Metal unavailable") }
        let mesh = FogTimedMesh.build(trips: [], device: device)
        let job = AtlasTimelapseExporter.Job(
            mesh: mesh,
            camera: MKMapRect.world,
            palette: .night,
            cells: false,
            clock: TimelapseClock(playbackStart: 0, playbackEnd: 1, duration: 12, reduceMotion: false),
            language: .ru,
            unit: .km,
            captionTag: "2026"
        )
        XCTAssertEqual(job.captionTag, "2026")
    }
}
