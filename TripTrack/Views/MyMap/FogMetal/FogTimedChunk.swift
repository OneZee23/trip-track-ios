import MapKit
import Metal

final class FogTimedChunk {
    let origin: MKMapPoint
    let rect: MKMapRect
    let count: Int
    let buffer: MTLBuffer

    init(origin: MKMapPoint, rect: MKMapRect, count: Int, buffer: MTLBuffer) {
        self.origin = origin
        self.rect = rect
        self.count = count
        self.buffer = buffer
    }
}
