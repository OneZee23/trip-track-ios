import Foundation

/// Часы проявления: где линия и как светится её голова в каждый момент. Один счёт на
/// экран и на ролик (`AtlasTimelapseExporter`): разойдись они, видео показало бы не то,
/// что человек видел на экране.
struct TimelapseClock {
    let playbackStart: Float
    let playbackEnd: Float
    let duration: TimeInterval
    let reduceMotion: Bool

    /// Вспышка короче секунды: дольше она спорит с законченной картой, ради которой всё
    /// и смотрели.
    static let flashDuration: TimeInterval = 0.9
    static let flashPeak: Float = 0.5

    var totalDuration: TimeInterval { duration + (reduceMotion ? 0 : Self.flashDuration) }

    /// Порог в момент `elapsed`: плавный разгон и торможение, без анимаций — ровно.
    func cutoff(at elapsed: TimeInterval) -> Float {
        let progress = min(1, max(0, elapsed) / duration)
        let eased = reduceMotion ? progress : progress * progress * (3 - 2 * progress)
        return playbackStart + Float(eased) * (playbackEnd - playbackStart)
    }

    /// Сила вспышки в момент `elapsed`: ноль, пока линия рисуется, и без анимаций.
    func flash(at elapsed: TimeInterval) -> Float {
        guard !reduceMotion, elapsed > duration else { return 0 }
        return Self.flashEnvelope(Float((min(elapsed, totalDuration) - duration) / Self.flashDuration))
    }

    func frame(at elapsed: TimeInterval) -> FogTimeline {
        timeline(cutoff: cutoff(at: elapsed), flash: flash(at: elapsed))
    }

    /// Свечение по уже известным порогу и вспышке. Экран зовёт его напрямую: порог там
    /// ставит ещё и палец, а пауза гасит вспышку.
    func timeline(cutoff: Float, flash: Float) -> FogTimeline {
        let range = playbackEnd - playbackStart
        if flash > 0 {
            // Вспышка накрывает весь проигранный отрезок, и только его: у «Всего атласа»
            // поездки до этой остаются ровными.
            return FogTimeline(cutoff: cutoff, glowWindow: max(1e-6, range * 0.9999),
                               glowGain: flash, glowFloor: 1)
        }
        // Голова: десятая часть отрезка (у одной поездки он узкий, и общее окно накрыло
        // бы её целиком); сила гаснет в последние 8 %, чтобы законченная карта стояла
        // без фитиля.
        let drawn = (cutoff - playbackStart) / max(range, 1e-6)
        let gain: Float = drawn > 0 ? 0.6 * min(1, max(0, (1 - drawn) / 0.08)) : 0
        return FogTimeline(cutoff: cutoff, glowWindow: max(0.0015, 0.1 * range), glowGain: gain)
    }

    /// Быстрый подъём за четверть вспышки и медленный спад: рисунок вспыхивает и
    /// остывает, а не мигает.
    static func flashEnvelope(_ phase: Float) -> Float {
        let p = min(max(phase, 0), 1)
        let rise: Float = 0.25
        let shape = p < rise ? p / rise : pow(1 - (p - rise) / (1 - rise), 2)
        return flashPeak * shape
    }

    /// Обратная к `3x² − 2x³` на 0…1: из доли рисунка — доля времени.
    static func inverseSmoothstep(_ value: Double) -> Double {
        let y = min(1, max(0, value))
        return 0.5 - sin(asin(1 - 2 * y) / 3)
    }
}
