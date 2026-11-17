import MapKit
import Metal
import UIKit
import simd
import SwiftUI

/// Всё, что нужно знать, чтобы нарисовать ОДИН кадр тумана, — и ничего сверх
/// того.
///
/// Тип существует ради единственного правила: картинка на экране и картинка
/// постера обязаны получиться ОДНОЙ. Пока кадр собирался прямо в `draw(_:)`,
/// офскрину пришлось бы повторить пять формул подряд — матрицу, метры на
/// точку, полуширину ореола, перо и уровень детали, — и разойтись они могли
/// бы молча, как разошлись когда-то два счёта открытых километров. Здесь
/// зовущие приносят разные матрицы и получают одни и те же правила.
struct FogFrameParams {
    /// Матрица «смещение в точках карты → точки экрана».
    let frame: VeilFrame
    /// Прямоугольник карты, который рисуем: от его угла отсчитываются
    /// смещения кусков.
    let visible: MKMapRect
    /// Размер кадра в ТОЧКАХ. В них же считаются ширины коридора, поэтому
    /// это не пиксели.
    let viewportPoints: CGSize
    /// Размер цели в ПИКСЕЛЯХ — по нему заводится текстура покрытия. Сам
    /// энкодер его не читает: текстуру приносит зовущий (экранная вуаль её
    /// кэширует, офскрин создаёт на кадр), а число живёт здесь, чтобы обе
    /// стороны считали его одинаково.
    let drawableSize: CGSize
    /// Полуширина коридора в точках экрана — `FogVeilRenderer.haloHalfWidth`,
    /// делённая на метры в точке.
    let halfWidthPoints: Double
    /// Перо — `FogMetalVeil.featherRatio` от полуширины.
    let featherPoints: Double
    let lod: RevealedLayer.LOD
    let palette: FogVeilPainter.Palette
    /// Окно под подписью Apple. `nil` — выреза нет, и композит выходит байт в
    /// байт таким же, каким был до 0.8.0: у светлой темы окна не бывает вовсе
    /// (`AttributionCarve.carves(palette:)`), а решает это ХОСТ, как и у
    /// растровой вуали.
    let carve: FogCarveWindow?
    /// Прорезь у машины на живой записи. `nil` у всех, кроме экрана записи, —
    /// и у постера тоже: дыра в тумане это состояние одной секунды, а не то,
    /// чем делятся.
    let reveal: FogRevealCircle?
    /// Сетка «Клеток». `nil` — стиль не выбран или клетка на экране слишком
    /// мелкая, и кадр выходит байт в байт эталонным «Туманом».
    var grid: FogCellGrid? = nil
}

/// Два прохода Metal-тумана: покрытие открытого и композит мглы.
///
/// Здесь и только здесь живёт математика эталонной картинки 0.8.0 (спека
/// §3). Экранная вуаль и офскрин зовут ОДИН `encode` — иначе постер начал бы
/// показывать не то, что человек видел на экране, и заметить это было бы
/// нечем.
final class FogFrameEncoder {

    /// Совпадать с `FogUniforms` в шейдере байт в байт.
    private struct Uniforms {
        var m: SIMD4<Float>
        var translation: SIMD2<Float>
        var viewport: SIMD2<Float>
        var halfWidth: Float
        var feather: Float
    }

    /// Совпадать с `FogCarve` в шейдере байт в байт: `float4` выравнивается
    /// на шестнадцать, три хвостовых `float` ложатся за ним подряд.
    private struct Carve {
        /// Коробка окна в точках вида: x, y, ширина, высота.
        var rect: SIMD4<Float>
        var corner: Float
        var feather: Float
        var floor: Float
        /// Ноль — окна нет; шейдер тогда не трогает альфу вовсе.
        var enabled: Float
    }

    /// Совпадать с `FogReveal` в шейдере байт в байт: две `float` за `float2`,
    /// выравнивание восемь.
    private struct Reveal {
        var centre: SIMD2<Float>
        /// Ноль — прорези нет; шейдер тогда не трогает альфу вовсе.
        var radius: Float
        var solid: Float
    }

