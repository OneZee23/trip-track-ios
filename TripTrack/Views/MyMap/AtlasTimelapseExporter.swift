import Accelerate
import AVFoundation
import MapKit
import UIKit
import os

/// Ролик проявления для «Поделиться»: тот же кадр, что на экране, только вертикальный,
/// 1080×1920, и без кнопок. Так поездка уходит в Reels и Shorts без записи экрана и
/// монтажа — на таких роликах вырос Relive.
///
/// Кадр собирается из того же, что экран: снимок карты (`MKMapSnapshotter` оверлеев не
/// рисует, поэтому туман кладётся поверх), туман `FogOffscreen.renderTimed` по
/// `TimelapseClock` и подпись из `FogTimedMesh.caption`. Второго счёта нет нигде.
///
/// Работает вне главного актёра: функции здесь не изолированы, и `await` из экрана
/// уводит их с главного потока. Отмена — между кадрами, недописанный файл удаляется.
enum AtlasTimelapseExporter {
    private static let log = Logger(subsystem: "com.onezee.TripTrack", category: "timelapse-export")

    static let pointSize = CGSize(width: 360, height: 640)
    static let scale: CGFloat = 3
    static var pixelSize: CGSize { CGSize(width: pointSize.width * scale, height: pointSize.height * scale) }
    static let framesPerSecond: Int32 = 30
    /// Законченная карта стоит полторы секунды: этот кадр и досматривают.
    static let holdDuration: TimeInterval = 1.5
    static let endCardDuration: TimeInterval = 1.0

    struct Job {
        let mesh: FogTimedMesh
        /// Уже 9:16 (`videoRect`): снимок и туман обязаны лечь на один прямоугольник.
        let camera: MKMapRect
        let palette: FogVeilPainter.Palette
        let cells: Bool
        let clock: TimelapseClock
        let language: LanguageManager.Language
        let unit: DistanceUnit
        var captionTag: String? = nil
    }

    enum Failure: Error { case writer }

    /// Пускает работу ролика только в активное приложение. Из фона GPU трогать нельзя:
    /// IOAF и убитое системой приложение (см. `FogMetalVeil.draw`), а сборка идёт секунды,
    /// и уйти на это время в другое приложение человек вправе. Сборка встаёт и идёт дальше,
    /// когда он вернётся. Пауза начинается уже с неактивности (Пункт управления, звонок,
    /// переход в другое приложение): до фона из неё ещё шаг, и начатый кадр успевает
    /// закончиться раньше.
    final class ForegroundGate: @unchecked Sendable {
        private let lock = NSLock()
        private var active: Bool
        private let center: NotificationCenter
        private var tokens: [NSObjectProtocol] = []

        /// Ролик заказывают нажатием, то есть из активного приложения. Центр уведомлений —
        /// швом: тесту нельзя рассылать «приложение ушло» всему приложению-хозяину.
        init(center: NotificationCenter = .default, active: Bool = true) {
            self.center = center
            self.active = active
            tokens = [
                center.addObserver(forName: UIApplication.willResignActiveNotification,
                                   object: nil, queue: nil) { [weak self] _ in self?.set(false) },
                center.addObserver(forName: UIApplication.didBecomeActiveNotification,
                                   object: nil, queue: nil) { [weak self] _ in self?.set(true) },
            ]
        }

        deinit { tokens.forEach { center.removeObserver($0) } }

        var isActive: Bool { lock.withLock { active } }

        private func set(_ value: Bool) { lock.withLock { active = value } }

        /// Ждёт активного приложения; отмена приходит и сюда.
        func waitUntilActive() async throws {
            while !isActive { try await Task.sleep(nanoseconds: 100_000_000) }
        }
    }

    /// Сколько кадров в ролике: проявление со вспышкой, стоящая карта, карточка.
    static func frameCount(for clock: TimelapseClock) -> (reveal: Int, hold: Int, card: Int) {
        let fps = Double(framesPerSecond)
        return (Int((clock.totalDuration * fps).rounded(.up)) + 1,
                Int((holdDuration * fps).rounded()),
                Int((endCardDuration * fps).rounded()))
    }

