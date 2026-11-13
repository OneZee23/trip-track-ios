import simd

struct FogTimedSegment {
    var p0: SIMD2<Float>
    var p1: SIMD2<Float>
    var t0: Float
    var t1: Float
}
