import CoreLocation
import Foundation

enum AtlasPublicPreviewMask {
    static func needsDetails(_ trip: Trip, defaultEdge: Int, homeZone: Zone?) -> Bool {
        let parts = trip.hiddenParts ?? TripHiddenParts()
        return defaultEdge > 0 || (parts.startMetres ?? 0) > 0
            || (parts.endMetres ?? 0) > 0 || !parts.sections.isEmpty
            || homeZone != nil
    }

    static func apply(trips: [Trip], detailsById: [UUID: Trip],
                      defaultEdge: Int, homeZone: Zone?) -> [Trip] {
        trips.map { summary in
            // Подробности свежее сводки: скрытые участки берутся из них, когда
            // они есть, иначе маска резала бы по прежней правке.
            let current = detailsById[summary.id] ?? summary
            let parts = current.hiddenParts ?? TripHiddenParts()
            let needsMask = needsDetails(current, defaultEdge: defaultEdge, homeZone: homeZone)
            guard needsMask else { return summary }
            guard let full = detailsById[summary.id], !full.trackPoints.isEmpty else {
                var unavailable = summary
                unavailable.previewPolyline = nil
                unavailable.previewBreaks = nil
                return unavailable
            }
            let resolution = HiddenPartsResolver.resolve(
                points: full.trackPoints, recordingBreaks: full.recordingBreaks,
                startMetres: parts.startMetres ?? defaultEdge,
                endMetres: parts.endMetres ?? defaultEdge,
                sections: parts.sections, zone: homeZone)
            guard !resolution.hiddenRuns.isEmpty else { return summary }
            var publicTrip = summary
            publicTrip.previewPolyline = Trip.encodePolyline(resolution.previewPoints)
            publicTrip.previewBreaks = resolution.previewBreaks
            publicTrip.photos = FilmingModeFilters.visiblePhotos(
                full.photos, points: full.trackPoints, resolution: resolution,
                homeZone: homeZone)
            return publicTrip
        }
    }

    static func hiddenTrips(detailsById: [UUID: Trip], defaultEdge: Int,
                            homeZone: Zone?) -> [Trip] {
        detailsById.values.filter { trip in
            let parts = trip.hiddenParts ?? TripHiddenParts()
            return defaultEdge > 0 || (parts.startMetres ?? 0) > 0
                || (parts.endMetres ?? 0) > 0 || !parts.sections.isEmpty
        }
    }
}
