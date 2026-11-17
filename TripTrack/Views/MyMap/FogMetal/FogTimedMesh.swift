import CoreLocation
import MapKit
import Metal
import simd

struct FogTimedMesh {
    struct Span: Equatable {
        let id: UUID
        let date: Date
        let t0: Float
        let t1: Float
        let km: Double
    }

    let chunks: [FogTimedChunk]
    let spans: [Span]
    let totalKm: Double

    var isEmpty: Bool { chunks.isEmpty }

    /// Подпись под картой при пороге `cutoff`: дата поездки, которая сейчас
    /// открывается, и сколько километров уже открыто. Экран и ролик читают её отсюда.
    func caption(at cutoff: Float) -> (date: Date?, openedKm: Double) {
        let active = spans.last(where: { $0.t0 <= cutoff }) ?? spans.first
        let km = spans.reduce(0) { total, span in
            if cutoff >= span.t1 { return total + span.km }
            guard cutoff > span.t0, span.t1 > span.t0 else { return total }
            let fraction = Double(cutoff - span.t0) / Double(span.t1 - span.t0)
            return total + span.km * min(max(fraction, 0), 1)
        }
        return (active?.date, km)
    }
    var segmentCount: Int { chunks.reduce(0) { $0 + $1.count } }

    static let minimumSpanFraction: Double = 0.006

    static func build(trips: [FogTimelineTrip], device: MTLDevice) -> FogTimedMesh {
        let ordered = trips.sorted {
            if $0.startDate != $1.startDate { return $0.startDate < $1.startDate }
            return $0.id.uuidString < $1.id.uuidString
        }
        guard !ordered.isEmpty else { return FogTimedMesh(chunks: [], spans: [], totalKm: 0) }

        let lengths = ordered.map(routeLength)
        let totalMetres = lengths.reduce(0, +)
        let floorFraction = min(minimumSpanFraction, 1 / Double(ordered.count))
        let remainingFraction = max(0, 1 - floorFraction * Double(ordered.count))
        let distanceShare = totalMetres > 0
            ? lengths.map { $0 / totalMetres }
            : Array(repeating: 1 / Double(ordered.count), count: ordered.count)
        var spans: [Span] = []
        var cursor: Double = 0
        var segmentsByChunk: [SIMD2<Int32>: [FogTimedSegment]] = [:]
        var boundsByChunk: [SIMD2<Int32>: MKMapRect] = [:]

        for tripIndex in ordered.indices {
            let trip = ordered[tripIndex]
            let spanStart = cursor
            let allocation = floorFraction + remainingFraction * distanceShare[tripIndex]
            let spanEnd = tripIndex == ordered.count - 1 ? 1 : spanStart + allocation
            cursor = spanEnd
            let routeMetres = lengths[tripIndex]
            spans.append(Span(id: trip.id, date: trip.startDate, t0: Float(spanStart),
                              t1: Float(spanEnd), km: routeMetres / 1000))
            guard routeMetres > 0 else { continue }

            var travelled: Double = 0
            for run in trip.runs where run.count > 1 {
                var previous = run[0]
                for coordinate in run.dropFirst() {
                    let distance = GeometryUtils.haversineDistance(previous, coordinate)
                    guard distance > 0, distance.isFinite else {
                        previous = coordinate
                        continue
                    }
                    let a = MKMapPoint(previous)
                    let b = MKMapPoint(coordinate)
                    let t0 = spanStart + (travelled / routeMetres) * (spanEnd - spanStart)
                    let t1 = spanStart + ((travelled + distance) / routeMetres) * (spanEnd - spanStart)
                    let key = SIMD2<Int32>(
                        Int32(floor((a.x + b.x) / 2 / FogMesh.chunkSize)),
                        Int32(floor((a.y + b.y) / 2 / FogMesh.chunkSize)))
                    let origin = MKMapPoint(x: Double(key.x) * FogMesh.chunkSize,
                                            y: Double(key.y) * FogMesh.chunkSize)
                    let segment = FogTimedSegment(
                        p0: SIMD2<Float>(Float(a.x - origin.x), Float(a.y - origin.y)),
                        p1: SIMD2<Float>(Float(b.x - origin.x), Float(b.y - origin.y)),
                        t0: Float(t0), t1: Float(t1))
                    segmentsByChunk[key, default: []].append(segment)
                    let box = MKMapRect(
                        x: min(a.x, b.x), y: min(a.y, b.y),
                        width: max(abs(a.x - b.x), 1), height: max(abs(a.y - b.y), 1))
                    boundsByChunk[key] = boundsByChunk[key].map { $0.union(box) } ?? box
                    travelled += distance
                    previous = coordinate
                }
            }
        }

        var chunks: [FogTimedChunk] = []
        chunks.reserveCapacity(segmentsByChunk.count)
        for (key, segments) in segmentsByChunk {
            guard let rect = boundsByChunk[key], !segments.isEmpty else { continue }
            let length = MemoryLayout<FogTimedSegment>.stride * segments.count
            guard let buffer = segments.withUnsafeBytes({ bytes -> MTLBuffer? in
                guard let base = bytes.baseAddress else { return nil }
                return device.makeBuffer(bytes: base, length: length, options: .storageModeShared)
            }) else { continue }
            chunks.append(FogTimedChunk(
                origin: MKMapPoint(x: Double(key.x) * FogMesh.chunkSize,
                                   y: Double(key.y) * FogMesh.chunkSize),
                rect: rect, count: segments.count, buffer: buffer))
        }

        return FogTimedMesh(chunks: chunks, spans: spans, totalKm: totalMetres / 1000)
    }

    private static func routeLength(_ trip: FogTimelineTrip) -> Double {
        trip.runs.reduce(0) { total, run in
            guard run.count > 1 else { return total }
            return total + zip(run, run.dropFirst()).reduce(0) { distance, pair in
                let segmentDistance = GeometryUtils.haversineDistance(pair.0, pair.1)
                return distance + (segmentDistance.isFinite && segmentDistance > 0 ? segmentDistance : 0)
            }
        }
    }
}
