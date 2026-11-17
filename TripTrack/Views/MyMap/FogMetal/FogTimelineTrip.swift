import CoreLocation
import Foundation

struct FogTimelineTrip {
    let id: UUID
    let startDate: Date
    let runs: [[CLLocationCoordinate2D]]
}
