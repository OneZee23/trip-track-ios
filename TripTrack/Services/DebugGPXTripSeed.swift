#if DEBUG
import CoreData
import CoreLocation
import Foundation

@MainActor
enum DebugGPXTripSeed {
    static let launchArgument = "-seed-trip-gpx"
    private static let seededPathKey = "debug.seedTripGPX.path"

    static var requestedPath: String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: launchArgument),
              arguments.indices.contains(index + 1) else { return nil }
        let path = arguments[index + 1]
        return path.hasPrefix("/") ? path : nil
    }

    static func run(path: String) async {
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        UserDefaults.standard.set(AppTab.maps.rawValue, forKey: AppTab.storageKey)
        let url = URL(fileURLWithPath: path)
        guard url.isFileURL, FileManager.default.fileExists(atPath: url.path),
              UserDefaults.standard.string(forKey: seededPathKey) != url.standardizedFileURL.path,
              let parsed = GPXParser.parse(url: url),
              parsed.runs.contains(where: { $0.count > 1 }) else { return }

        let hasGPXTimes = parsed.runs.flatMap { $0 }.allSatisfy { $0.timestamp != nil }
        let fallbackStart = Date().addingTimeInterval(-Double(parsed.pointCount))
        var flattened: [TrackPoint] = []
        var previewRuns: [[CLLocationCoordinate2D]] = []
        var recordingBreaks: [Date] = []
        var index = 0
        let fallbackSpeed = 35_000 / 3_600.0

        for run in parsed.runs where run.count > 1 {
            var coordinates: [CLLocationCoordinate2D] = []
            for (runIndex, rawPoint) in run.enumerated() {
                let timestamp = hasGPXTimes
                    ? rawPoint.timestamp!
                    : fallbackStart.addingTimeInterval(Double(index))
                let coordinate = CLLocationCoordinate2D(
                    latitude: rawPoint.latitude, longitude: rawPoint.longitude)
                let previous = runIndex > 0 ? run[runIndex - 1] : nil
                let speed: Double
                if hasGPXTimes, let previous,
                   let previousDate = previous.timestamp,
                   timestamp.timeIntervalSince(previousDate) > 0 {
                    let previousCoordinate = CLLocationCoordinate2D(
                        latitude: previous.latitude, longitude: previous.longitude)
                    speed = GeometryUtils.haversineDistance(previousCoordinate, coordinate)
                        / timestamp.timeIntervalSince(previousDate)
                } else {
                    speed = hasGPXTimes ? 0 : fallbackSpeed
                }
                flattened.append(TrackPoint(
                    latitude: coordinate.latitude,
                    longitude: coordinate.longitude,
                    altitude: rawPoint.altitude ?? 0,
                    speed: speed,
                    horizontalAccuracy: 5,
                    timestamp: timestamp,
                    recordingSegmentIndex: previewRuns.count))
                coordinates.append(coordinate)
                index += 1
            }
            if !flattened.isEmpty, previewRuns.isEmpty == false {
                recordingBreaks.append(flattened[flattened.count - run.count].timestamp)
            }
            let simplified = GeometryUtils.simplifyRDP(coordinates, epsilon: 0.00003)
            previewRuns.append(simplified.count > 1 ? simplified : coordinates)
        }

        // Без машины в гараже поездка пишется «без транспорта»: это законный выбор, и
        // отладочный импорт не должен из-за пустого гаража молча ничего не создавать.
        guard flattened.count > 1,
              let startDate = flattened.first?.timestamp,
              let endDate = flattened.last?.timestamp else { return }
        let vehicleId = SettingsManager.shared.activeRecordableVehicleId

        let distances = zip(flattened, flattened.dropFirst()).reduce(0.0) { total, pair in
            guard pair.0.recordingSegmentIndex == pair.1.recordingSegmentIndex else { return total }
            return total + GeometryUtils.haversineDistance(pair.0.coordinate, pair.1.coordinate)
        }
        let speeds = flattened.map(\.speed)
        let previewCoordinates = previewRuns.flatMap { $0 }
        var previewBreaks: [Int] = []
        var previewCount = 0
        for (runIndex, run) in previewRuns.enumerated() {
            if runIndex > 0 { previewBreaks.append(previewCount) }
            previewCount += run.count
        }

        let context = PersistenceController.shared.container.viewContext
        let entity = TripEntity(context: context)
        let tripId = UUID()
        entity.id = tripId
        entity.startDate = startDate
        entity.endDate = endDate
        entity.distance = distances
        entity.averageSpeed = endDate > startDate ? distances / endDate.timeIntervalSince(startDate) : 0
        entity.maxSpeed = speeds.max() ?? fallbackSpeed
        entity.vehicleId = vehicleId
        entity.isTransfer = false
        entity.isPrivate = true
        entity.isTrackProcessed = true
        entity.source = TripOrigin.recorded.rawValue
        entity.confirmation = TripConfirmation.confirmed.rawValue
        entity.roadFillState = RoadFillState.done.rawValue
        entity.fuelCurrency = FuelCurrency.current
        entity.userId = SettingsManager.shared.localUserId
        entity.title = "GPX demo"
        entity.lastModifiedAt = Date()
        entity.previewPolyline = Trip.encodePolyline(previewCoordinates)
        entity.setValue(String(data: (try? JSONEncoder().encode(previewBreaks)) ?? Data("[]".utf8),
                               encoding: .utf8), forKey: "previewBreaksJSON")
        entity.recordingBreaksJSON = String(data: (try? JSONEncoder().encode(recordingBreaks)) ?? Data("[]".utf8),
                                            encoding: .utf8)

        for point in flattened {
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

        guard PersistenceController.shared.save(),
              let trip = CoreDataTripRepository(persistenceController: .shared)
                .fetchTripDetail(id: tripId) else { return }
        _ = await TripWorldEntry.placesAndReveal(trip: trip)
        UserDefaults.standard.set(url.standardizedFileURL.path, forKey: seededPathKey)
    }

    private final class GPXParser: NSObject, XMLParserDelegate {
        struct Point {
            let latitude: Double
            let longitude: Double
            var altitude: Double?
            var timestamp: Date?
        }

        private var runs: [[Point]] = []
        private var currentRun: [Point] = []
        private var currentPoint: Point?
        private var currentField: String?
        private var fieldText = ""
        private var malformed = false

        static func parse(url: URL) -> (runs: [[Point]], pointCount: Int)? {
            guard let parser = XMLParser(contentsOf: url) else { return nil }
            let delegate = GPXParser()
            parser.delegate = delegate
            guard parser.parse(), !delegate.malformed else { return nil }
            if !delegate.currentRun.isEmpty { delegate.runs.append(delegate.currentRun) }
            let runs = delegate.runs.filter { !$0.isEmpty }
            return (runs, runs.reduce(0) { $0 + $1.count })
        }

        func parser(_ parser: XMLParser, didStartElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?,
                    attributes attributeDict: [String: String] = [:]) {
            switch elementName.lowercased() {
            case "trkseg":
                if !currentRun.isEmpty {
                    runs.append(currentRun)
                    currentRun = []
                }
            case "trkpt":
                guard let latitudeText = attributeDict["lat"], let latitude = Double(latitudeText),
                      let longitudeText = attributeDict["lon"], let longitude = Double(longitudeText),
                      CLLocationCoordinate2DIsValid(CLLocationCoordinate2D(
                        latitude: latitude, longitude: longitude)) else {
                    malformed = true
                    return
                }
                currentPoint = Point(latitude: latitude, longitude: longitude)
            case "ele", "time":
                guard currentPoint != nil else { return }
                currentField = elementName.lowercased()
                fieldText = ""
            default:
                break
            }
        }

        func parser(_ parser: XMLParser, foundCharacters string: String) {
            guard currentField != nil else { return }
            fieldText += string
        }

        func parser(_ parser: XMLParser, didEndElement elementName: String,
                    namespaceURI: String?, qualifiedName qName: String?) {
            switch elementName.lowercased() {
            case "ele":
                if currentField == "ele" { currentPoint?.altitude = Double(fieldText.trimmingCharacters(in: .whitespacesAndNewlines)) }
                currentField = nil
            case "time":
                if currentField == "time" { currentPoint?.timestamp = Self.date(fieldText.trimmingCharacters(in: .whitespacesAndNewlines)) }
                currentField = nil
            case "trkpt":
                if let currentPoint { currentRun.append(currentPoint) }
                currentPoint = nil
                currentField = nil
            case "trkseg":
                if !currentRun.isEmpty {
                    runs.append(currentRun)
                    currentRun = []
                }
            default:
                break
            }
        }

        private static func date(_ value: String) -> Date? {
            let fractional = ISO8601DateFormatter()
            fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = fractional.date(from: value) { return date }
            let standard = ISO8601DateFormatter()
            standard.formatOptions = [.withInternetDateTime]
            return standard.date(from: value)
        }
    }
}
#endif