    /// Совпадать с `FogGrid` в шейдере байт в байт.
    private struct Grid {
        /// Прямая матрица «смещение в точках карты → точки экрана» — ТА ЖЕ,
        /// что у прохода покрытия. Разойдись они, клетки поехали бы от
        /// коридора, который сами и показывают.
        var m: SIMD4<Float>
        /// Обратная ей.
        var inv: SIMD4<Float>
        var origin: SIMD2<Float>
        var cellOrigin: SIMD2<Float>
        /// Ноль — сетки нет; композит тогда берёт покрытие как есть.
        var side: Float
    }

    /// Совпадать с `FogComposite` в шейдере байт в байт.
    private struct Composite {
        var colour: SIMD4<Float>
        var alpha: Float
        /// Размер вида в ТОЧКАХ — в них же заданы и коробка окна, и середина
        /// прорези, а шейдеру нечем перевести свои `uv` в точки без этого
        /// числа.
        var viewport: SIMD2<Float>
        var carve: Carve
        var reveal: Reveal
        var grid: Grid
    }

    /// Совпадать с `FogTimedUniforms` в шейдере байт в байт. В Metal вложенная
    /// `FogUniforms` занимает 48 байт (её размер добит до выравнивания `float4`),
    /// а Swift кладёт следующее поле сразу за 40 байтами её полей. Без `pad`
    /// шейдер читал бы порог времени на восемь байт дальше, чем его записали.
    private struct TimedUniforms {
        var base: Uniforms
        var pad = SIMD2<Float>.zero
        var timeline: FogTimeline
    }

    /// Совпадать с `FogGlowUniforms` в шейдере байт в байт, по той же причине с `pad`.
    private struct GlowUniforms {
        var base: Uniforms
        var pad = SIMD2<Float>.zero
        var timeline: FogTimeline
        var colour: SIMD4<Float>
    }

    private let coveragePipeline: MTLRenderPipelineState
    private let compositePipeline: MTLRenderPipelineState
    private let device: MTLDevice
    private let library: MTLLibrary
    /// Конвейеры проявления собираются при первом кадре проявления, а не в `init`:
    /// обычный «Атлас» открывается чаще, чем проигрывается, и платить за чужие три
    /// конвейера на каждом открытии ему незачем. Энкодер, как и прежде, рисует с
    /// одного потока за раз.
    private lazy var timedPipelines: TimedPipelines? = Self.makeTimedPipelines(
        device: device, library: library)

    private struct TimedPipelines {
        let coverage: MTLRenderPipelineState
        let glowCoverage: MTLRenderPipelineState
        let glowComposite: MTLRenderPipelineState
        let veinCoverage: MTLRenderPipelineState
        let veinComposite: MTLRenderPipelineState
    }
    /// Покрытие свечения головы таймлапса: заводится лениво под размер кадра.
    private var glowTexture: MTLTexture?
    /// Покрытие жилки: r — сердцевина, g — обводка, b — ореол. Лениво, как у свечения.
    private var veinTexture: MTLTexture?

    /// Совпадать с `FogVeinWidths` в шейдере байт в байт.
    private struct VeinWidths {
        var core: Float
        var casing: Float
        var halo: Float
        var aa: Float
    }

    /// Совпадать с `FogVeinComposite` в шейдере байт в байт.
    private struct VeinComposite {
        var core: SIMD4<Float>
        var casing: SIMD4<Float>
        var halo: SIMD4<Float>
    }

    /// Совпадать с `FogGlowComposite` в шейдере байт в байт.
    private struct GlowComposite {
        var colour: SIMD4<Float>
        var params: SIMD4<Float>
    }

    /// `nil` — шейдеры не собрались: зовущий остаётся на растровой вуали.
    init?(device: MTLDevice) {
        guard let library = device.makeDefaultLibrary() else { return nil }
        self.device = device
        self.library = library

        let coverage = MTLRenderPipelineDescriptor()
        coverage.vertexFunction = library.makeFunction(name: "fog_coverage_vertex")
        coverage.fragmentFunction = library.makeFunction(name: "fog_coverage_fragment")
        coverage.colorAttachments[0].pixelFormat = Self.coverageFormat
        // Перекрытие берёт БОЛЬШЕЕ, а не складывает: сложение давало бы на
        // каждом стыке двух отрезков светлую бусину, а на повороте — кольцо.
        coverage.colorAttachments[0].isBlendingEnabled = true
        coverage.colorAttachments[0].rgbBlendOperation = .max
        coverage.colorAttachments[0].alphaBlendOperation = .max
        coverage.colorAttachments[0].sourceRGBBlendFactor = .one
        coverage.colorAttachments[0].destinationRGBBlendFactor = .one
        coverage.colorAttachments[0].sourceAlphaBlendFactor = .one
        coverage.colorAttachments[0].destinationAlphaBlendFactor = .one

        let composite = MTLRenderPipelineDescriptor()
        composite.vertexFunction = library.makeFunction(name: "fog_composite_vertex")
        composite.fragmentFunction = library.makeFunction(name: "fog_composite_fragment")
        composite.colorAttachments[0].pixelFormat = Self.targetFormat

        guard let first = try? device.makeRenderPipelineState(descriptor: coverage),
              let second = try? device.makeRenderPipelineState(descriptor: composite)
        else { return nil }
        coveragePipeline = first
        compositePipeline = second
    }

