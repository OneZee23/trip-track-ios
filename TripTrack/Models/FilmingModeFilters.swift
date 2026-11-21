import CoreLocation

enum FilmingModeFilters {
    static func visiblePhotos(
        _ photos: [TripPhoto],
        points: [TrackPoint],
        resolution: HiddenPartsResolution,
        homeZone: Zone?
    ) -> [TripPhoto] {
        photos.filter {
            !HiddenPartsResolver.photoIsHidden(
                capturedAt: $0.capturedAt, coordinate: $0.exifCoordinate,
                resolution: resolution, points: points, zone: homeZone)
        }
    }

    /// Отметки, которые режим съёмки показывает: та же граница, что у экрана поездки, —
    /// время отметки вне скрытых кусков. Без точек трека скрытое не вычислить, и тогда
    /// не показывается ни одна: отметка «Дом» на записи экрана хуже пустой карты.
    static func visibleCheckpoints(
        _ checkpoints: [TripCheckpoint],
        points: [TrackPoint],
        resolution: HiddenPartsResolution
    ) -> [TripCheckpoint] {
        guard !points.isEmpty else { return [] }
        return checkpoints.filter { checkpoint in
            !resolution.hiddenRanges.contains { $0.from <= checkpoint.timestamp && checkpoint.timestamp <= $0.to }
        }
    }

    /// Обложка путешествия в режиме съёмки. Без точек трека её не показывают вовсе:
    /// пустой ответ резолвера не знает ни одного скрытого куска и пропустил бы любой кадр.
    static func coverIsVisible(
        _ photo: TripPhoto,
        points: [TrackPoint],
        resolution: HiddenPartsResolution,
        homeZone: Zone?
    ) -> Bool {
        !points.isEmpty && !visiblePhotos([photo], points: points, resolution: resolution, homeZone: homeZone).isEmpty
    }

    static func hidesPlace(
        _ coordinate: CLLocationCoordinate2D,
        trips: [Trip],
        homeZone: Zone?,
        defaultEdgeMetres: Int?
    ) -> Bool {
        if let homeZone,
           PrivacyZone.hides(coordinate, centre: homeZone.centre, radius: homeZone.radius) {
            return true
        }
        for trip in trips where !trip.trackPoints.isEmpty {
            let parts = trip.hiddenParts ?? TripHiddenParts()
            let resolution = HiddenPartsResolver.resolve(
                points: trip.trackPoints,
                recordingBreaks: trip.recordingBreaks,
                startMetres: parts.startMetres ?? defaultEdgeMetres ?? 0,
                endMetres: parts.endMetres ?? defaultEdgeMetres ?? 0,
                sections: parts.sections,
                zone: homeZone
            )
            if resolution.hiddenRuns.flatMap({ $0 }).contains(where: {
                GeometryUtils.haversineDistance(coordinate, $0.coordinate) <= 75
            }) { return true }
        }
        return false
    }

    static func keepsLocationDot(isFilming: Bool, isRecordingScreen: Bool) -> Bool {
        !isFilming || isRecordingScreen
    }
}
