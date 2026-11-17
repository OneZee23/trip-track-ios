struct FogTimeline {
    var cutoff: Float
    var glowWindow: Float
    var glowGain: Float
    /// Нижняя граница свечения внутри окна: 0 — фитиль гаснет к хвосту, 1 — окно
    /// светится ровно целиком (вспышка законченного рисунка). Совпадает по месту
    /// с четвёртым `float` в `FogTimeline` шейдера.
    var glowFloor: Float = 0

    init(cutoff: Float, glowWindow: Float = 0.035, glowGain: Float = 0, glowFloor: Float = 0) {
        self.cutoff = min(max(cutoff, 0), 1)
        self.glowWindow = max(0, glowWindow)
        self.glowGain = max(0, glowGain)
        self.glowFloor = min(max(glowFloor, 0), 1)
    }
}