    private static func makeTimedPipelines(device: MTLDevice, library: MTLLibrary) -> TimedPipelines? {
        let timedCoverage = MTLRenderPipelineDescriptor()
        timedCoverage.vertexFunction = library.makeFunction(name: "fog_coverage_vertex_timed")
        timedCoverage.fragmentFunction = library.makeFunction(name: "fog_coverage_fragment")
        timedCoverage.colorAttachments[0].pixelFormat = Self.coverageFormat
        timedCoverage.colorAttachments[0].isBlendingEnabled = true
        timedCoverage.colorAttachments[0].rgbBlendOperation = .max
        timedCoverage.colorAttachments[0].alphaBlendOperation = .max
        timedCoverage.colorAttachments[0].sourceRGBBlendFactor = .one
        timedCoverage.colorAttachments[0].destinationRGBBlendFactor = .one
        timedCoverage.colorAttachments[0].sourceAlphaBlendFactor = .one
        timedCoverage.colorAttachments[0].destinationAlphaBlendFactor = .one

        let glowCoverage = MTLRenderPipelineDescriptor()
        glowCoverage.vertexFunction = library.makeFunction(name: "fog_glow_vertex")
        glowCoverage.fragmentFunction = library.makeFunction(name: "fog_glow_coverage_fragment")
        glowCoverage.colorAttachments[0].pixelFormat = Self.coverageFormat
        glowCoverage.colorAttachments[0].isBlendingEnabled = true
        glowCoverage.colorAttachments[0].rgbBlendOperation = .max
        glowCoverage.colorAttachments[0].alphaBlendOperation = .max
        glowCoverage.colorAttachments[0].sourceRGBBlendFactor = .one
        glowCoverage.colorAttachments[0].destinationRGBBlendFactor = .one
        glowCoverage.colorAttachments[0].sourceAlphaBlendFactor = .one
        glowCoverage.colorAttachments[0].destinationAlphaBlendFactor = .one

        let glowComposite = MTLRenderPipelineDescriptor()
        glowComposite.vertexFunction = library.makeFunction(name: "fog_composite_vertex")
        glowComposite.fragmentFunction = library.makeFunction(name: "fog_glow_composite_fragment")
        glowComposite.colorAttachments[0].pixelFormat = Self.targetFormat
        glowComposite.colorAttachments[0].isBlendingEnabled = true
        glowComposite.colorAttachments[0].rgbBlendOperation = .add
        glowComposite.colorAttachments[0].alphaBlendOperation = .add
        glowComposite.colorAttachments[0].sourceRGBBlendFactor = .one
        glowComposite.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        glowComposite.colorAttachments[0].sourceAlphaBlendFactor = .one
        glowComposite.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha

        // Жилка рисуется тем же отрезком до порога, что и туман, — своим фрагментом в
        // своё покрытие из трёх полос.
        let veinCoverage = MTLRenderPipelineDescriptor()
        veinCoverage.vertexFunction = library.makeFunction(name: "fog_coverage_vertex_timed")
        veinCoverage.fragmentFunction = library.makeFunction(name: "fog_vein_coverage_fragment")
        veinCoverage.colorAttachments[0].pixelFormat = Self.veinFormat
        veinCoverage.colorAttachments[0].isBlendingEnabled = true
        veinCoverage.colorAttachments[0].rgbBlendOperation = .max
        veinCoverage.colorAttachments[0].alphaBlendOperation = .max
        veinCoverage.colorAttachments[0].sourceRGBBlendFactor = .one
        veinCoverage.colorAttachments[0].destinationRGBBlendFactor = .one
        veinCoverage.colorAttachments[0].sourceAlphaBlendFactor = .one
        veinCoverage.colorAttachments[0].destinationAlphaBlendFactor = .one

        let veinComposite = MTLRenderPipelineDescriptor()
        veinComposite.vertexFunction = library.makeFunction(name: "fog_composite_vertex")
        veinComposite.fragmentFunction = library.makeFunction(name: "fog_vein_composite_fragment")
        veinComposite.colorAttachments[0].pixelFormat = Self.targetFormat
        veinComposite.colorAttachments[0].isBlendingEnabled = true
        veinComposite.colorAttachments[0].rgbBlendOperation = .add
        veinComposite.colorAttachments[0].alphaBlendOperation = .add
        veinComposite.colorAttachments[0].sourceRGBBlendFactor = .one
        veinComposite.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
        veinComposite.colorAttachments[0].sourceAlphaBlendFactor = .one
        veinComposite.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha

        guard let coverage = try? device.makeRenderPipelineState(descriptor: timedCoverage),
              let glow = try? device.makeRenderPipelineState(descriptor: glowCoverage),
              let composite = try? device.makeRenderPipelineState(descriptor: glowComposite),
              let vein = try? device.makeRenderPipelineState(descriptor: veinCoverage),
              let veinOver = try? device.makeRenderPipelineState(descriptor: veinComposite)
        else { return nil }
        return TimedPipelines(coverage: coverage, glowCoverage: glow, glowComposite: composite,
                              veinCoverage: vein, veinComposite: veinOver)
    }

