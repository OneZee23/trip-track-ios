import CoreLocation

/// Первый кадр своего «Атласа».
///
/// Кадр стоит на серединах маршрутов: дальняя поездка не уводит его со своего
/// города (решение 0.9.1). Но у новичка середина одна или все рядом, рамка
/// схлопывалась до квартала в 300 м посреди первой поездки, и первым, что человек
/// видел на «Атласе», был кусок улицы (13 ноября 2026). Пока середины лежат кучнее
/// `minimumSpreadMetres`, кадр берёт маршруты целиком.
enum AtlasFirstFrame {
    static let minimumSpreadMetres: Double = 2_000

    static func bounds(middles: [CLLocationCoordinate2D],
                       routes: [[CLLocationCoordinate2D]]) -> GeoBounds? {
        guard let spread = GeoBounds(covering: middles) else { return nil }
        guard diagonalMetres(spread) < minimumSpreadMetres else { return spread }
        return GeoBounds(coveringRoutes: routes) ?? spread
    }

    static func diagonalMetres(_ bounds: GeoBounds) -> Double {
        CLLocation(latitude: bounds.minLat, longitude: bounds.minLon)
            .distance(from: CLLocation(latitude: bounds.maxLat, longitude: bounds.maxLon))
    }
}
