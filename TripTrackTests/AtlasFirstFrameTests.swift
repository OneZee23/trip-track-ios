import CoreLocation
import XCTest
@testable import TripTrack

final class AtlasFirstFrameTests: XCTestCase {
    /// Одна поездка по городу: кадр — весь маршрут, а не квартал вокруг его середины.
    func testSingleTripFramesTheWholeRoute() throws {
        let route = line(from: (45.03, 38.95), to: (45.06, 38.99), count: 20)
        let bounds = try XCTUnwrap(AtlasFirstFrame.bounds(middles: [route[10]], routes: [route]))
        XCTAssertEqual(bounds.minLat, 45.03, accuracy: 1e-9)
        XCTAssertEqual(bounds.maxLat, 45.06, accuracy: 1e-9)
        XCTAssertGreaterThan(AtlasFirstFrame.diagonalMetres(bounds), 4_000)
    }

    /// Середины разбросаны по городу — кадр прежний, по серединам: дальняя поездка
    /// не уводит его со своего города.
    func testSpreadMiddlesKeepTheMiddleFrame() throws {
        let city = line(from: (45.03, 38.95), to: (45.06, 38.99), count: 20)
        let roadTrip = line(from: (45.03, 38.95), to: (43.02, 44.68), count: 50)
        let middles = [city[10], CLLocationCoordinate2D(latitude: 45.00, longitude: 39.05), roadTrip[25]]
        let bounds = try XCTUnwrap(AtlasFirstFrame.bounds(middles: middles, routes: [city, roadTrip]))
        XCTAssertEqual(bounds.minLat, middles.map(\.latitude).min()!, accuracy: 1e-9)
        XCTAssertEqual(bounds.maxLon, middles.map(\.longitude).max()!, accuracy: 1e-9)
    }

    /// Две поездки с соседними серединами — тоже маршруты целиком.
    func testCloseMiddlesFrameTheRoutes() throws {
        let a = line(from: (45.03, 38.95), to: (45.05, 38.97), count: 10)
        let b = line(from: (45.05, 38.95), to: (45.03, 38.97), count: 10)
        let bounds = try XCTUnwrap(AtlasFirstFrame.bounds(middles: [a[5], b[5]], routes: [a, b]))
        XCTAssertEqual(bounds.minLat, 45.03, accuracy: 1e-9)
        XCTAssertEqual(bounds.maxLon, 38.97, accuracy: 1e-9)
    }

    func testNoTripsNoFrame() {
        XCTAssertNil(AtlasFirstFrame.bounds(middles: [], routes: []))
    }

    private func line(from a: (Double, Double), to b: (Double, Double),
                      count: Int) -> [CLLocationCoordinate2D] {
        (0..<count).map { i in
            let t = Double(i) / Double(count - 1)
            return CLLocationCoordinate2D(latitude: a.0 + (b.0 - a.0) * t,
                                          longitude: a.1 + (b.1 - a.1) * t)
        }
    }
}