    /// Однобайтовое покрытие и четырёхбайтовая цель. Форматы перечислены
    /// здесь, потому что их обязаны совпасть трое: пайплайн, текстура
    /// экранной вуали и текстура офскрина.
    static let coverageFormat: MTLPixelFormat = .r8Unorm
    static let targetFormat: MTLPixelFormat = .bgra8Unorm
    /// Три полосы жилки в одном покрытии; четвёртый канал не пишется.
    static let veinFormat: MTLPixelFormat = .rgba8Unorm

    /// Текстура покрытия. Заводит её зовущий, а описание лежит тут: экран
    /// кэширует свою между кадрами, офскрин создаёт на кадр, но описание у
    /// них обязано быть одно.
    static func makeCoverageTexture(device: MTLDevice, width: Int, height: Int) -> MTLTexture? {
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: coverageFormat, width: max(1, width), height: max(1, height),
            mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .private
        return device.makeTexture(descriptor: descriptor)
    }

    /// Кадр целиком: коридоры в покрытие, мгла поверх карты в цель.
    func encode(mesh: FogMesh, params: FogFrameParams, coverage: MTLTexture,
                target: MTLRenderPassDescriptor, into buffer: MTLCommandBuffer) {
        encodeCoverage(mesh: mesh, params: params, coverage: coverage, into: buffer)
        encodeComposite(params: params, coverage: coverage, target: target, into: buffer)
    }