    /// Кадр экрана, расширенный до 9:16 вокруг своей середины. Только расширенный:
    /// обрезать кадр значило бы потерять кусок рисунка, ради которого ролик и снимают.
    static func videoRect(around rect: MKMapRect) -> MKMapRect {
        let aspect = Double(pointSize.width / pointSize.height)
        var width = rect.width
        var height = rect.height
        if width / height > aspect { height = width / aspect } else { width = height * aspect }
        return MKMapRect(x: rect.midX - width / 2, y: rect.midY - height / 2,
                         width: width, height: height)
    }

    /// Снимок карты под ролик — той же светлой приглушённой картой без точек интереса,
    /// что под туманом на экране. Лесенка повторов — от постера: холодная выборка плиток
    /// регулярно приходит пустой с первого раза. `nil` — карты нет, и ролика без неё не
    /// будет: туман поверх пустой сетки показал бы белые дороги в никуда.
    static func snapshot(of rect: MKMapRect, foreground: ForegroundGate) async -> UIImage? {
        let options = MKMapSnapshotter.Options()
        options.mapRect = rect
        options.size = pointSize
        options.scale = scale
        options.pointOfInterestFilter = .excludingAll
        let config = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        config.pointOfInterestFilter = .excludingAll
        options.preferredConfiguration = config
        options.traitCollection = UITraitCollection(userInterfaceStyle: .light)
        for delay in [UInt64(0), 700_000_000, 2_000_000_000] {
            if delay > 0 { try? await Task.sleep(nanoseconds: delay) }
            // Снимок, начатый в фоне, приезжает пустым, и ушедший на минуту человек
            // получил бы «карта не загрузилась» вместо ролика.
            try? await foreground.waitUntilActive()
            if Task.isCancelled { return nil }
            if let snapshot = try? await MKMapSnapshotter(options: options).start(),
               let usable = AtlasSharePoster.usableSnapshot(snapshot.image) {
                return usable
            }
        }
        log.notice("ролик: снимок карты не приехал")
        return nil
    }

