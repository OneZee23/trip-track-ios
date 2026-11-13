import CoreLocation
import MapKit

enum FogTimelineFactory {
    static func makeTrips(from trips: [Trip]) -> [FogTimelineTrip] {
        trips.compactMap { trip in
            guard !trip.isDraft, trip.endDate != nil,
                  let data = trip.previewPolyline else { return nil }
            let coordinates = Trip.decodePolyline(data)
            guard !coordinates.isEmpty else { return nil }
            let breaks = Set((trip.previewBreaks ?? []).filter {
                $0 > 0 && $0 < coordinates.count
            }).sorted()
            var runs: [[CLLocationCoordinate2D]] = []
            var start = 0
            for boundary in breaks {
                runs.append(Array(coordinates[start..<boundary]))
                start = boundary
            }
            runs.append(Array(coordinates[start..<coordinates.count]))
            return FogTimelineTrip(id: trip.id, startDate: trip.startDate, runs: runs)
        }
    }

    static func routeRect(for trips: [FogTimelineTrip]) -> MKMapRect? {
        let points = trips.flatMap { $0.runs.flatMap { $0 } }.map { MKMapPoint($0) }
        guard let first = points.first else { return nil }
        let rect = points.dropFirst().reduce(MKMapRect(origin: first, size: MKMapSize(width: 0, height: 0))) { current, point in
            current.union(MKMapRect(origin: point, size: MKMapSize(width: 0, height: 0)))
        }
        let paddingX = max(rect.width * 0.18, 512)
        let paddingY = max(rect.height * 0.32, 512)
        return rect.insetBy(dx: -paddingX, dy: -paddingY)
    }

    /// Кадр проявления. Кадр карты, с которой пришли, побеждает, пока в нём есть
    /// хоть часть маршрутов: человек приблизил свой город — проигрывается город.
    /// Кадр мимо маршрутов (или его нет вовсе) проиграл бы пустую мглу, и тогда
    /// камера встаёт на рамку маршрутов. Пока рамки нет (меш ещё строится),
    /// кадра нет тоже: камеру ставят один раз, и ставить её до ответа нельзя.
    static func camera(viewport: MKMapRect?, routes: MKMapRect?) -> MKMapRect? {
        guard let routes else { return nil }
        guard let viewport, viewport.width > 0, viewport.height > 0,
              viewport.intersects(routes) else { return routes }
        return viewport
    }
}