    /// Кадр проявления: туман до порога времени, жилка поверх него и свечение головы.
    /// `vein: false` — только туман; так его сверяют с кадром обычного «Атласа» байт в
    /// байт, у которого жилка живёт отдельным слоем (`FogVeilVein`).
    func encodeTimed(mesh: FogTimedMesh, timeline: FogTimeline, params: FogFrameParams,
                     coverage: MTLTexture, target: MTLRenderPassDescriptor,
                     into buffer: MTLCommandBuffer, vein: Bool = true) {
        encodeTimedCoverage(mesh: mesh, timeline: timeline, params: params,
                            coverage: coverage, into: buffer)
        encodeComposite(params: params, coverage: coverage, target: target, into: buffer)
        if vein, timeline.cutoff > 0 {
            encodeVein(mesh: mesh, timeline: timeline, params: params,
                       size: (coverage.width, coverage.height), target: target, into: buffer)
        }
        guard timeline.glowGain > 0, timeline.glowWindow > 0,
              let pipelines = timedPipelines,
              let glow = glowTexture(width: coverage.width, height: coverage.height) else { return }
        let glowPass = MTLRenderPassDescriptor()
        glowPass.colorAttachments[0].texture = glow
        glowPass.colorAttachments[0].loadAction = .clear
        glowPass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        glowPass.colorAttachments[0].storeAction = .store
        encodeGlow(mesh: mesh, timeline: timeline, params: params,
                   target: glowPass, pipeline: pipelines.glowCoverage, into: buffer)

        let over = MTLRenderPassDescriptor()
        over.colorAttachments[0].texture = target.colorAttachments[0].texture
        over.colorAttachments[0].loadAction = .load
        over.colorAttachments[0].storeAction = .store
        guard over.colorAttachments[0].texture != nil,
              let encoder = buffer.makeRenderCommandEncoder(descriptor: over) else { return }
        encoder.setRenderPipelineState(pipelines.glowComposite)
        encoder.setFragmentTexture(glow, index: 0)
        var composite = GlowComposite(colour: Self.accentColour(),
                                      params: SIMD4<Float>(timeline.glowGain, 0, 0, 0))
        encoder.setFragmentBytes(&composite, length: MemoryLayout<GlowComposite>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
    }

    private func glowTexture(width: Int, height: Int) -> MTLTexture? {
        if let texture = glowTexture, texture.width == width, texture.height == height { return texture }
        glowTexture = Self.makeCoverageTexture(device: device, width: width, height: height)
        return glowTexture
    }

    private func veinTexture(width: Int, height: Int) -> MTLTexture? {
        if let texture = veinTexture, texture.width == width, texture.height == height { return texture }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: Self.veinFormat, width: max(1, width), height: max(1, height),
            mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .private
        veinTexture = device.makeTexture(descriptor: descriptor)
        return veinTexture
    }

    /// Отдать покрытия свечения и жилки — по нехватке памяти. Следующий кадр проявления
    /// заведёт их заново.
    func releaseScratchTextures() {
        glowTexture = nil
        veinTexture = nil
    }

    /// Жилка до порога: те же ширины, цвета и порядок проходов, что у `FogVeilVein` на
    /// «Атласе», поэтому законченное проявление и сам «Атлас» показывают одну картинку.
    private func encodeVein(mesh: FogTimedMesh, timeline: FogTimeline, params: FogFrameParams,
                            size: (width: Int, height: Int), target: MTLRenderPassDescriptor,
                            into buffer: MTLCommandBuffer) {
        guard params.viewportPoints.width > 0, params.visible.width > 0,
              let pipelines = timedPipelines,
              let texture = veinTexture(width: size.width, height: size.height),
              let output = target.colorAttachments[0].texture else { return }
        let colors = RouteVeinRenderer.resolvedColors(palette: params.palette)
        let coreWidth = Double(RouteVeinRenderer.width(for: params.lod))
        let casingWidth = colors.networkCasing == nil
            ? 0 : coreWidth + Double(RouteVeinRenderer.casingExtra)
        // Ореол не шире коридора × 1.2 — то же правило, что у `FogVeilVein`.
        let haloWidth = RouteVeinRenderer.halo(for: params.lod)
            .map { min(Double($0.width), params.halfWidthPoints * 2 * 1.2) } ?? 0
        var widths = VeinWidths(
            core: Float(coreWidth / 2), casing: Float(casingWidth / 2), halo: Float(haloWidth / 2),
            aa: Float(params.viewportPoints.width / max(1, CGFloat(size.width))))
        let reach = Double(max(widths.core, widths.casing, widths.halo) + widths.aa)

        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.colorAttachments[0].storeAction = .store
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        encoder.setRenderPipelineState(pipelines.veinCoverage)
        let frame = params.frame
        let rect = params.visible
        let viewport = SIMD2<Float>(Float(params.viewportPoints.width),
                                    Float(params.viewportPoints.height))
        let m = SIMD4<Float>(Float(frame.a), Float(frame.b), Float(frame.c), Float(frame.d))
        let mapPointsPerPoint = rect.width / Double(params.viewportPoints.width)
        let needed = rect.insetBy(dx: -reach * mapPointsPerPoint, dy: -reach * mapPointsPerPoint)
        // Уровень меша — по ширине самой жилки, а не коридора: вершина не реже, чем раз
        // в её полуширину. Излома на линии в три точки при этом не видно, а капсула
        // отрезка не длиннее трёх его собственных длин — мельче рубить значит снова
        // перерисовывать одно место десятки раз за кадр (находка 1 QA 16 ноября).
        let chunks = mesh.veinChunks(mapPointsPerPoint: mapPointsPerPoint, halfWidthPoints: 2 * reach)
        for chunk in chunks where chunk.rect.intersects(needed) {
            let dx = chunk.origin.x - rect.minX
            let dy = chunk.origin.y - rect.minY
            let base = Uniforms(
                m: m,
                translation: SIMD2<Float>(
                    Float(Double(frame.origin.x) + Double(frame.a) * dx + Double(frame.c) * dy),
                    Float(Double(frame.origin.y) + Double(frame.b) * dx + Double(frame.d) * dy)),
                viewport: viewport,
                halfWidth: Float(reach),
                feather: 0)
            var uniforms = TimedUniforms(base: base, timeline: timeline)
            encoder.setVertexBuffer(chunk.buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<TimedUniforms>.stride, index: 1)
            encoder.setFragmentBytes(&widths, length: MemoryLayout<VeinWidths>.stride, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4,
                                   instanceCount: chunk.count)
        }
        encoder.endEncoding()

        let over = MTLRenderPassDescriptor()
        over.colorAttachments[0].texture = output
        over.colorAttachments[0].loadAction = .load
        over.colorAttachments[0].storeAction = .store
        guard let compositeEncoder = buffer.makeRenderCommandEncoder(descriptor: over) else { return }
        compositeEncoder.setRenderPipelineState(pipelines.veinComposite)
        compositeEncoder.setFragmentTexture(texture, index: 0)
        var composite = VeinComposite(
            core: Self.rgba(colors.network, alpha: 0.9),
            casing: Self.rgba(colors.networkCasing ?? .clear, alpha: nil),
            halo: Self.rgba(colors.network,
                            alpha: RouteVeinRenderer.halo(for: params.lod).map { Float($0.alpha) } ?? 0))
        compositeEncoder.setFragmentBytes(&composite, length: MemoryLayout<VeinComposite>.stride, index: 0)
        compositeEncoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        compositeEncoder.endEncoding()
    }

    /// Цвет без премультипликации; `alpha: nil` — альфа самого цвета.
    private static func rgba(_ color: UIColor, alpha: Float?) -> SIMD4<Float> {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, own: CGFloat = 0
        _ = color.getRed(&red, green: &green, blue: &blue, alpha: &own)
        return SIMD4<Float>(Float(red), Float(green), Float(blue), alpha ?? Float(own))
    }

    /// Терракота действия — цвет фитиля, который съедает туман.
    private static func accentColour() -> SIMD4<Float> {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        _ = UIColor(AppTheme.accent).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return SIMD4<Float>(Float(red), Float(green), Float(blue), 1)
    }

    private func encodeTimedCoverage(mesh: FogTimedMesh, timeline: FogTimeline,
                                     params: FogFrameParams, coverage: MTLTexture,
                                     into buffer: MTLCommandBuffer) {
        guard let pipeline = timedPipelines?.coverage else { return }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = coverage
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.colorAttachments[0].storeAction = .store
        guard params.viewportPoints.width > 0, params.visible.width > 0,
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        encoder.setRenderPipelineState(pipeline)

        let frame = params.frame
        let rect = params.visible
        let viewport = SIMD2<Float>(Float(params.viewportPoints.width),
                                    Float(params.viewportPoints.height))
        let m = SIMD4<Float>(Float(frame.a), Float(frame.b), Float(frame.c), Float(frame.d))
        let mapPointsPerPoint = rect.width / Double(params.viewportPoints.width)
        let pad = (params.halfWidthPoints + params.featherPoints) * mapPointsPerPoint
        let needed = rect.insetBy(dx: -pad, dy: -pad)
        let chunks = mesh.chunks(mapPointsPerPoint: mapPointsPerPoint,
                                 halfWidthPoints: Double(params.halfWidthPoints))

        for chunk in chunks where chunk.rect.intersects(needed) {
            let dx = chunk.origin.x - rect.minX
            let dy = chunk.origin.y - rect.minY
            var base = Uniforms(
                m: m,
                translation: SIMD2<Float>(
                    Float(Double(frame.origin.x) + Double(frame.a) * dx + Double(frame.c) * dy),
                    Float(Double(frame.origin.y) + Double(frame.b) * dx + Double(frame.d) * dy)),
                viewport: viewport,
                halfWidth: Float(params.halfWidthPoints),
                feather: Float(params.featherPoints))
            var uniforms = TimedUniforms(base: base, timeline: timeline)
            assert(MemoryLayout<TimedUniforms>.offset(of: \TimedUniforms.timeline) == 48)
            encoder.setVertexBuffer(chunk.buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<TimedUniforms>.stride, index: 1)
            encoder.setFragmentBytes(&base, length: MemoryLayout<Uniforms>.stride, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4,
                                   instanceCount: chunk.count)
        }
        encoder.endEncoding()
    }

    private func encodeGlow(mesh: FogTimedMesh, timeline: FogTimeline,
                            params: FogFrameParams, target: MTLRenderPassDescriptor,
                            pipeline: MTLRenderPipelineState, into buffer: MTLCommandBuffer) {
        guard params.viewportPoints.width > 0, params.visible.width > 0,
              let encoder = buffer.makeRenderCommandEncoder(descriptor: target) else { return }
        encoder.setRenderPipelineState(pipeline)
        let frame = params.frame
        let rect = params.visible
        let viewport = SIMD2<Float>(Float(params.viewportPoints.width),
                                    Float(params.viewportPoints.height))
        let m = SIMD4<Float>(Float(frame.a), Float(frame.b), Float(frame.c), Float(frame.d))
        let mapPointsPerPoint = rect.width / Double(params.viewportPoints.width)
        // Свечение не шире, чем у коридора на его экранном полу. На улице коридор держит
        // пятьдесят метров, то есть сотню точек, и голова шириной с него читалась
        // размытым пятном, а не огнём фитиля (находка 16 QA 16 ноября).
        let glowHalfWidth = min(params.halfWidthPoints, FogVeilRenderer.haloHalfWidthPoints)
        let glowFeather = params.featherPoints * glowHalfWidth / max(params.halfWidthPoints, 1e-3)
        let pad = (glowHalfWidth * 1.3 + glowFeather) * mapPointsPerPoint
        let needed = rect.insetBy(dx: -pad, dy: -pad)
        let colour = Self.accentColour()
        let chunks = mesh.chunks(mapPointsPerPoint: mapPointsPerPoint,
                                 halfWidthPoints: Double(params.halfWidthPoints))

        for chunk in chunks where chunk.rect.intersects(needed) {
            let dx = chunk.origin.x - rect.minX
            let dy = chunk.origin.y - rect.minY
            var base = Uniforms(
                m: m,
                translation: SIMD2<Float>(
                    Float(Double(frame.origin.x) + Double(frame.a) * dx + Double(frame.c) * dy),
                    Float(Double(frame.origin.y) + Double(frame.b) * dx + Double(frame.d) * dy)),
                viewport: viewport,
                halfWidth: Float(glowHalfWidth),
                feather: Float(glowFeather))
            var uniforms = GlowUniforms(base: base, timeline: timeline, colour: colour)
            encoder.setVertexBuffer(chunk.buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<GlowUniforms>.stride, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<GlowUniforms>.stride, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4,
                                   instanceCount: chunk.count)
        }
        encoder.endEncoding()
    }

    private func encodeCoverage(mesh: FogMesh, params: FogFrameParams,
                                coverage: MTLTexture, into buffer: MTLCommandBuffer) {
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = coverage
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        pass.colorAttachments[0].storeAction = .store
        guard params.viewportPoints.width > 0, params.visible.width > 0,
              let encoder = buffer.makeRenderCommandEncoder(descriptor: pass) else { return }
        encoder.setRenderPipelineState(coveragePipeline)

        let frame = params.frame
        let rect = params.visible
        let viewport = SIMD2<Float>(Float(params.viewportPoints.width),
                                    Float(params.viewportPoints.height))
        let m = SIMD4<Float>(Float(frame.a), Float(frame.b), Float(frame.c), Float(frame.d))

        // Отсечение с запасом на коридор: кусок, чьи отрезки лежат за краем
        // кадра, всё равно красит его своим ореолом.
        let mapPointsPerPoint = rect.width / Double(params.viewportPoints.width)
        let pad = (params.halfWidthPoints + params.featherPoints) * mapPointsPerPoint
        let needed = rect.insetBy(dx: -pad, dy: -pad)

        for chunk in mesh.chunks[params.lod] ?? [] where chunk.rect.intersects(needed) {
            // Сдвиг куска считается в DOUBLE и только потом опускается до
            // float: в этом и весь смысл отдельного угла у каждого куска.
            let dx = chunk.origin.x - rect.minX
            let dy = chunk.origin.y - rect.minY
            var uniforms = Uniforms(
                m: m,
                translation: SIMD2<Float>(
                    Float(Double(frame.origin.x) + Double(frame.a) * dx + Double(frame.c) * dy),
                    Float(Double(frame.origin.y) + Double(frame.b) * dx + Double(frame.d) * dy)),
                viewport: viewport,
                halfWidth: Float(params.halfWidthPoints),
                feather: Float(params.featherPoints))
            encoder.setVertexBuffer(chunk.buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 0)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4,
                                   instanceCount: chunk.count)
        }
        encoder.endEncoding()
    }

