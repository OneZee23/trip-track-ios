import CoreLocation
import Foundation

/// Only the parts of a trip that can be used on a shareable surface.
struct Rewind2026Route: Equatable {
    struct Point: Equatable {
        let latitude: Double
        let longitude: Double

        var coordinate: CLLocationCoordinate2D {
            CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
    }

    let id: UUID
    let date: Date
    let isPrivate: Bool
    let runs: [[Point]]
    let metres: Double
    let seconds: TimeInterval
    let photo: String?

    var timeline: FogTimelineTrip {
        FogTimelineTrip(id: id, startDate: date, runs: runs.map { $0.map(\.coordinate) })
    }

    static func needsTrack(_ trip: Trip, zone: Zone?, edge: Int) -> Bool {
        trip.previewPolyline == nil || trip.hiddenParts?.numbersVisibleOnly == true
            || AtlasPublicPreviewMask.needsDetails(trip, defaultEdge: edge, homeZone: zone)
    }

    init(_ trip: Trip, zone: Zone?, edge: Int) {
        id = trip.id
        date = trip.startDate
        isPrivate = trip.isPrivate
        let mask = HiddenPartsResolver.resolve(
            points: trip.trackPoints, recordingBreaks: trip.recordingBreaks,
            startMetres: trip.hiddenParts?.startMetres ?? edge,
            endMetres: trip.hiddenParts?.endMetres ?? edge,
            sections: trip.hiddenParts?.sections ?? [], zone: zone
        )
        let missingTrack = trip.trackPoints.isEmpty && Self.needsTrack(trip, zone: zone, edge: edge)
        let coordinates: [[CLLocationCoordinate2D]]
        if missingTrack {
            // The list preview has no timestamps. It cannot resolve a hidden section.
            coordinates = []
        } else if trip.trackPoints.isEmpty {
            // Decode the actual bytes, bypassing the feed's unmasked per-ID cache.
            coordinates = FogTimelineFactory.makeTrips(from: [trip]).first?.runs ?? []
        } else {
            coordinates = mask.visibleRuns.map { $0.map(\.coordinate) }
        }

        runs = coordinates.flatMap { run in
            run.split { !CLLocationCoordinate2DIsValid($0) }.compactMap { segment -> [Point]? in
                guard segment.count > 1, let first = segment.first,
                    segment.contains(where: { $0.latitude != first.latitude || $0.longitude != first.longitude })
                else { return nil }
                let points = Array(segment)
                return GeometryUtils.significantIndices(points, budget: 512).map {
                    Point(latitude: points[$0].latitude, longitude: points[$0].longitude)
                }
            }
        }

        if trip.hiddenParts?.numbersVisibleOnly == true {
            let visible = TripSyncPayload.visibleMetrics(mask.visibleRuns)
            metres = visible.distance
            seconds = max(0, (visible.endDate ?? date).timeIntervalSince(visible.startDate ?? date))
        } else {
            metres = max(0, trip.distance)
            seconds = max(0, trip.duration)
        }

        photo =
            missingTrack
            ? nil
            : trip.photos.first {
                !HiddenPartsResolver.photoIsHidden(
                    capturedAt: $0.capturedAt, coordinate: $0.exifCoordinate,
                    resolution: mask, points: trip.trackPoints, zone: zone
                ) && PhotoStorageService.localFileExists(filename: $0.filename)
            }?.filename
    }
}
