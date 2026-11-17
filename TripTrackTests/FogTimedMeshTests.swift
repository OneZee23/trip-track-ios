import CoreLocation
import Metal
import XCTest
@testable import TripTrack

final class FogTimedMeshTests: XCTestCase {
    func testTimedSegmentUsesTheMirroredMetalStride() {
        XCTAssertEqual(MemoryLayout<FogTimedSegment>.stride, 24)
        XCTAssertEqual(MemoryLayout<FogTimedSegment>.offset(of: \.p0), 0)
        XCTAssertEqual(MemoryLayout<FogTimedSegment>.offset(of: \.p1), 8)
        XCTAssertEqual(MemoryLayout<FogTimedSegment>.offset(of: \.t0), 16)
        XCTAssertEqual(MemoryLayout<FogTimedSegment>.offset(of: \.t1), 20)
    }

    func testSpansFollowChronologicalOrderAndStableIdTieBreak() throws {
        let device = try metalDevice()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let late = trip(id: uuid(3), date: date.addingTimeInterval(20), offset: 0.02)
        let tiedLaterId = trip(id: uuid(2), date: date, offset: 0.01)
        let tiedEarlierId = trip(id: uuid(1), date: date, offset: 0)

        let mesh = FogTimedMesh.build(trips: [late, tiedLaterId, tiedEarlierId], device: device)

        XCTAssertEqual(mesh.spans.map(\.id), [tiedEarlierId.id, tiedLaterId.id, late.id])
        XCTAssertEqual(mesh.spans.first?.t0, 0)
        XCTAssertEqual(mesh.spans.last?.t1, 1)
        XCTAssertTrue(zip(mesh.spans, mesh.spans.dropFirst()).allSatisfy { $0.0.t1 <= $0.1.t0 })
    }

    func testEveryTripGetsTheMinimumTimelineSpan() throws {
        let device = try metalDevice()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let longTrip = trip(id: uuid(1), date: date, offset: 0, lengthMetres: 40_000)
        let shortTrip = trip(id: uuid(2), date: date.addingTimeInterval(1), offset: 0.5,
                             lengthMetres: 30)

        let mesh = FogTimedMesh.build(trips: [longTrip, shortTrip], device: device)
        let shortSpan = try XCTUnwrap(mesh.spans.first { $0.id == shortTrip.id })

        XCTAssertGreaterThanOrEqual(Double(shortSpan.t1 - shortSpan.t0), 0.006)
    }

    func testSegmentTimeGrowsMonotonicallyWithinTrip() throws {
        let device = try metalDevice()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let delta = 800.0 / 111_000
        let route = (0...8).map { coordinate(offset: Double($0) * delta / 8) }
        let mesh = FogTimedMesh.build(
            trips: [FogTimelineTrip(id: uuid(1), startDate: date, runs: [route])], device: device)
        let segments = mesh.chunks.flatMap(readSegments).sorted { $0.t0 < $1.t0 }

        XCTAssertGreaterThan(segments.count, 2)
        for segment in segments {
            XCTAssertGreaterThan(segment.t1, segment.t0)
        }
        for pair in zip(segments, segments.dropFirst()) {
            XCTAssertLessThanOrEqual(pair.0.t1, pair.1.t0 + 0.000001)
        }
    }

    func testSeparateRunsDoNotGainAConnectingSegment() throws {
        let device = try metalDevice()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let first = [coordinate(offset: 0), coordinate(offset: 0.001)]
        let second = [coordinate(offset: 1), coordinate(offset: 1.001)]
        let mesh = FogTimedMesh.build(
            trips: [FogTimelineTrip(id: uuid(1), startDate: date, runs: [first, second])],
            device: device)

        XCTAssertEqual(mesh.segmentCount, 2)
        let lengths = mesh.chunks.flatMap(readSegments).map { segment -> Float in
            hypot(segment.p1.x - segment.p0.x, segment.p1.y - segment.p0.y)
        }
        XCTAssertEqual(lengths.count, 2)
        XCTAssertTrue(lengths.allSatisfy { $0 < 1_000 })
    }

    func testEmptyInputHasNoSpansOrDistance() throws {
        let mesh = FogTimedMesh.build(trips: [], device: try metalDevice())

        XCTAssertTrue(mesh.spans.isEmpty)
        XCTAssertTrue(mesh.chunks.isEmpty)
        XCTAssertEqual(mesh.segmentCount, 0)
        XCTAssertEqual(mesh.totalKm, 0)
    }

    func testTotalDistanceExcludesGapsBetweenRuns() throws {
        let device = try metalDevice()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let first = [coordinate(offset: 0), coordinate(offset: 0.01)]
        let second = [coordinate(offset: 2), coordinate(offset: 2.02)]
        let expected = GeometryUtils.haversineDistance(first[0], first[1])
            + GeometryUtils.haversineDistance(second[0], second[1])

        let mesh = FogTimedMesh.build(
            trips: [FogTimelineTrip(id: uuid(1), startDate: date, runs: [first, second])],
            device: device)

        XCTAssertEqual(mesh.totalKm, expected / 1_000, accuracy: 0.000001)
        XCTAssertEqual(mesh.spans.first?.km ?? 0, expected / 1_000, accuracy: 0.000001)
    }

    private func trip(id: UUID, date: Date, offset: Double,
                      lengthMetres: Double = 1_000) -> FogTimelineTrip {
        let delta = lengthMetres / 111_000
        return FogTimelineTrip(id: id, startDate: date,
                               runs: [[coordinate(offset: offset), coordinate(offset: offset + delta)]])
    }

    private func coordinate(offset: Double) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: 45, longitude: 38 + offset)
    }

    private func uuid(_ suffix: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", suffix))!
    }

    private func metalDevice() throws -> MTLDevice {
        guard let device = MTLCreateSystemDefaultDevice() else { throw XCTSkip("Metal unavailable") }
        return device
    }

    private func readSegments(_ chunk: FogTimedChunk) -> [FogTimedSegment] {
        let pointer = chunk.buffer.contents().bindMemory(to: FogTimedSegment.self,
                                                        capacity: chunk.count)
        return (0..<chunk.count).map { pointer[$0] }
    }
}