    private func encodeComposite(params: FogFrameParams, coverage: MTLTexture,
                                 target: MTLRenderPassDescriptor, into buffer: MTLCommandBuffer) {
        guard let encoder = buffer.makeRenderCommandEncoder(descriptor: target) else { return }
        encoder.setRenderPipelineState(compositePipeline)
        encoder.setFragmentTexture(coverage, index: 0)
        var composite = Self.composite(params: params)
        encoder.setFragmentBytes(&composite, length: MemoryLayout<Composite>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
    }

    /// Цвет и сила мглы — из палитры кисти, чтобы метал шёл за темой так же,
    /// как растровая вуаль. Плюс окно под подписью, если его дал хост.
    private static func composite(params: FogFrameParams) -> Composite {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        _ = params.palette.top.getRed(&r, green: &g, blue: &b, alpha: &a)
        return Composite(colour: SIMD4<Float>(Float(r), Float(g), Float(b), 1),
                         alpha: Float(params.palette.alpha),
                         viewport: SIMD2<Float>(Float(params.viewportPoints.width),
                                                Float(params.viewportPoints.height)),
                         carve: carve(params.carve),
                         reveal: reveal(params.reveal),
                         grid: grid(params))
    }

    /// Сетка «Клеток» в тех же числах, что у прохода покрытия.
    ///
    /// Матрица берётся из `params.frame` — ОДИН источник на оба прохода;
    /// вырожденную (нулевой определитель) сетка не переживёт, и в таком кадре
    /// она молча выключается, а не делит на ноль.
    private static func grid(_ params: FogFrameParams) -> Grid {
        let empty = Grid(m: .zero, inv: .zero, origin: .zero, cellOrigin: .zero, side: 0)
        guard let cell = params.grid, cell.sideMapPoints > 0 else { return empty }
        let f = params.frame
        let det = f.a * f.d - f.c * f.b
        guard det != 0, det.isFinite else { return empty }
        return Grid(
            m: SIMD4<Float>(Float(f.a), Float(f.b), Float(f.c), Float(f.d)),
            inv: SIMD4<Float>(Float(f.d / det), Float(-f.b / det),
                              Float(-f.c / det), Float(f.a / det)),
            origin: SIMD2<Float>(Float(f.origin.x), Float(f.origin.y)),
            cellOrigin: SIMD2<Float>(Float(cell.originOffset.x), Float(cell.originOffset.y)),
            side: Float(cell.sideMapPoints))
    }

    /// Прорези нет — в буфер уезжает нулевой радиус, и композит остаётся тем
    /// же, каким был до неё: множителя альфы не появляется.
    private static func reveal(_ circle: FogRevealCircle?) -> Reveal {
        guard let circle, circle.radius > 0 else {
            return Reveal(centre: .zero, radius: 0, solid: 0)
        }
        return Reveal(
            centre: SIMD2<Float>(Float(circle.centre.x), Float(circle.centre.y)),
            radius: Float(circle.radius),
            solid: Float(circle.solid))
    }

    /// Окна нет — в буфер уезжают нули с погашенным `enabled`, и композит
    /// остаётся тем же, каким был до выреза: множителя альфы не появляется.
    private static func carve(_ window: FogCarveWindow?) -> Carve {
        guard let window else {
            return Carve(rect: .zero, corner: 0, feather: 0, floor: 1, enabled: 0)
        }
        return Carve(
            rect: SIMD4<Float>(Float(window.rect.minX), Float(window.rect.minY),
                               Float(window.rect.width), Float(window.rect.height)),
            corner: Float(window.corner),
            feather: Float(window.feather),
            floor: Float(window.floor),
            enabled: 1)
    }
}
