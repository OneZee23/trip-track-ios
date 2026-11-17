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

    /// Полная детализация: каждый отрезок превью. Её читают ролик и тесты.
    let chunks: [FogTimedChunk]
    /// Уровни детали для экрана, от полного к грубому: `minLength` — сколько
    /// точек карты отрезок обязан пройти, прежде чем точку оставят.
    let levels: [Level]
    /// Жилка проявления — только впервые открытое (`veinLines`), уровни те же.
    let veinLevels: [Level]
    let spans: [Span]
    let totalKm: Double

    struct Level {
        let minLength: Double
        let chunks: [FogTimedChunk]
    }

    /// Куски для кадра на этом масштабе.
    ///
    /// Капсула отрезка не уже 36 pt, а отрезок превью — десять-пятьдесят
    /// метров. На масштабе края это доля пикселя, и каждый пиксель коридора
    /// накрывали десятки капсул подряд: видеокарта к концу проявления тратила
    /// до 75 мс на кадр при бюджете 16,7 (замер на телефоне, 17 ноября 2026).
    /// Берётся самый грубый уровень, у которого отрезок не длиннее половины
    /// полуширины коридора на экране: прореженная линия отходит от настоящей
    /// не дальше четверти полуширины, то есть остаётся внутри коридора.
    func chunks(mapPointsPerPoint: Double, halfWidthPoints: Double) -> [FogTimedChunk] {
        let allowed = 0.5 * halfWidthPoints * mapPointsPerPoint
        return levels.last(where: { $0.minLength <= allowed })?.chunks ?? chunks
    }

    /// Куски жилки на этом масштабе — по тому же правилу, что у тумана.
    func veinChunks(mapPointsPerPoint: Double, halfWidthPoints: Double) -> [FogTimedChunk] {
        let allowed = 0.5 * halfWidthPoints * mapPointsPerPoint
        return veinLevels.last(where: { $0.minLength <= allowed })?.chunks ?? []
    }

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
        guard !ordered.isEmpty else {
            return FogTimedMesh(chunks: [], levels: [], veinLevels: [], spans: [], totalKm: 0)
        }

        let lengths = ordered.map(routeLength)
        let totalMetres = lengths.reduce(0, +)
        let floorFraction = min(minimumSpanFraction, 1 / Double(ordered.count))
        let remainingFraction = max(0, 1 - floorFraction * Double(ordered.count))
        let distanceShare = totalMetres > 0
            ? lengths.map { $0 / totalMetres }
            : Array(repeating: 1 / Double(ordered.count), count: ordered.count)
        var spans: [Span] = []
        var cursor: Double = 0
        for tripIndex in ordered.indices {
            let spanStart = cursor
            let allocation = floorFraction + remainingFraction * distanceShare[tripIndex]
            let spanEnd = tripIndex == ordered.count - 1 ? 1 : spanStart + allocation
            cursor = spanEnd
            spans.append(Span(id: ordered[tripIndex].id, date: ordered[tripIndex].startDate,
                              t0: Float(spanStart), t1: Float(spanEnd), km: lengths[tripIndex] / 1000))
        }

        let timed = ordered.indices.map { index in
            timedRuns(ordered[index], span: spans[index], metres: lengths[index])
        }
        // Туман и жилка независимы: жилке нужна сборка открытого по всей библиотеке, и
        // ждать её туману незачем.
        var levels: [Level] = []
        var veinLevels: [Level] = []
        DispatchQueue.concurrentPerform(iterations: 2) { part in
            if part == 0 {
                levels = makeLevels(lines: timed.flatMap { $0 }, device: device)
            } else {
                veinLevels = makeLevels(lines: veinLines(trips: ordered, timed: timed), device: device)
            }
        }
        return FogTimedMesh(chunks: levels.first?.chunks ?? [], levels: levels, veinLevels: veinLevels,
                            spans: spans, totalKm: totalMetres / 1000)
    }

    /// Пороги уровней в точках карты (на широте Краснодара ~9,5 точки на метр):
    /// полная детализация, затем примерно 50 м, 200 м, 850 м, 3,4 км и 14 км.
    static let levelLengths: [Double] = [0, 512, 2_048, 8_192, 32_768, 131_072]

    /// Точка линии и её время на шкале проявления.
    struct TimedPoint {
        let coordinate: CLLocationCoordinate2D
        let point: MKMapPoint
        let t: Double
    }

    /// Прогоны поездки с временем каждой точки: время — от пройденного пути, поэтому
    /// голова идёт по дороге ровно, а не скачет по редким точкам трассы. Точка, в
    /// которой поездка не сдвинулась, пропускается.
    private static func timedRuns(_ trip: FogTimelineTrip, span: Span, metres: Double) -> [[TimedPoint]] {
        guard metres > 0 else { return [] }
        let spanStart = Double(span.t0), spanEnd = Double(span.t1)
        func time(_ travelled: Double) -> Double {
            spanStart + (travelled / metres) * (spanEnd - spanStart)
        }
        var travelled: Double = 0
        var runs: [[TimedPoint]] = []
        for run in trip.runs where run.count > 1 {
            var line = [TimedPoint(coordinate: run[0], point: MKMapPoint(run[0]), t: time(travelled))]
            var previous = run[0]
            for coordinate in run.dropFirst() {
                let distance = GeometryUtils.haversineDistance(previous, coordinate)
                previous = coordinate
                guard distance > 0, distance.isFinite else { continue }
                travelled += distance
                line.append(TimedPoint(coordinate: coordinate, point: MKMapPoint(coordinate),
                                       t: time(travelled)))
            }
            if line.count > 1 { runs.append(line) }
        }
        return runs
    }

    private static func makeLevels(lines: [[TimedPoint]], device: MTLDevice) -> [Level] {
        var built = [[FogTimedChunk]](repeating: [], count: levelLengths.count)
        built.withUnsafeMutableBufferPointer { slots in
            DispatchQueue.concurrentPerform(iterations: levelLengths.count) { index in
                slots[index] = makeChunks(lines: lines, minLength: levelLengths[index], device: device)
            }
        }
        var levels: [Level] = []
        for (minLength, chunks) in zip(levelLengths, built) {
            // Уровень, который почти ничего не прорядил, — та же цена на кадр
            // и лишняя память: пропускается.
            if let previous = levels.last,
               Double(chunks.reduce(0) { $0 + $1.count }) > 0.8 * Double(previous.chunks.reduce(0) { $0 + $1.count }) {
                continue
            }
            levels.append(Level(minLength: minLength, chunks: chunks))
        }
        return levels
    }

    /// Жилка — только то, что поездка открыла ВПЕРВЫЕ, тем же «застолбить и отрезать»
    /// (`RevealBuilder`), которым собирается открытое «Атласа». Иначе шестьдесят
    /// проездов по одной улице дали бы шестьдесят ниток, разъехавшихся шумом GPS в
    /// кляксу, а законченное проявление разошлось бы с «Атласом», где улица одна.
    ///
    /// Решение «рисовать» принимает сборка «Атласа», а линия остаётся СВОЕЙ: отрезок
    /// поездки идёт в жилку, если задевает ячейку, по которой прошёл её прогон. Так
    /// у каждой точки остаётся точное время, и голова жилки не расходится с туманом.
    private static func veinLines(trips: [FogTimelineTrip], timed: [[[TimedPoint]]]) -> [[TimedPoint]] {
        var claimed: [String: Set<RevealGrid.Cell>] = [:]
        var lines: [[TimedPoint]] = []
        for (index, trip) in trips.enumerated() {
            let coords = trip.runs.flatMap { $0 }
            guard coords.count > 1 else { continue }
            let patches = RevealBuilder.patches(for: coords) { claimed[$0] ?? [] }
            var drawn = Set<PlacedCell>()
            for (key, patch) in patches {
                claimed[key, default: []].formUnion(patch.cells)
                for run in patch.runs {
                    RevealGrid.walkCells(run) { cell, point in
                        drawn.insert(PlacedCell(tile: RevealGrid.tileIndex(for: point), cell: cell))
                    }
                }
            }
            guard !drawn.isEmpty else { continue }
            for run in timed[index] {
                var line: [TimedPoint] = []
                for (a, b) in zip(run, run.dropFirst()) {
                    guard touches(a.coordinate, b.coordinate, drawn) else {
                        if line.count > 1 { lines.append(line) }
                        line = []
                        continue
                    }
                    if line.isEmpty { line.append(a) }
                    line.append(b)
                }
                if line.count > 1 { lines.append(line) }
            }
        }
        return lines
    }

    /// Ячейка с тайлом: номер ячейки по долготе считается от шага своего тайла, и без
    /// тайла две разные ячейки на стыке полос могли бы совпасть номерами.
    private struct PlacedCell: Hashable {
        let tile: RevealGrid.TileIndex
        let cell: RevealGrid.Cell
    }

    /// Задевает ли отрезок нарисованную ячейку — тем же шагом в треть ячейки, что и
    /// `RevealGrid.walkCells`, и с тем же отказом от прыжков длиннее его предела.
    private static func touches(_ a: CLLocationCoordinate2D, _ b: CLLocationCoordinate2D,
                                _ drawn: Set<PlacedCell>) -> Bool {
        let tile = RevealGrid.tileIndex(for: a)
        let span = max(abs(b.latitude - a.latitude) / RevealGrid.cellDegrees,
                       abs(b.longitude - a.longitude) / RevealGrid.lonDegrees(inTile: tile))
        guard span.isFinite, span <= RevealGrid.maxSegmentCells else { return false }
        let steps = max(1, min(4096, Int((span / RevealGrid.sampleStep).rounded(.up))))
        for step in 0...steps {
            let fraction = Double(step) / Double(steps)
            let point = CLLocationCoordinate2D(
                latitude: a.latitude + (b.latitude - a.latitude) * fraction,
                longitude: a.longitude + (b.longitude - a.longitude) * fraction)
            let here = RevealGrid.tileIndex(for: point)
            if drawn.contains(PlacedCell(tile: here, cell: RevealGrid.cell(for: point, in: here))) {
                return true
            }
        }
        return false
    }

    /// Отрезки одного уровня: точка остаётся, когда от последней оставленной
    /// пройдено не меньше `minLength` точек карты (и всегда — конец прогона).
    /// Время отрезка — от пройденного пути до его концов, тот же счёт, что у
    /// полной детализации, поэтому порог проявления на всех уровнях один.
    private static func makeChunks(lines: [[TimedPoint]], minLength: Double,
                                   device: MTLDevice) -> [FogTimedChunk] {
        var segmentsByChunk: [SIMD2<Int32>: [FogTimedSegment]] = [:]
        var boundsByChunk: [SIMD2<Int32>: MKMapRect] = [:]

        func emit(from a: MKMapPoint, to b: MKMapPoint, t0: Double, t1: Double) {
            let key = SIMD2<Int32>(
                Int32(floor((a.x + b.x) / 2 / FogMesh.chunkSize)),
                Int32(floor((a.y + b.y) / 2 / FogMesh.chunkSize)))
            let origin = MKMapPoint(x: Double(key.x) * FogMesh.chunkSize,
                                    y: Double(key.y) * FogMesh.chunkSize)
            segmentsByChunk[key, default: []].append(FogTimedSegment(
                p0: SIMD2<Float>(Float(a.x - origin.x), Float(a.y - origin.y)),
                p1: SIMD2<Float>(Float(b.x - origin.x), Float(b.y - origin.y)),
                t0: Float(t0), t1: Float(t1)))
            let box = MKMapRect(
                x: min(a.x, b.x), y: min(a.y, b.y),
                width: max(abs(a.x - b.x), 1), height: max(abs(a.y - b.y), 1))
            boundsByChunk[key] = boundsByChunk[key].map { $0.union(box) } ?? box
        }

        for line in lines where line.count > 1 {
            var kept = line[0]
            for index in line.indices.dropFirst() {
                let next = line[index]
                let isLast = index == line.count - 1
                guard isLast || hypot(next.point.x - kept.point.x, next.point.y - kept.point.y) >= minLength
                else { continue }
                emit(from: kept.point, to: next.point, t0: kept.t, t1: next.t)
                kept = next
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
        return chunks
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