    /// Пишет ролик и отдаёт его адрес. `progress` — доля готовых кадров, с любого потока.
    static func export(_ job: Job, background: UIImage, endCardLine: String,
                       foreground: ForegroundGate,
                       progress: @escaping (Double) -> Void) async throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("reveal-export")
        // Папка чистится перед каждым роликом: иначе файлы копились бы вечно.
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent("TripTrack.mp4")

        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(pixelSize.width),
            AVVideoHeightKey: Int(pixelSize.height),
            AVVideoCompressionPropertiesKey: [
                AVVideoAverageBitRateKey: 10_000_000,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            ],
        ])
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: Int(pixelSize.width),
            kCVPixelBufferHeightKey as String: Int(pixelSize.height),
        ])
        guard writer.canAdd(input) else { throw Failure.writer }
        writer.add(input)
        guard writer.startWriting() else { throw Failure.writer }
        writer.startSession(atSourceTime: .zero)

        guard let session = FogOffscreen.TimedSession(sizePoints: pointSize, scale: scale) else {
            writer.cancelWriting()
            throw Failure.writer
        }
        let counts = frameCount(for: job.clock)
        let total = counts.reveal + counts.hold + counts.card
        let dateFormatter = DateFormatter()
        dateFormatter.locale = job.language.locale
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none
        let totalWord = (job.captionTag ?? AppStrings.atlasTotalShort(job.language)).uppercased(job.language)
        let icon = appIcon()
        // Карта раскладывается в байты один раз: на каждом кадре туман смешивается с ней
        // vImage прямо в буфер кодировщика, без второй картинки во весь кадр.
        let rowBytes = session.width * 4
        var mapBytes = [UInt8](repeating: 0, count: rowBytes * session.height)
        var fogBytes = [UInt8](repeating: 0, count: rowBytes * session.height)
        mapBytes.withUnsafeMutableBytes { raw in
            guard let base = raw.baseAddress else { return }
            withContext(base, width: session.width, height: session.height, rowBytes: rowBytes) { _ in
                background.draw(in: CGRect(origin: .zero, size: pointSize))
            }
        }
        var frame = 0

        /// Недописанный ролик не остаётся ни открытым, ни на диске.
        func abandon(_ error: Error) -> Error {
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: url)
            return error
        }

        /// Следующий кадр можно начинать: не отменили, и приложение активно. Ждать фона
        /// приходится и кодировщику видео: его система в фоне тоже отнимает.
        func proceed() async throws {
            if Task.isCancelled { throw abandon(CancellationError()) }
            do { try await foreground.waitUntilActive() } catch { throw abandon(error) }
        }

        /// Один кадр: `fill` кладёт картинку в буфер (байты, строка), подписи — поверх.
        func append(_ fill: (UnsafeMutableRawPointer, Int) -> Void) async throws {
            try await proceed()
            while !input.isReadyForMoreMediaData {
                // Отмена приходит и сюда, пока кодировщик занят: убирать за собой обязана
                // и эта дверь. И упавший писатель (диск кончился, кодировщик отняли) готов
                // не будет никогда: без этой проверки полоса стояла бы до «Отмены».
                if writer.status == .failed { throw abandon(writer.error ?? Failure.writer) }
                do { try await Task.sleep(nanoseconds: 2_000_000) } catch { throw abandon(error) }
            }
            let appended: Bool = autoreleasepool {
                guard let pool = adaptor.pixelBufferPool else { return false }
                var created: CVPixelBuffer?
                CVPixelBufferPoolCreatePixelBuffer(nil, pool, &created)
                guard let buffer = created else { return false }
                CVPixelBufferLockBaseAddress(buffer, [])
                if let base = CVPixelBufferGetBaseAddress(buffer) {
                    fill(base, CVPixelBufferGetBytesPerRow(buffer))
                }
                CVPixelBufferUnlockBaseAddress(buffer, [])
                return adaptor.append(buffer, withPresentationTime:
                    CMTime(value: Int64(frame), timescale: framesPerSecond))
            }
            guard appended else { throw abandon(Failure.writer) }
            frame += 1
            progress(Double(frame) / Double(total))
        }

        /// Карта с туманом из `fogBytes` и подпись при пороге `cutoff`.
        func mapFrame(cutoff: Float) -> (UnsafeMutableRawPointer, Int) -> Void {
            let caption = job.mesh.caption(at: cutoff)
            let date = caption.date.map { dateFormatter.string(from: $0) }
            let distance = Measure.distance(km: caption.openedKm, unit: job.unit,
                                            lang: job.language, style: .adaptive)
            return { base, destRowBytes in
                blend(fog: &fogBytes, map: &mapBytes, into: base, rowBytes: destRowBytes,
                      width: session.width, height: session.height, sourceRowBytes: rowBytes)
                withContext(base, width: session.width, height: session.height, rowBytes: destRowBytes) { _ in
                    drawCaption(date: date, distance: distance, totalWord: totalWord)
                }
            }
        }

        var finished = job.clock.frame(at: job.clock.totalDuration)
        for index in 0..<counts.reveal {
            let elapsed = min(job.clock.totalDuration, Double(index) / Double(framesPerSecond))
            let timeline = job.clock.frame(at: elapsed)
            finished = timeline
            try await proceed()
            let rendered = fogBytes.withUnsafeMutableBytes { raw -> Bool in
                guard let base = raw.baseAddress else { return false }
                return session.render(mesh: job.mesh, timeline: timeline, rect: job.camera,
                                      palette: job.palette, cells: job.cells,
                                      into: base, bytesPerRow: rowBytes)
            }
            guard rendered else { throw abandon(Failure.writer) }
            try await append(mapFrame(cutoff: timeline.cutoff))
        }
        // Стоящая карта — один и тот же кадр без свечения: туман считается один раз.
        let still = FogTimeline(cutoff: finished.cutoff, glowWindow: finished.glowWindow, glowGain: 0)
        try await proceed()
        _ = fogBytes.withUnsafeMutableBytes { raw -> Bool in
            guard let base = raw.baseAddress else { return false }
            return session.render(mesh: job.mesh, timeline: still, rect: job.camera,
                                  palette: job.palette, cells: job.cells,
                                  into: base, bytesPerRow: rowBytes)
        }
        for _ in 0..<counts.hold {
            try await append(mapFrame(cutoff: still.cutoff))
        }
        for _ in 0..<counts.card {
            try await append { base, destRowBytes in
                withContext(base, width: session.width, height: session.height, rowBytes: destRowBytes) { _ in
                    drawEndCard(icon: icon, line: endCardLine)
                }
            }
        }

        // Дописывает хвост кодировщик, поэтому и это — только в активном приложении.
        try await proceed()
        input.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else {
            log.error("ролик не дописался: \(String(describing: writer.error), privacy: .public)")
            try? FileManager.default.removeItem(at: url)
            throw Failure.writer
        }
        return url
    }

    // MARK: - Кадр

    /// Туман поверх карты: `fog` — премультиплицированный B, G, R, A, карта непрозрачна,
    /// и ровно это vImage и смешивает, по формуле «верх + (1 − альфа верха) × низ».
    private static func blend(fog: inout [UInt8], map: inout [UInt8], into dest: UnsafeMutableRawPointer,
                              rowBytes: Int, width: Int, height: Int, sourceRowBytes: Int) {
        fog.withUnsafeMutableBytes { top in
            map.withUnsafeMutableBytes { bottom in
                var topBuffer = vImage_Buffer(data: top.baseAddress, height: vImagePixelCount(height),
                                              width: vImagePixelCount(width), rowBytes: sourceRowBytes)
                var bottomBuffer = vImage_Buffer(data: bottom.baseAddress, height: vImagePixelCount(height),
                                                 width: vImagePixelCount(width), rowBytes: sourceRowBytes)
                var destBuffer = vImage_Buffer(data: dest, height: vImagePixelCount(height),
                                               width: vImagePixelCount(width), rowBytes: rowBytes)
                vImagePremultipliedAlphaBlend_BGRA8888(&topBuffer, &bottomBuffer, &destBuffer,
                                                       vImage_Flags(kvImageNoFlags))
            }
        }
    }

    /// Память кадра как контекст UIKit: начало сверху слева, единица — точка 360×640, —
    /// чтобы подписи и картинки рисовались теми же вызовами, что у постера.
    private static func withContext(_ base: UnsafeMutableRawPointer, width: Int, height: Int,
                                    rowBytes: Int, _ draw: (CGContext) -> Void) {
        guard let context = CGContext(
            data: base, width: width, height: height, bitsPerComponent: 8, bytesPerRow: rowBytes,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        UIGraphicsPushContext(context)
        draw(context)
        UIGraphicsPopContext()
    }

    /// Дата и открытое — вверху слева, знак — вверху справа. Не внизу, как на экране:
    /// низ ролика в Reels и Shorts закрывают подпись и кнопки площадки.
    private static func drawCaption(date: String?, distance: String, totalWord: String) {
        let top: CGFloat = 64
        let side: CGFloat = 16
        let dateLine = date.map {
            NSAttributedString(string: $0, attributes: [
                .font: UIFont.inter(11, weight: .medium),
                .foregroundColor: secondary,
            ])
        }
        let value = NSMutableAttributedString(string: distance, attributes: [
            .font: UIFont.inter(19, weight: .heavy, monospacedDigits: true),
            .foregroundColor: ink,
        ])
        value.append(NSAttributedString(string: "  " + totalWord, attributes: [
            .font: UIFont.inter(10, weight: .bold),
            .foregroundColor: secondary,
            .kern: 0.4,
        ]))
        let valueSize = value.size()
        let dateSize = dateLine?.size() ?? .zero
        let plate = CGRect(x: side, y: top,
                           width: max(valueSize.width, dateSize.width) + 28,
                           height: valueSize.height + (dateLine == nil ? 0 : dateSize.height + 2) + 20)
        glass(UIBezierPath(roundedRect: plate, cornerRadius: 14))
        var y = plate.minY + 10
        if let dateLine {
            dateLine.draw(at: CGPoint(x: plate.minX + 14, y: y))
            y += dateSize.height + 2
        }
        value.draw(at: CGPoint(x: plate.minX + 14, y: y))

        let mark = NSAttributedString(string: "TripTrack", attributes: [
            .font: UIFont.inter(13, weight: .semibold),
            .foregroundColor: accent,
            .kern: 0.2,
        ])
        let markSize = mark.size()
        let capsule = CGRect(x: pointSize.width - side - markSize.width - 24, y: top,
                             width: markSize.width + 24, height: 30)
        glass(UIBezierPath(roundedRect: capsule, cornerRadius: 15))
        mark.draw(at: CGPoint(x: capsule.minX + 12, y: capsule.midY - markSize.height / 2))
    }

    /// Последняя секунда: иконка, имя и одна строка — то, что запоминают после ролика.
    private static func drawEndCard(icon: UIImage?, line: String) {
        paper.setFill()
        UIRectFill(CGRect(origin: .zero, size: pointSize))
        var y: CGFloat = 228
        if let icon {
            let side: CGFloat = 96
            let box = CGRect(x: (pointSize.width - side) / 2, y: y, width: side, height: side)
            UIGraphicsGetCurrentContext()?.saveGState()
            UIBezierPath(roundedRect: box, cornerRadius: 22).addClip()
            icon.draw(in: box)
            UIGraphicsGetCurrentContext()?.restoreGState()
            y = box.maxY + 18
        }
        let name = NSAttributedString(string: "TripTrack", attributes: [
            .font: UIFont.inter(28, weight: .heavy),
            .foregroundColor: ink,
        ])
        let nameSize = name.size()
        name.draw(at: CGPoint(x: (pointSize.width - nameSize.width) / 2, y: y))
        y += nameSize.height + 8
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let text = NSAttributedString(string: line, attributes: [
            .font: UIFont.inter(15, weight: .semibold),
            .foregroundColor: accent,
            .paragraphStyle: paragraph,
        ])
        text.draw(with: CGRect(x: 32, y: y, width: pointSize.width - 64, height: 80),
                  options: [.usesLineFragmentOrigin], context: nil)
    }

    private static func glass(_ path: UIBezierPath) {
        UIColor.white.withAlphaComponent(0.9).setFill()
        path.fill()
        UIColor.black.withAlphaComponent(0.06).setStroke()
        path.lineWidth = 0.5
        path.stroke()
    }

    /// Иконка приложения из бандла. В отладочной сборке это иконка Dev — так и надо:
    /// ролик честно показывает, чем он снят. Нет иконки — карточка без неё.
    private static func appIcon() -> UIImage? {
        guard let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any],
              let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
              let files = primary["CFBundleIconFiles"] as? [String],
              let name = files.last else { return nil }
        return UIImage(named: name)
    }

    // Цвета «Атласа» в светлой теме: ролик смотрят вне приложения, подстраиваться ему
    // не под что, а второй записи тех же чисел быть не должно.
    private static let light = UITraitCollection(userInterfaceStyle: .light)
    private static let ink = UIColor(AtlasTheme.ink).resolvedColor(with: light)
    private static let secondary = UIColor(AtlasTheme.secondary).resolvedColor(with: light)
    private static let accent = UIColor(AtlasTheme.accent).resolvedColor(with: light)
    private static let paper = UIColor(AtlasTheme.background).resolvedColor(with: light)
}
