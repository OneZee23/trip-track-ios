import SwiftUI
import MapKit
import Combine

/// The zoom hierarchy from the canon note: «далеко = страны/регионы —
/// заливка открытых, чипы стран, кластеры; средний = граница региона,
/// города-точки, фото-пины; близко = пины и линия маршрута».
enum MapZoomLevel: Int, Comparable {
    case far, region, close

    static func of(_ span: CLLocationDegrees) -> MapZoomLevel {
        if span > 3.0 { return .far }
        if span > 0.4 { return .region }
        return .close
    }

    static func < (lhs: MapZoomLevel, rhs: MapZoomLevel) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Хозяин карты.
///
/// `UIViewControllerRepresentable`, а не `UIViewRepresentable`, ради ОДНОГО
/// свойства: `additionalSafeAreaInsets`. Логотип Apple и ссылка «Legal» — это
/// сабвью `MKMapView`, и позицию им с iOS 11 задают только инсеты
/// контроллера (`layoutMargins` перестал работать тогда же). Прятать «Legal»
/// нельзя — API для этого нет, а попытка рискует ревью; до 0.7.0 это сходило
/// с рук, потому что карта под листом была полупрозрачной и ссылка терялась
/// сама. На непрозрачном тумане перекрытие стало бы очевидным — и ревьюеру
/// тоже.
final class MapHostController: UIViewController {
    let map = MKMapView()
    private var usesDarkFog = true
    /// Последний применённый вид карты — то, что человек на ней видит.
    /// Снимком, а не выводом из `usesDarkFog`: «Клетки» и «Туман» делят
    /// палитру, и по ней их не различить.
    private(set) var appliedAppearance = AtlasMapAppearance(style: .night)

    /// Вид карты ставится ЦЕЛИКОМ и стоит ОДНОГО кадра.
    ///
    /// Порядок здесь — правило, а не вкус. «Ночь» и «Клетки» меняют сразу
    /// две вещи: палитру и квантование, — и пока кадр заказывала каждая
    /// половина отдельно, между ними существовал кадр, которого нет ни в
    /// одном стиле. На экране устройства оставался именно он (владелец
    /// 27 сентября): первый заказ рисовал половинчатый кадр, а второй на той
    /// же камере до экрана не доезжал. Поэтому клетки ставятся ПЕРВЫМИ и
    /// молча, а кадр заказывается последней строкой — один на весь вид.
    func setAppearance(_ appearance: AtlasMapAppearance) {
        let styleChanged = appearance.style != appliedAppearance.style
        appliedAppearance = appearance
        usesDarkFog = appearance.usesDarkFog
        // Клетки — дело одного Metal-слоя: у растрового отката их нет, и это
        // осознанно. Откат случается там, где Metal недоступен вовсе, и
        // показать на нём третий стиль нечем; мгла при этом остаётся той же,
        // что у «Тумана», — человек видит знакомую карту, а не пустоту.
        fogMetal.veil?.setUsesCells(appearance.usesCells)
        // Растворение заказывается ДО кадра: Core Animation снимает нынешнее
        // содержимое слоя в тот момент, когда его просят, а новое приедет
        // этим же витком главного цикла.
        if styleChanged { fogMetal.veil?.beginStyleCrossfade() }
        applyPalette()
        updateAttributionCarve()
        // Палитра могла и не смениться («Туман» ⇄ «Клетки») — тогда кадра не
        // просил никто.
        fogMetal.invalidate()
    }

    /// Посадка экранной вуали — общая на три карты (`VeilSeat`). Вуаль не
    /// сабвью этого контроллера: вставить её надо между плитками Apple и
    /// пинами, а туда достаёт только сама карта.
    ///
    /// Место — ПОД контейнером аннотаций: жилку сети и выбранный маршрут
    /// «Атлас» уводит в растр, и оверлеев под вуалью не остаётся.
    let veilSeat = VeilSeat(margin: FogVeilView.atlasMargin, seat: .belowAnnotations)
    var screenVeil: FogVeilView { veilSeat.veil }

    /// Сколько раз уже искали атрибуцию, чтобы вырезать под ней мглу.
    private var carveTries = 0
    private var carvedOnce = false
    /// Встала ли вуаль в дерево. `false` — иерархия `MKMapView` незнакомая,
    /// и туман рисует плиточный `FogVeilRenderer`, как до 0.7.0.
    var screenVeilAttached: Bool { veilSeat.isAttached }
    /// Metal-туман: вторая вуаль, рисующая мглу на GPU каждый кадр. Садится
    /// ПОД растровую — той остаются только векторные слои (жилка сети и
    /// выбранный маршрут), а сама мгла у неё выключена (`vectorOnly`).
    ///
    /// Посадка Metal-слоя — общая на три карты (`FogMetalSeat`), как и у
    /// растровой вуали. Слой недоступен (Metal выключен или не собрался) —
    /// «Атлас» целиком возвращается на растровую вуаль 0.7.0. Обе дороги
    /// ведут в одно место нарочно, второго пути отката не заводится.
    let fogMetal = FogMetalSeat()
    /// Метал-вуаль для делегата карты. `nil` — «Атлас» на растре, и тогда
    /// делегату нечего гнать: у растровой вуали свой `VeilSeat`.
    ///
    /// Тики у обеих вуалей заводит ОДИН и тот же делегат в тех же трёх
    /// местах: разойдись они, одна бы ехала за картой, а вторая стояла —
    /// и мгла разъехалась бы с жилкой ровно на движение пальца.
    var metalVeil: FogMetalVeil? { fogMetal.veil }

    init() {
        super.init(nibName: nil, bundle: nil)
        // Мглу рисует GPU — вуали остаётся её вектор. Ставится ЗДЕСЬ, а не в
        // `viewDidLoad`: слой может доехать до вуали раньше, чем встанет
        // разметка, и растр, заказанный в эту щель, был бы нарисован зря.
        screenVeil.vectorOnly = fogMetal.isActive
        // Гнездо теряется и возвращается по нескольку раз за жизнь экрана, а
        // прохода разметки за этим может и не случиться: окно под подписью
        // надо отдать только что севшему слою прямо сейчас, иначе мгла
        // накроет «Legal» до первого поворота телефона.
        fogMetal.onSeated = { [weak self] in self?.updateAttributionCarve() }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) не используется") }

    private var veilAttachedHandler: (() -> Void)?
    private var veilDetachedHandler: (() -> Void)?

    /// Зовётся, когда вуаль встала в дерево: оверлеи тумана с карты надо
    /// снять, иначе одно и то же рисуется дважды.
    var onVeilAttached: (() -> Void)? {
        get { veilAttachedHandler }
        set {
            veilAttachedHandler = newValue
            veilSeat.onAttached = { [weak self] in
                newValue?()
                self?.seatFogMetal()
            }
        }
    }
    /// Зовётся, когда вуаль ушла с экрана: оверлеи надо вернуть.
    var onVeilDetached: (() -> Void)? {
        get { veilDetachedHandler }
        set {
            veilDetachedHandler = newValue
            veilSeat.onDetached = { [weak self] in
                self?.fogMetal.unseat()
                newValue?()
            }
        }
    }

    /// Metal-слой садится под растровую вуаль — и ТЕМ ЖЕ зовом возвращается,
    /// если потерял место. Зовётся с посадки вуали и с КАЖДОГО прохода
    /// разметки, и это не перестраховка: `FogVeilView.verifySeating`
    /// возвращает в дерево СЕБЯ и, вернувшись удачно, молчит — о пересборке
    /// сабвью MapKit (восстановление после нехватки памяти, будущая iOS)
    /// Metal-слою не сказал бы никто, и «Атлас» показывал бы ГОЛУЮ карту
    /// Apple: растра у вуали нет (`vectorOnly`), плиточные оверлеи сняты, и
    /// заметить это можно было бы, только уйдя с экрана и вернувшись.
    private func seatFogMetal() {
        fogMetal.follow(veilSeat, on: map)
    }

    /// Открытый мир — в ОБЕ вуали сразу, и это единственная дверь.
    ///
    /// Раньше слой доезжал до Metal замыканием, которое дёргала сама
    /// растровая вуаль: тогда «кто кому отдаёт данные» решала вуаль, а не
    /// хост, и вторая вуаль молча зависела от того, вышла ли первая рано по
    /// своей подписи слоя. Теперь обе получают одно и то же от того, кто ими
    /// владеет.
    func setRevealedLayer(_ layer: RevealedLayer) {
        screenVeil.setLayer(layer)
        fogMetal.setLayer(layer)
    }

    /// Сколько нижней части экрана занимает постоянный лист. Логотип и
    /// «Legal» встают над ним.
    var bottomOverlayHeight: CGFloat = 0 {
        didSet { applyBottomInset() }
    }

    /// Ширина, на которую капится свёрнутая карточка листа. Ноль — карта без
    /// листа (чужая карта, карта машины): выравнивать подпись Apple не с чем,
    /// и левый инсет остаётся нулевым.
    var bottomOverlayMaxWidth: CGFloat = 0 {
        didSet { applyAttributionLeading() }
    }

    /// Собственное поле MapKit слева от логотипа. Числа в API нет, поэтому
    /// оно МЕРЯЕТСЯ — один раз, при нулевом левом инсете.
    ///
    /// Но не с нуля на каждом запуске: измеренное значение ложится в
    /// `UserDefaults` и читается оттуда следующим, а до первого замера
    /// берётся `MapBottomInset.defaultMapPadding`. Без этого первый кадр
    /// экрана всегда рисовался с нулевым левым инсетом — подпись стояла на
    /// своём поле и уезжала вправо, когда замер приезжал. Прыжок видно
    /// глазами, и увидел его владелец.
    private static let paddingKey = "atlas.attributionPadding"

    private var attributionPadding: CGFloat? {
        didSet {
            guard let attributionPadding else { return }
            UserDefaults.standard.set(Double(attributionPadding), forKey: Self.paddingKey)
        }
    }

    /// Последнее измеренное поле — или разумное умолчание, если не мерили ни
    /// разу.
    private static var rememberedPadding: CGFloat {
        let stored = UserDefaults.standard.double(forKey: paddingKey)
        return stored > 0 ? CGFloat(stored) : MapBottomInset.defaultMapPadding
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        map.frame = view.bounds
        map.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(map)
        applyBottomInset()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        veilSeat.attach(to: map)
        updateAttributionCarve()
    }

    /// Подложка ездит вместе с атрибуцией, а та — вместе с нижним инсетом и
    /// разметкой карты. Оба повода приходят сюда, поэтому и место одно.
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        applyPalette()
        applyAttributionLeading()
        seatFogMetal()
        updateAttributionCarve()
    }

    override func traitCollectionDidChange(_ previous: UITraitCollection?) {
        super.traitCollectionDidChange(previous)
        applyPalette()
        // Палитра решает, вырезать ли мглу под подписью, — значит смена темы
        // это и повод пересмотреть вырез, а не только перерисовать туман.
        updateAttributionCarve()
    }

    /// Atlas 0.8.1 follows the warm paper design in light mode; Night is an
    /// explicit map preference. Both Metal and the raster fallback consume
    /// this same palette, including the Apple attribution contrast rule.
    private func applyPalette() {
        let wanted: FogVeilPainter.Palette = usesDarkFog ? .night : .mist
        guard wanted.isDark != FogVeilPainter.palette.isDark else { return }
        FogVeilPainter.palette = wanted
        // Тон облаков запечён в их картинках, а растр нарисован прежней
        // палитрой — и то и другое пересобирается.
        CloudTexture.shared.forget()
        veilSeat.veil.invalidateAppearance()
        // Метал берёт цвет и силу мглы из той же палитры, но читает её в
        // кадре: на стоящей карте кадра нет, и без этого зова тема сменилась
        // бы только с первым движением пальца.
        fogMetal.invalidate()
        // Tiled fallback renderers keep an immutable colour snapshot. Merely
        // invalidating their tiles would redraw the old palette forever.
        for overlay in map.overlays {
            if overlay is RouteVeinOverlay {
                map.removeOverlay(overlay)
                map.addOverlay(overlay, level: .aboveLabels)
            } else if overlay is FogVeilOverlay {
                map.renderer(for: overlay)?.setNeedsDisplay()
            }
        }
        for annotation in map.annotations {
            (map.view(for: annotation) as? RegionLabelView)?.refreshPalette()
        }
    }

    /// Приглушает мглу под логотипом Apple и «Legal» — до половины её силы, а
    /// не до нуля (задача A2, 21 сентября: полное снятие вскрывало дневную
    /// карту «Атласа» и читалось плашкой). Подпись садится на смягчённую мглу,
    /// а не на голую карту. Атрибуции не нашлось за `maxTries` проходов
    /// разметки — приглушать нечего, и карта возвращается в ночную: нечитаемый
    /// «Legal» это возврат из ревью.
    private func updateAttributionCarve() {
        guard veilSeat.isAttached else { return }
        let veil = veilSeat.veil
        // Окно — только под НОЧНОЙ мглой. Под бледной дымкой светлой темы
        // тёмно-серая подпись Apple читается и так, а приглушённое светлое в
        // светлом читается ровно тем, чем и оказалось на устройстве: бледной
        // коробкой, наехавшей на верхний край листа.
        guard AttributionCarve.carves(palette: FogVeilPainter.palette) else {
            veil.setAttributionCarve(nil)
            fogMetal.setAttributionCarve(nil, from: veil)
            return
        }
        if let rect = AttributionCarve.carveRect(in: map, space: veil) {
            carvedOnce = true
            veil.setAttributionCarve(rect)
            // У метал-слоя окно то же самое, но в ЕГО координатах — перевод
            // внутри посадки.
            fogMetal.setAttributionCarve(rect, from: veil)
            return
        }
        guard !carvedOnce else { return }
        carveTries += 1
        if carveTries == AttributionCarve.maxTries {
            AttributionCarve.noteFallback()
            map.overrideUserInterfaceStyle = .dark
        }
    }

    /// Экран ушёл — вуаль уходит с ним, а туман возвращается плиточному
    /// рендереру: восемь мегабайт растра и `CADisplayLink` за кадром не живут.
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        veilSeat.detach()
    }

    /// Поворот устройства меняет не камеру, а сам кадр: привязка растра
    /// осталась бы верной, но его запас лёг бы не по той стороне.
    override func viewWillTransition(
        to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator
    ) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.veilSeat.invalidate()
        }
    }

    /// Считается от инсетов ОКНА, а не от своих: `additionalSafeAreaInsets`
    /// меняет собственный `safeAreaInsets`, и считать от него значит гонять
    /// вью-контроллер по кругу.
    private func applyBottomInset() {
        let extra = MapBottomInset.additional(
            overlayHeight: bottomOverlayHeight,
            safeAreaBottom: UIApplication.tt_safeAreaInsets?.bottom ?? 0,
            gap: bottomOverlayMaxWidth > 0 ? MapBottomInset.attributionGap : 0
        )
        guard abs(additionalSafeAreaInsets.bottom - extra) > 0.5 else { return }
        additionalSafeAreaInsets.bottom = extra
        // Инсет двигает центр видимой области, то есть запас растра
        // перестаёт лежать вокруг того, что человек видит.
        veilSeat.invalidate()
        // И поднимает саму атрибуцию — вырез обязан уехать с ней.
        updateAttributionCarve()
    }

    /// Ставит подпись Apple по ЛЕВОМУ КРАЮ ЛИСТА.
    ///
    /// «Эппл-мапс стоит неровно с другими элементами» (владелец на устройстве,
    /// 18 сентября): логотип живёт на своём поле в десяток точек от края
    /// экрана, а свёрнутая карточка листа капится по ширине и стоит на
    /// тридцати пяти. Две левые границы в одном углу экрана, и ни одна не
    /// объясняет другую.
    ///
    /// Двигают подпись только `additionalSafeAreaInsets` (с iOS 11
    /// `layoutMargins` на неё не действует), и своё поле MapKit добавляет
    /// СВЕРХ инсета — поэтому его сначала меряют, а потом вычитают.
    private func applyAttributionLeading() {
        guard bottomOverlayMaxWidth > 0, view.bounds.width > 1 else {
            guard additionalSafeAreaInsets.left != 0 else { return }
            additionalSafeAreaInsets.left = 0
            return
        }
        if attributionPadding == nil, additionalSafeAreaInsets.left == 0,
           let rect = AttributionCarve.carveRect(in: map, space: view) {
            attributionPadding = max(0, rect.minX + AttributionCarve.padding
                                     - view.safeAreaInsets.left)
        }
        // Пока не померили — берём запомненное с прошлого запуска: подпись
        // обязана встать на место с ПЕРВОГО кадра, а не после замера.
        let padding = attributionPadding ?? Self.rememberedPadding
        let wanted = MapBottomInset.leftInset(
            width: view.bounds.width, cardMaxWidth: bottomOverlayMaxWidth,
            mapPadding: padding)
        guard abs(additionalSafeAreaInsets.left - wanted) > 0.5 else { return }
        additionalSafeAreaInsets.left = wanted
        veilSeat.invalidate()
        updateAttributionCarve()
    }
}

/// Арифметика подъёма логотипа Apple и ссылки «Legal» над нижней панелью.
///
/// Чистыми функциями, потому что ошибка здесь видна только глазами на живом
/// экране, а стоит она возврата из ревью: «Legal» обязан быть виден.
enum MapBottomInset {
    /// Сколько низа экрана занимает панель — от её ВЕРХНЕГО края до
    /// физического низа окна.
    ///
    /// Панель сообщает карте именно это, а не свою высоту. Сводка чужой карты
    /// и карты машины лежит в `VStack`, который безопасную зону УВАЖАЕТ:
    /// между её низом и физическим низом окна остаются те самые 34 pt
    /// индикатора «домой», и карта, получив одну высоту сводки, поднимала
    /// «Legal» ровно на 34 pt меньше нужного — то есть прятала его под сводку.
    /// У листа Атласа высота и так считается от физического низа
    /// (`CustomTabBar.clearance`), поэтому контракт «расстояние до низа окна»
    /// — единственный, который верен для всех трёх экранов сразу.
    static func overlayHeight(panelTop: CGFloat, windowHeight: CGFloat) -> CGFloat {
        max(0, windowHeight - panelTop)
    }

    /// Зазор между подписью Apple и верхним краем листа.
    ///
    /// Двенадцать — то же поле, которым в приложении отделяют карточку от
    /// карточки. До правки подпись поднимали ровно на высоту листа, и она
    /// садилась на его край: «Эппл-мапс стоит неровно с другими элементами».
    static let attributionGap: CGFloat = 12

    /// Собственное поле MapKit слева от логотипа — ДО того, как его померили.
    ///
    /// Числа для него в API нет, и меряется оно по живой вью; но замер
    /// приходит после первой разметки, а подпись стоять на месте обязана
    /// сразу. Десять — то, что MapKit даёт на iPhone (и то же число, которым
    /// считает `AttributionClearTests.testAttributionLeftEdgeLinesUpWithTheSheet`);
    /// первый же замер уточняет его и запоминает на все следующие запуски.
    static let defaultMapPadding: CGFloat = 10

    /// Добавочный инсет карты: `MKMapView` уже уважает безопасную зону окна,
    /// поэтому доплачивать надо только за то, что панель выше неё.
    static func additional(
        overlayHeight: CGFloat, safeAreaBottom: CGFloat, gap: CGFloat = 0
    ) -> CGFloat {
        max(0, overlayHeight + gap - safeAreaBottom)
    }

    /// Левый инсет: подпись Apple встаёт по левому краю свёрнутой карточки.
    ///
    /// Карточка капится по ширине (`MyMapSheet.summaryMaxWidth`) и на широком
    /// экране стоит НЕ на шестнадцати точках поля, а посередине — поэтому
    /// левый край считается, а не берётся константой. `mapPadding` — своё поле
    /// MapKit слева от логотипа: оно добавляется сверх инсета, и инсет обязан
    /// его вычесть.
    static func leftInset(
        width: CGFloat, cardMaxWidth: CGFloat, mapPadding: CGFloat, margin: CGFloat = 16
    ) -> CGFloat {
        guard width > 0, cardMaxWidth > 0 else { return 0 }
        let card = min(max(0, width - margin * 2), cardMaxWidth)
        return max(0, (width - card) / 2 - mapPadding)
    }
}

/// The night memory-map. One layer, no switches (canon: «слоёв-переключателей
/// нет») — the territory you opened and the trips you drove share it, and
/// what you can see is decided by how close you are, not by a segment.
struct MyMapRepresentable: UIViewControllerRepresentable {
    var exploration: MapExploration
    /// Открытый мир — из него же собраны оверлеи. Нужен ещё и здесь: строка
    /// километров под подписью региона (`RegionLabelModel.regionLabels`)
    /// берётся из него — сама подпись стоит в географическом центре региона
    /// (`RegionAtlas.Region.center`), а не в середине открытой части.
    var revealed: RevealedLayer
    /// Непрозрачный туман поверх всего мира.
    var veil: FogVeilOverlay?
    /// Тонкая тёплая линия по оси коридоров.
    var vein: RouteVeinOverlay?
    /// Выбранная поездка — та же жилка, шире.
    var selectedRoute: RouteVeinOverlay?
    var selection: MyMapViewModel.Selection?
    /// Печати находок — над туманом, постоянного размера.
    var seals: [Discovery] = []
    /// Не больше трёх нерешённых загадок: круг и «?» без точки.
    var riddleHints: [RiddleHint] = []
    /// Подсказка, чья карточка сейчас открыта: её кольцо горит ярче. Живёт в
    /// экране, а не в координаторе, — карточку показывает он же.
    var selectedHintId: String?
    /// Свои места на карте (S8). У чужой карты список пуст — места живут
    /// только на телефоне.
    var placePins: [AtlasPlacePin] = []
    var selectedPlaceId: UUID? = nil
    var showsUserLocation = true
    /// Подписи регионов следуют языку приложения, который живёт в
    /// EnvironmentObject — координатору до него не дотянуться.
    var language: LanguageManager.Language
    /// Высота свёрнутого листа: на столько поднимаются логотип и «Legal».
    var bottomOverlayHeight: CGFloat = 0
    /// Ширина, на которую капится свёрнутая карточка листа: по её левому краю
    /// встаёт подпись Apple. Ноль — карты без листа, там выравнивать не с чем.
    var bottomOverlayMaxWidth: CGFloat = 0
    // Public and vehicle maps retain their previous night appearance. The
    // main Atlas passes its explicit, saved selection.
    var appearance = AtlasMapAppearance(style: .night)
    /// Вью-модель «Атласа». `nil` — карта со своим состоянием (публичная,
    /// карта машины): подписка ей не нужна, а чужая привезла бы ей чужие
    /// данные — `resync` кормит карту тем, на что подписан. Через подписку
    /// доезжает всё, что SwiftUI на «Атласе» не довозит: камера, период,
    /// туман и вид карты.
    var model: MyMapViewModel?
    /// Куда смотреть, пока поездок ещё нет (чужая карта, 0.9.1): рамка
    /// последних поездок, пришедших с профилем. Без неё карта всю загрузку
    /// стояла на случайном куске мира, а потом прыгала к маршрутам.
    var initialBounds: GeoBounds? = nil
    /// Первый кадр — по маршрутам ЦЕЛИКОМ, а не по их серединам (чужая
    /// карта, 0.9.1). Середины держат свою карту там, где ездят чаще; у
    /// чужой карты из двух поездок через всю Францию они давали центр
    /// страны, и маршруты уходили за край экрана.
    var framesWholeRoutes = false
    var onVisibleMapRectChange: (MKMapRect) -> Void = { _ in }

    var onZoomLevelChange: (MapZoomLevel) -> Void
    var onSelectTrip: (UUID) -> Void
    /// Every trip whose route runs under the tapped point.
    var onSelectRoad: ([UUID]) -> Void
    /// Тап по печати — `Discovery.id`.
    var onSelectDiscovery: (UUID) -> Void = { _ in }
    /// Тап по значку подсказки или по её кольцу — `Riddle.id`.
    var onSelectHint: (String) -> Void = { _ in }
    /// Нажали булавку своего места (S8) — под ней встаёт карточка.
    var onSelectPlace: (UUID) -> Void = { _ in }
    var onSelectHome: () -> Void = {}
    var onTapMap: (CLLocationCoordinate2D) -> Void
    /// One-shot camera command; the binding is cleared once applied.
    @Binding var cameraCommand: MapCameraCommand?

    func makeUIViewController(context: Context) -> MapHostController {
        // Diagnostic (round 2, 19 сен 2026) — brackets native `MKMapView`
        // construction + registration. Per the brief this stays where it
        // is: `MKMapView()` itself is not something to defer, only measure.
        StartupTrace.mark("MyMapRepresentable.makeUIViewController begin")
        // То же зеркало, что у `RouteMapView.makeUIView`: жилка «Атласа»
        // считается на фоновой очереди и спросить `PlusAccess` не может.
        RouteLineStyle.rememberPlus(PlusAccess.shared.isPlus)
        // Metal-конвейеры собираются внутри: устройство, очередь, библиотека и
        // два состояния. Отдельная марка, потому что до 23 сентября цена
        // первого захода на «Атлас» была известна только для самой
        // `MKMapView` (62–85 мс), а эта работа приехала рядом и не мерилась
        // вовсе.
        StartupTrace.mark("MapHostController.init begin")
        let controller = MapHostController()
        StartupTrace.mark("MapHostController.init end")
        // Размеры листа известны ЗДЕСЬ, до первой разметки, — и отдать их
        // надо здесь же. Раньше их ставил только `updateUIViewController`,
        // то есть после первого кадра: подпись Apple успевала нарисоваться у
        // самого низа и со своим левым полем, а потом прыгала на место.
        // Владелец прислал ровно эту пару кадров 23 сентября («сначала вот
        // так… чуть попозже встало в правильное место»).
        controller.bottomOverlayHeight = bottomOverlayHeight
        controller.bottomOverlayMaxWidth = bottomOverlayMaxWidth
        controller.setAppearance(appearance)
        let map = controller.map
        let config = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        map.preferredConfiguration = config
        // «Атлас» — ЕДИНСТВЕННАЯ карта в приложении, которая живёт ДНЁМ, и это
        // не про тему экрана (она тёмная): это про полярность тумана.
        //
        // Туман с фикс-волны «Атлас как атлас» — тёмно-синий сланец (#262B36 →
        // #353B4A, яркость 43…58), а ночная карта Apple под ним темнее (около
        // 21). То есть ОТКРЫТОЕ выходило темнее закрытого: прожжённый коридор
        // читался как дыра в никуда, а не как «здесь я был». На дневной карте
        // полярность встаёт на место — сквозь тёмные облака видно светлую
        // карту, и открытое СВЕТИТСЯ.
        //
        // Карта поездки и карта записи остаются ночными: туман на них тоже
        // есть, но главное на них — сама поездка поверх карты, а не то, что
        // открыто, и дневная карта под ночным интерфейсом читалась бы как два
        // разных приложения (ровно это записано в `MapViewRepresentable`).
        map.overrideUserInterfaceStyle = .light
        map.pointOfInterestFilter = .excludingAll
        map.showsCompass = false
        map.showsScale = false
        map.showsUserLocation = showsUserLocation
        map.isPitchEnabled = false
        map.isRotateEnabled = false
        map.delegate = context.coordinator

        map.register(TripPinView.self, forAnnotationViewWithReuseIdentifier: TripPinView.reuseID)
        map.register(TripClusterView.self, forAnnotationViewWithReuseIdentifier: TripClusterView.reuseID)
        map.register(RegionLabelView.self, forAnnotationViewWithReuseIdentifier: RegionLabelView.reuseID)
        map.register(RouteEndpointView.self, forAnnotationViewWithReuseIdentifier: RouteEndpointView.reuseID)
        map.register(SealView.self, forAnnotationViewWithReuseIdentifier: SealView.reuseID)
        map.register(SealClusterView.self, forAnnotationViewWithReuseIdentifier: SealClusterView.reuseID)
        map.register(RiddleHintView.self, forAnnotationViewWithReuseIdentifier: RiddleHintView.reuseID)
        map.register(PlacePinView.self, forAnnotationViewWithReuseIdentifier: PlacePinView.reuseID)
        map.register(HomePinView.self, forAnnotationViewWithReuseIdentifier: HomePinView.reuseID)

        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        tap.delegate = context.coordinator
        map.addGestureRecognizer(tap)

        // Watches the fingers so the tap handler can tell a real tap from the
        // tail of a pinch. Added after the tap so it sees the same touches.
        let fingers = FingerWatch()
        map.addGestureRecognizer(fingers)
        context.coordinator.fingers = fingers
        context.coordinator.host = controller
        controller.onVeilAttached = { [weak controller, weak coordinator = context.coordinator] in
            guard let controller, let coordinator else { return }
            coordinator.screenVeilTookOver(controller)
        }
        controller.onVeilDetached = { [weak controller, weak coordinator = context.coordinator] in
            guard let controller, let coordinator else { return }
            coordinator.screenVeilStoodDown(controller)
        }
        StartupTrace.mark("MyMapRepresentable.makeUIViewController end")
        return controller
    }

    func updateUIViewController(_ controller: MapHostController, context: Context) {
        let map = controller.map
        controller.bottomOverlayHeight = bottomOverlayHeight
        controller.bottomOverlayMaxWidth = bottomOverlayMaxWidth
        controller.setAppearance(appearance)
        let coordinator = context.coordinator
        coordinator.showsUserLocation = showsUserLocation
        map.showsUserLocation = showsUserLocation
        coordinator.syncAppearance(appearance, on: map)
        coordinator.onZoomLevelChange = onZoomLevelChange
        coordinator.onSelectTrip = onSelectTrip
        coordinator.onSelectRoad = onSelectRoad
        coordinator.onSelectDiscovery = onSelectDiscovery
        coordinator.onSelectHint = onSelectHint
        coordinator.onSelectPlace = onSelectPlace
        coordinator.onSelectHome = onSelectHome
        coordinator.onTapMap = onTapMap
        coordinator.onVisibleMapRectChange = onVisibleMapRectChange

        // Значения, которых нет у вью-модели (они живут в `@State` экрана).
        // Пересборка по подписке ниже берёт их отсюда.
        coordinator.lastLanguage = language
        coordinator.lastSelectedHintId = selectedHintId
        // Хозяин — ПОСЛЕДНИЙ увиденный, как и карта у `bindViewModel`:
        // `makeUIViewController` отрабатывает дважды, и первый контроллер
        // SwiftUI выбрасывает. Через него подписка ставит вид карты.
        coordinator.host = controller
        if let model { coordinator.bindViewModel(map: map, viewModel: model) }

        coordinator.syncData(map, exploration: exploration, revealed: revealed,
                             language: language, veil: veil, vein: vein)
        coordinator.syncSeals(map, seals: seals, language: language)
        coordinator.syncHints(map, hints: riddleHints, language: language,
                              selectedId: selectedHintId)
        coordinator.syncSelectedRoute(map, route: selectedRoute, language: language)
        coordinator.syncSelection(map, selection: selection)
        coordinator.syncPlaces(map, pins: placePins, selectedId: selectedPlaceId, language: language)
        coordinator.framesWholeRoutes = framesWholeRoutes
        coordinator.applyPresetCameraIfNeeded(map, bounds: initialBounds)
        coordinator.applyInitialCameraIfNeeded(map, exploration: exploration)

        if let command = cameraCommand {
            coordinator.apply(command, to: map)
            // Clearing during the SwiftUI update pass is not allowed.
            DispatchQueue.main.async { cameraCommand = nil }
        }
        coordinator.reportVisibleMapRect(map)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    // MARK: - Coordinator

    final class Coordinator: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
        var onZoomLevelChange: ((MapZoomLevel) -> Void)?
        var onSelectTrip: ((UUID) -> Void)?
        var onSelectRoad: (([UUID]) -> Void)?
        var onSelectDiscovery: ((UUID) -> Void)?
        var onSelectHint: ((String) -> Void)?
        var onSelectPlace: ((UUID) -> Void)?
        var onSelectHome: (() -> Void)?
        var showsUserLocation = true
        /// Уже поставленные булавки мест — дифф по ним, а не по числу.
        private var installedPlaces: [AtlasPlacePin] = []
        private var installedPlaceLanguage: LanguageManager.Language?
        private var installedPlaceSelection: UUID?
        private var installedHome: CLLocationCoordinate2D?
        var onTapMap: ((CLLocationCoordinate2D) -> Void)?
        var onVisibleMapRectChange: ((MKMapRect) -> Void)?
        private var lastReportedMapRect: MKMapRect?
        private var appearance = AtlasMapAppearance()

        func syncAppearance(_ appearance: AtlasMapAppearance, on map: MKMapView) {
            guard self.appearance != appearance else { return }
            self.appearance = appearance
            pinsBuilt = false
            applyLevel(map, animated: false)
        }

        private weak var mapView: MKMapView?
        /// Хозяин карты — через него координатор достаёт штору.
        weak var host: MapHostController?

        /// Подписка на смену цвета линии маршрута (0.8.0).
        ///
        /// Рендерер жилки держит цвет СНИМКОМ (`RouteVeinRenderer.veinColor`):
        /// в `draw` его не переспрашивают, иначе на каждом кадре жеста шли бы
        /// чтения `UserDefaults`. Значит новый цвет доезжает не сам —
        /// переставить оверлей должен кто-то снаружи, и это здесь.
        private var routeLineObserver: NSObjectProtocol?

        override init() {
            super.init()
            routeLineObserver = NotificationCenter.default.addObserver(
                forName: .routeLineStyleChanged, object: nil, queue: .main
            ) { [weak self] _ in
                self?.refreshRouteLineColour()
            }
        }

        deinit {
            if let routeLineObserver {
                NotificationCenter.default.removeObserver(routeLineObserver)
            }
        }

        /// Переставить жилку и выбранный маршрут, чтобы MapKit спросил у них
        /// рендерер заново — вместе с новым снимком цвета. Экранной вуали
        /// хватает нового растра: цвет она берёт тем же снимком, когда его
        /// готовит.
        private func refreshRouteLineColour() {
            if let host, host.screenVeilAttached {
                // The geometry has not changed, so setLayer would return
                // before rebuilding the vector's colour snapshot.
                host.screenVeil.invalidate()
                return
            }
            guard let map = mapView else { return }
            for overlay in [installedVein, installedRoute].compactMap({ $0 })
            where map.overlays.contains(where: { $0 === overlay }) {
                map.removeOverlay(overlay)
                map.addOverlay(overlay, level: .aboveLabels)
            }
        }
        var fingers: FingerWatch?
        private var level: MapZoomLevel = .far
        private var didSetInitialCamera = false
        /// Камера уже стоит на рамке, данной снаружи (`initialBounds`). Тогда
        /// первый кадр по всем маршрутам — ПЕРЕЛЁТ, а не скачок: человек уже
        /// смотрит на карту, и мгновенная подмена места выглядит как сбой.
        private var didPresetCamera = false
        var framesWholeRoutes = false
        /// Язык и выбранная подсказка приходят из `@State` экрана, а не из
        /// вью-модели: пересборка по подписке берёт последние известные.
        var lastLanguage: LanguageManager.Language = .en
        var lastSelectedHintId: String?
        private var modelSubscription: AnyCancellable?
        private var resyncScheduled = false
        private weak var boundMap: MKMapView?
        private var cameraRetryScheduled = false

        private var installedTripIds: Set<UUID> = []
        private var installedRegionIds: Set<String> = []
        /// Регионы, где есть открытые километры (`FogVeilOverlay.visitedRegions`)
        /// — тот же набор, что красит заливку. Своего счёта подписи не ведут,
        /// поэтому отслеживают именно ЭТОТ набор, а не `installedRegionIds`
        /// (тот про поездки, а не про открытый слой).
        private var installedVisitedRegionIds: Set<String> = []
        private var installedVeil: FogVeilOverlay?
        private var installedVein: RouteVeinOverlay?
        private var installedRoute: RouteVeinOverlay?
        private var pinsBuilt = false
        /// Which trip the current pin set was built for.
        private var pinsSelection: UUID?
        private var selectedTripId: UUID?
        private var regionLabels: [RegionLabelAnnotation] = []
        private var exploration = MapExploration()
        private var installedLanguage: LanguageManager.Language?
        /// Единица у строки «N км» под именем региона: смена км → мили в
        /// профиле перерисовывает экран, но не меняет ни поездок, ни регионов,
        /// ни языка — без этой памяти подпись висела бы в старой единице до
        /// первого постороннего повода.
        private var installedUnit: DistanceUnit?
        /// Routes projected into map points once, for hit-testing. Converting
        /// every vertex of every trip through `MKMapView.convert` on each tap
        /// meant hundreds of thousands of view calls before a finger got an
        /// answer; map points are the same geometry with plain arithmetic.
        private var routePoints: [(id: UUID, points: [MKMapPoint], box: MKMapRect)] = []
        /// Последний открытый слой: экранная вуаль встаёт в дерево карты
        /// позже первой синхронизации данных и забирает его у координатора.
        private var lastRevealed = RevealedLayer.empty
        /// Печати и подсказки на карте — по id, чтобы дифф не трогал то, что
        /// уже стоит: пересозданная аннотация мигает и теряет свою анимацию.
        private var installedSealIds: Set<UUID> = []
        private var installedHintIds: Set<String> = []
        /// Последние круги подсказок: вуаль встаёт в дерево карты позже первой
        /// синхронизации и забирает их у координатора — как и слой открытого.
        private var lastHints: [RiddleHint] = []
        /// Подсказка, чья карточка открыта: её кольцо гравируется ярче
        /// (`FogVeilPainter.hintRingSelectedAlpha`).
        private var selectedHintId: String?
        /// Насколько мимо кольца можно попасть пальцем и всё-таки открыть
        /// карточку. Кольцо — волосяная линия в точку толщиной, и без запаса
        /// нажать по нему нельзя вовсе; 12 pt это половина канонной цели
        /// нажатия в 44 pt, то есть промах прощается, а соседняя дорога под
        /// кольцом остаётся своей.
        static let hintRingTouchPoints: CGFloat = 12
        /// Первая синхронизация печатей уже прошла. До неё «новых» печатей не
        /// бывает: открытие вкладки с двадцатью находками не должно давать
        /// двадцать прорезей подряд.
        private var sealsSynced = false
        private var revealLink: CADisplayLink?
        private var revealStartedAt: Date?
        private var revealCoordinate: CLLocationCoordinate2D?
        /// Печать, которая ещё не проступила: вью аннотации MapKit создаёт не в
        /// тот же кадр, что `addAnnotations`, и выставлять ей прозрачность
        /// сразу после добавления некому.
        private var pendingRevealSealId: UUID?
        /// Подсказки, стоящие на карте, — чтобы `updateHintLOD` на каждом
        /// кадре жеста не копировал `map.annotations` целиком (сотни печатей
        /// у зрелого аккаунта) ради трёх кругов.
        private var installedHints: [RiddleHintAnnotation] = []
        private var installedSealLanguage: LanguageManager.Language?
        private var installedHintLanguage: LanguageManager.Language?

        // MARK: Data

        /// Порядок, снизу вверх: вуаль на `.aboveLabels`, жилка сразу за ней
        /// на том же уровне, аннотации поверх всего.
        ///
        /// Заливок регионов под вуалью больше нет. Они рисовали коричневое
        /// полотно поперёк коридоров, которые вуаль только что прочистила, и
        /// две подсказки про территорию гасили друг друга; вуаль и так
        /// говорит, что открыто, а что нет.
        func syncData(
            _ map: MKMapView,
            exploration: MapExploration,
            revealed: RevealedLayer,
            language: LanguageManager.Language,
            veil: FogVeilOverlay?,
            vein: RouteVeinOverlay?
        ) {
            mapView = map
            self.exploration = exploration

            let regionIds = Set(exploration.regions.map(\.id))
            let regionsChanged = regionIds != installedRegionIds
            if regionsChanged { installedRegionIds = regionIds }

            // При живой экранной вуали оверлеев тумана и жилки на карте нет
            // вовсе: они лежали бы ПОД ней, то есть рисовались бы второй раз
            // и невидимо. Вуаль рисует и то и другое в свой растр.
            lastRevealed = revealed
            let screenVeil = host?.screenVeilAttached == true

            if installedVeil !== veil {
                map.removeOverlays(map.overlays.compactMap { $0 as? FogVeilOverlay })
                if let veil, !screenVeil { map.addOverlay(veil, level: .aboveLabels) }
                installedVeil = veil
                // Круги подсказок переезжают на новый оверлей вместе с ним:
                // плиточный рендерер — откат, и картинку он обязан рисовать
                // ту же самую.
                veil?.hints = veilHints(lastHints, selectedId: selectedHintId)
                if screenVeil { host?.setRevealedLayer(revealed) }
            }

            if installedVein !== vein {
                map.removeOverlays(map.overlays.compactMap {
                    ($0 as? RouteVeinOverlay)?.style == .network ? $0 : nil
                })
                if let vein, !screenVeil { map.addOverlay(vein, level: .aboveLabels) }
                installedVein = vein
            }

            // Trip pins — which of them are shown depends on the zoom, so the
            // data change only invalidates the set and `syncTripPins` decides.
            let tripIds = Set(exploration.trips.map(\.id))
            let tripsChanged = tripIds != installedTripIds
            if tripsChanged {
                installedTripIds = tripIds
                pinsBuilt = false
                map.removeAnnotations(map.annotations.filter { $0 is TripPinAnnotation })
                routePoints = exploration.trips.compactMap { trip in
                    guard trip.route.count > 1 else { return nil }
                    let points = trip.route.map { MKMapPoint($0) }
                    var box = MKMapRect(origin: points[0], size: MKMapSize(width: 0, height: 0))
                    for point in points.dropFirst() {
                        box = box.union(MKMapRect(origin: point, size: MKMapSize(width: 0, height: 0)))
                    }
                    return (trip.id, points, box)
                }
            }

            // Регионы, где есть открытые километры — тот же набор, что уже
            // красит заливку (`FogVeilOverlay.visitedRegions`), не второй.
            let visitedRegionIds = veil?.visitedRegions ?? []
            let visitedChanged = visitedRegionIds != installedVisitedRegionIds

            // City dots and region labels are derived data, and `updateUIView`
            // runs on every published change — a selection, a camera command.
            // Rebuilding these arrays each time was pure allocation.
            let unit = DistanceUnit.current
            if tripsChanged || regionsChanged || visitedChanged
                || language != installedLanguage || unit != installedUnit {
                installedLanguage = language
                installedUnit = unit
                installedVisitedRegionIds = visitedRegionIds
                // Только посещённые регионы. Подписи стоят на карте ВСЕГДА с
                // этого момента: масштаб решает не добавление/удаление, а
                // видимость каждой (`updateLabelVisibility`), как у
                // `installedHints`. Стран здесь больше нет — их подписи и
                // контуры убраны 17 сентября вместе с границами.
                regionLabels = RegionLabelModel.regionLabels(
                    regions: RegionAtlas.shared.regions, revealed: revealed,
                    visitedRegionIds: visitedRegionIds, unit: unit, language: language
                )
                // The annotations on screen are stale copies of what just
                // changed underneath them.
                map.removeAnnotations(
                    map.annotations.filter { $0 is RegionLabelAnnotation })
                map.addAnnotations(regionLabels)
                updateLabelVisibility(map)
            }
            applyLevel(map, animated: false)
        }

        /// The selected trip's own line, laid over the fog, with a dot at each
        /// end — the line says which roads, never which way round.
        func syncSelectedRoute(_ map: MKMapView, route: RouteVeinOverlay?, language: LanguageManager.Language) {
            guard installedRoute !== route else { return }
            map.removeOverlays(map.overlays.compactMap {
                ($0 as? RouteVeinOverlay)?.style == .selected ? $0 : nil
            })
            map.removeAnnotations(map.annotations.filter { $0 is RouteEndpointAnnotation })
            installedRoute = route
            guard let route, let line = route.polylines(for: .fine).first,
                  line.pointCount > 1 else {
                if host?.screenVeilAttached == true { host?.screenVeil.setSelectedRoute(nil) }
                return
            }

            if host?.screenVeilAttached == true {
                host?.screenVeil.setSelectedRoute(line)
            } else {
                map.addOverlay(route, level: .aboveLabels)
            }
            let points = line.points()
            map.addAnnotations([
                RouteEndpointAnnotation(
                    coordinate: points[0].coordinate, isStart: true,
                    title: AppStrings.mapRouteStart(language)
                ),
                RouteEndpointAnnotation(
                    coordinate: points[line.pointCount - 1].coordinate, isStart: false,
                    title: AppStrings.mapRouteFinish(language)
                ),
            ])
        }

        /// Выбранный регион на карте больше НЕ обводится: контур — это
        /// игровая карта территорий, а туман границ не рисует. Остаётся пин
        /// выбранной поездки.
        func syncSelection(_ map: MKMapView, selection: MyMapViewModel.Selection?) {
            let newTrip: UUID?
            if case .trip(let id) = selection { newTrip = id } else { newTrip = nil }
            if newTrip != selectedTripId {
                selectedTripId = newTrip
                // `syncTripPins` rebuilds the set for the new selection, which
                // also settles the clustering: a clustered pin has no view, so
                // painting the selected look onto one was a no-op and the trip
                // you opened stayed buried in a «9» badge.
                applyLevel(map, animated: true)
            }
        }

        // MARK: Печати и подсказки

        /// Печати — дифф по id, а не «снять всё и поставить заново».
        ///
        /// Пересозданная аннотация мигает, теряет своё место в кластере и
        /// начинает анимацию появления заново — то есть каждое
        /// `.discoveriesChanged` выглядело бы как двадцать новых находок.
        /// Свои места на карте (S8). Дифф по СОДЕРЖИМОМУ булавок, а не по
        /// их числу: смена периода не меняет список мест — она меняет их
        /// цвет и подпись, и счётчик такую подмену не заметил бы (то же
        /// правило, что у ниток `PlacesMapView.routesMatch`).
        func syncPlaces(_ map: MKMapView, pins: [AtlasPlacePin], selectedId: UUID?,
                        language: LanguageManager.Language) {
            let selectionChanged = selectedId != installedPlaceSelection
            guard pins != installedPlaces || language != installedPlaceLanguage || selectionChanged
            else { return }
            if pins != installedPlaces || language != installedPlaceLanguage {
                map.removeAnnotations(map.annotations.filter { $0 is AtlasPlaceAnnotation })
                map.addAnnotations(pins.map { AtlasPlaceAnnotation(pin: $0, language: language) })
            }
            installedPlaces = pins
            installedPlaceLanguage = language
            installedPlaceSelection = selectedId
            for case let annotation as AtlasPlaceAnnotation in map.annotations {
                guard let view = map.view(for: annotation) as? PlacePinView else { continue }
                paint(view, with: annotation, selectedId: selectedId)
            }
        }

        /// Метка дома (0.8.2). КРУГА ЗОНЫ здесь нет нарочно: мглу «Атласа»
        /// рисует Metal-вуаль ПОВЕРХ карты, и оверлей круга лёг бы под неё —
        /// человек видел бы его то ли есть, то ли нет, в зависимости от
        /// выбранного стиля. Радиус выбирают на экране дома, и круг живёт
        /// там же, на своей карте без тумана.
        func syncHome(_ map: MKMapView, home: CLLocationCoordinate2D?) {
            let same = installedHome?.latitude == home?.latitude
                && installedHome?.longitude == home?.longitude
            guard !same else { return }
            installedHome = home
            map.removeAnnotations(map.annotations.filter { $0 is HomeAnnotation })
            guard let home else { return }
            map.addAnnotation(HomeAnnotation(coordinate: home))
        }

        /// Один и тот же код красит булавку и при создании вида, и при смене
        /// выбора: два места, решающих, как она выглядит, разошлись бы на
        /// первом же переиспользовании вида.
        func paint(_ view: PlacePinView, with annotation: AtlasPlaceAnnotation, selectedId: UUID?) {
            view.setKind(annotation.pin.inPeriod ? .place : .outOfPeriod)
            // Подпись — ТОЛЬКО у выбранной булавки (владелец, 26 сен).
            // Доска S8 рисовала её всегда, и на живой карте это дало два
            // изъяна сразу: «Геленджик» нашей подписью лёг поверх
            // «Gelendzhik» самой карты — одно и то же слово дважды, — а
            // остальные чипы заняли карту прежде, чем человек о них
            // попросил. Точка отвечает на «где», имя — на «что», и второй
            // вопрос задают нажатием.
            view.setSelectedAppearance(annotation.pin.id == selectedId,
                                       name: annotation.pin.name ?? annotation.unnamed,
                                       detail: annotation.dateText,
                                       alwaysLabelled: false)
        }

        func syncSeals(_ map: MKMapView, seals: [Discovery], language: LanguageManager.Language) {
            let ids = Set(seals.map(\.id))
            // Смена языка переписывает подпись для VoiceOver — она лежит в
            // самой аннотации, и обновить её можно только новой.
            let languageChanged = language != installedSealLanguage
            guard ids != installedSealIds || languageChanged else { return }

            let existing = map.annotations.compactMap { $0 as? SealAnnotation }
            let gone = existing.filter { languageChanged || !ids.contains($0.id) }
            map.removeAnnotations(gone)
            let kept = Set(existing.filter { !gone.contains($0) }.map(\.id))
            let added = seals
                .filter { !kept.contains($0.id) }
                .map {
                    SealAnnotation(
                        discovery: $0,
                        accessibilityText: DiscoveryCopy.accessibility(for: $0, language))
                }
            map.addAnnotations(added)

            // ПЕРВАЯ синхронизация ничего не «проявляет»: открытие вкладки с
            // двадцатью находками дало бы двадцать прорезей подряд.
            let isFresh = sealsSynced && !languageChanged
            installedSealIds = ids
            installedSealLanguage = language
            sealsSynced = true
            guard isFresh, let fresh = added.first else { return }
            beginReveal(of: fresh, on: map)
        }

        /// Подсказки — тем же диффом. Круг и строка меняются только вместе с
        /// набором загадок или языком.
        func syncHints(
            _ map: MKMapView, hints: [RiddleHint], language: LanguageManager.Language,
            selectedId: String? = nil
        ) {
            // Круги — в туман, и не по диффу имён: их геометрия меняется
            // вместе со списком, а вуаль сама решит, перерисовываться ли.
            lastHints = hints
            selectedHintId = selectedId
            if let host, host.screenVeilAttached {
                host.screenVeil.setHints(hints, selectedId: selectedId)
            }
            if let veil = installedVeil {
                let circles = veilHints(hints, selectedId: selectedId)
                if veil.hints != circles {
                    veil.hints = circles
                    // Плиточный откат сам о смене данных не узнаёт: у оверлея
                    // не поменялась ни одна из тех вещей, на которые MapKit
                    // смотрит.
                    map.renderer(for: veil)?.setNeedsDisplay()
                }
            }

            let ids = Set(hints.map(\.id))
            guard ids != installedHintIds || language != installedHintLanguage else { return }
            installedHintIds = ids
            installedHintLanguage = language
            map.removeAnnotations(installedHints)
            // Ближайший к открытому — первым: при столкновении двух подсказок
            // с одинаковым приоритетом MapKit оставляет ту, что пришла раньше,
            // и порядок здесь это и есть ответ «кто важнее». Сам порядок
            // задаёт `RiddleHint.plan` (по расстоянию до открытого).
            let annotations = hints.map {
                RiddleHintAnnotation(hint: $0, line: RiddleCopy.line(for: $0.type, language))
            }
            installedHints = annotations
            map.addAnnotations(annotations)
            updateHintLOD(map)
        }

        /// Круги для плиточного ОТКАТА — в точках карты, как их ждёт кисть.
        private func veilHints(
            _ hints: [RiddleHint], selectedId: String?
        ) -> [FogVeilPainter.EngravedHint] {
            hints.map { hint in
                let metre = MKMapPointsPerMeterAtLatitude(hint.centre.latitude)
                let centre = MKMapPoint(hint.centre)
                return FogVeilPainter.EngravedHint(
                    centre: CGPoint(x: centre.x, y: centre.y),
                    radius: CGFloat(hint.radiusMetres * metre),
                    selected: hint.id == selectedId)
            }
        }

        /// Подсказка под пальцем — сам значок или её кольцо.
        ///
        /// Два вопроса подряд, и порядок не случаен: значок это цель, по
        /// которой целятся, а кольцо — то, до чего человек дотягивается, когда
        /// значка на экране нет (`HintBadgeLOD.none`) или когда палец лёг на
        /// саму линию. Кольца на `.far` не существует вовсе
        /// (`FogVeilPainter.showsHints`), и нажимать там не по чему: невидимая
        /// цель хуже отсутствующей.
        func hint(at point: CGPoint, on map: MKMapView) -> RiddleHintAnnotation? {
            guard !installedHints.isEmpty else { return nil }
            for hint in installedHints {
                guard let view = map.view(for: hint) as? RiddleHintView, !view.isHidden
                else { continue }
                if view.frame.insetBy(dx: -6, dy: -6).contains(point) { return hint }
            }
            guard map.bounds.width > 0, map.visibleMapRect.size.width > 0 else { return nil }
            let zoomScale = MKZoomScale(Double(map.bounds.width) / map.visibleMapRect.size.width)
            guard zoomScale > 0, zoomScale.isFinite,
                  FogVeilPainter.showsHints(lod: FogVeilRenderer.lod(for: zoomScale))
            else { return nil }
            let metresPerPoint = map.metersPerScreenPoint
            guard metresPerPoint > 0, metresPerPoint.isFinite else { return nil }
            var best: (hint: RiddleHintAnnotation, off: CGFloat)?
            for hint in installedHints {
                let centre = map.convert(hint.coordinate, toPointTo: map)
                let radius = CGFloat(hint.radiusMetres / metresPerPoint)
                let off = abs(hypot(point.x - centre.x, point.y - centre.y) - radius)
                guard off <= Self.hintRingTouchPoints else { continue }
                if best == nil || off < best!.off { best = (hint, off) }
            }
            return best?.hint
        }

        /// Что видно у подсказки на этом масштабе — значок со строкой, один
        /// значок или ничего (`HintBadgeLOD`).
        ///
        /// Зовётся и когда камера встала, и на каждом кадре жеста: круг живёт
        /// в метрах, значок — в точках экрана, и «что от него видно» меняется
        /// прямо под пальцем. Цена — три аннотации и одно деление.
        func updateHintLOD(_ map: MKMapView) {
            let metresPerPoint = map.metersPerScreenPoint
            guard metresPerPoint > 0, metresPerPoint.isFinite else { return }
            for hint in installedHints {
                guard let view = map.view(for: hint) as? RiddleHintView else { continue }
                let diameter = CGFloat(hint.radiusMetres * 2 / metresPerPoint)
                // Присваиваем всегда: вью сама решает, что менять, и заодно
                // возвращает на место то, что MapKit показал по-своему.
                view.lod = HintBadgeLOD.level(diameterPt: diameter)
            }
        }

        /// Видна ли подпись региона/страны на этом масштабе — считает карта
        /// (bbox из бандла в точках экрана) и ставит сюда на каждом кадре
        /// жеста, по уже стоящему списку, тем же приёмом, что `updateHintLOD`.
        func updateLabelVisibility(_ map: MKMapView) {
            guard map.bounds.width > 0, map.visibleMapRect.size.width > 0 else { return }
            let zoomScale = MKZoomScale(Double(map.bounds.width) / map.visibleMapRect.size.width)
            guard zoomScale > 0, zoomScale.isFinite else { return }
            let dot = userDotCentre(map)

            // Булавки мест — тем же проходом и по тому же правилу, что
            // подписи: видимость решает масштаб, а ставится она каждый кадр.
            let placesOn = Self.placesVisible(span: map.region.span.latitudeDelta)
            for annotation in map.annotations where annotation is AtlasPlaceAnnotation {
                (map.view(for: annotation) as? PlacePinView)?.visible = placesOn
            }

            for label in regionLabels {
                guard let view = map.view(for: label) as? RegionLabelView else { continue }
                let side = label.bounds.minSidePt(zoomScale: zoomScale)
                let frame = labelFrame(of: view, at: label.coordinate, on: map)
                view.visible = RegionLabelLOD.level(bboxMinSidePt: side)
                    && !RegionLabelLOD.yieldsToUserDot(labelFrame: frame, userDotCentre: dot)
                    && !RegionLabelLOD.yieldsToStatusBar(labelFrame: frame,
                                                         safeTop: map.safeAreaInsets.top)
            }

        }

        /// Синяя точка «я здесь» в точках экрана — или `nil`, если её нет на
        /// карте вовсе. Местоположения может не быть (не спросили, отказали,
        /// первый фикс ещё не пришёл), и тогда уступать нечему.
        private func userDotCentre(_ map: MKMapView) -> CGPoint? {
            guard map.showsUserLocation, let location = map.userLocation.location else {
                return nil
            }
            return map.convert(location.coordinate, toPointTo: map)
        }


        private func labelFrame(
            of view: RegionLabelView, at coordinate: CLLocationCoordinate2D, on map: MKMapView
        ) -> CGRect {
            let size = view.bounds.size
            guard size.width > 0, size.height > 0 else { return .zero }
            let centre = map.convert(coordinate, toPointTo: map)
            return CGRect(
                x: centre.x - size.width / 2 + view.centerOffset.x,
                y: centre.y - size.height / 2 + view.centerOffset.y,
                width: size.width, height: size.height)
        }

        /// Местоположение поехало — подписи пересчитываются, даже если камера
        /// стоит. Иначе имя края, уступившее синей точке, не вернулось бы, пока
        /// человек не тронет карту пальцем.
        func mapView(_ mapView: MKMapView, didUpdate userLocation: MKUserLocation) {
            updateLabelVisibility(mapView)
        }

        // MARK: «Печать проступает»

        /// Новая печать на открытом «Атласе»: прорезь в тумане 0 → 120 м за
        /// 0.6 с и медальон из прозрачности.
        ///
        /// Прорезь режет ВУАЛЬ МАСКОЙ (`VeilRevealMask`), а не перерисовывает
        /// растр: перерисовка — это восемь мегабайт за кадр, то есть
        /// полсекунды стоящей карты вместо анимации. Reduce Motion получает
        /// готовый результат сразу.
        private func beginReveal(of seal: SealAnnotation, on map: MKMapView) {
            let reduceMotion = UIAccessibility.isReduceMotionEnabled
            pendingRevealSealId = reduceMotion ? nil : seal.id
            if !reduceMotion, let view = map.view(for: seal) {
                pendingRevealSealId = nil
                fadeIn(view)
            }
            guard !reduceMotion, let host, host.screenVeilAttached else { return }
            revealCoordinate = seal.coordinate
            revealStartedAt = Date()
            revealLink?.invalidate()
            let link = CADisplayLink(target: self, selector: #selector(stepReveal))
            link.add(to: .main, forMode: .common)
            revealLink = link
        }

        /// Медальон проступает вместе с прорезью — тем же временем.
        func fadeIn(_ view: MKAnnotationView) {
            view.alpha = 0
            UIView.animate(withDuration: SealRevealAnimation.duration) { view.alpha = 1 }
        }

        @objc private func stepReveal() {
            guard let host, host.screenVeilAttached,
                  let started = revealStartedAt, let coordinate = revealCoordinate else {
                endReveal()
                return
            }
            let elapsed = Date().timeIntervalSince(started)
            host.screenVeil.setReveal(
                coordinate: coordinate,
                progress: SealRevealAnimation.progress(elapsed: elapsed, reduceMotion: false),
                metres: SealRevealAnimation.radiusMetres
            )
            if SealRevealAnimation.isDone(elapsed: elapsed, reduceMotion: false) { endReveal() }
        }

        /// Прорезь снимается ВСЕГДА, даже когда анимацию прервали уходом с
        /// экрана: оставленная маска — это дыра в тумане, которую ничто больше
        /// не закроет.
        private func endReveal() {
            revealLink?.invalidate()
            revealLink = nil
            revealStartedAt = nil
            revealCoordinate = nil
            host?.screenVeil.setReveal(coordinate: nil, progress: 0)
        }

        // MARK: Zoom level

        private func applyLevel(_ map: MKMapView, animated: Bool) {
            // Подписей ГОРОДОВ у нас больше нет вовсе (владелец, 26 сен):
            // «Геленджик» нашим слоем ложился поверх «Gelendzhik», который
            // рисует сама Apple. Имена городов знает карта — на всех языках и
            // без нашей помощи. Подписи РЕГИОНОВ остались: они говорят «я тут
            // был» и несут километры, чего у карты нет; масштаб решает
            // `updateLabelVisibility` — каждая подпись сама, по своему bbox.

            syncTripPins(map)
        }

        /// The 0.8.1 map shows actual trip photos. Roads themselves remain
        /// tappable, so trips without photos need no duplicate glyph pins.
        private func syncTripPins(_ map: MKMapView) {
            guard !pinsBuilt || pinsSelection != selectedTripId else { return }
            pinsBuilt = true
            pinsSelection = selectedTripId

            map.removeAnnotations(map.annotations.filter { $0 is TripPinAnnotation })
            guard appearance.showsPhotos else { return }
            let shown = selectedTripId.map { id in exploration.trips.filter { $0.id == id } }
                ?? exploration.trips
            map.addAnnotations(shown.filter { $0.photoFilename != nil }.map {
                TripPinAnnotation(coordinate: $0.coordinate, tripId: $0.id,
                                  photoFilename: $0.photoFilename)
            })
        }

        // MARK: Обновление в обход SwiftUI

        /// Карта «Атласа» слушает вью-модель НАПРЯМУЮ, а не только через
        /// `updateUIViewController`.
        ///
        /// Замер 26 сентября (`-trace-camera`): за весь сценарий «открыть
        /// вкладку → выбрать период → нажать регион» SwiftUI позвал
        /// `updateUIViewController` РОВНО ДВА РАЗА, оба на старте, — при шести
        /// прогонах `body` и при том, что `makeUIViewController` отработал
        /// дважды на один координатор. То есть узел представления живёт, а
        /// обновления до него не доходят: камера не едет к региону («нажал
        /// Адыгею — унесло куда-то вникуда»), слой периода не приезжает
        /// («свой период нифига не фильтрует»), туман остаётся стартовым.
        /// Проверено по одной переменной, что дело НЕ в `WindowLayoutReader`,
        /// НЕ в `.hideAppTabBar` и НЕ в равенстве значений (токен-UUID на
        /// каждый `body` ничего не изменил).
        ///
        /// Поэтому карта берёт состояние сама. Подписка ставится один раз;
        /// `objectWillChange` приходит ДО записи, поэтому чтение отложено на
        /// следующий виток главного актёра — там значение уже лежит. Склейка
        /// одним флагом: пул и пересчёт периода шлют пачку уведомлений.
        func bindViewModel(map: MKMapView, viewModel: MyMapViewModel = .shared) {
            // Карта берётся ПОСЛЕДНЯЯ увиденная, а не та, что была при первой
            // подписке: `makeUIViewController` отрабатывает дважды, и первый
            // контроллер SwiftUI выбрасывает вместе с его `MKMapView`.
            // Подписка на выброшенную карту чинила бы невидимое.
            boundMap = map
            guard modelSubscription == nil else { return }
            modelSubscription = viewModel.objectWillChange.sink { [weak self] _ in
                guard let self, !self.resyncScheduled else { return }
                self.resyncScheduled = true
                Task { @MainActor [weak self] in
                    // Флаг снимается ПЕРВОЙ строкой: любой ранний выход ниже
                    // иначе заклинивает подписку навсегда.
                    guard let self else { return }
                    self.resyncScheduled = false
                    guard let map = self.boundMap else { return }
                    self.resync(map: map, viewModel: viewModel)
                }
            }
        }

        @MainActor
        private func resync(map: MKMapView, viewModel vm: MyMapViewModel) {
            // Вид карты — ПЕРВЫМ: палитра решает, чем рисуется всё
            // остальное, и приехать после тумана она не имеет права.
            host?.setAppearance(vm.appearance)
            syncAppearance(vm.appearance, on: map)
            map.showsUserLocation = showsUserLocation
            syncData(map, exploration: vm.displayExploration, revealed: vm.displayRevealed,
                     language: lastLanguage,
                     veil: MyMapView.showsVeil ? vm.displayFogVeil : nil, vein: vm.displayRouteVein)
            syncSeals(map, seals: vm.seals, language: lastLanguage)
            syncHints(map, hints: vm.riddleHints, language: lastLanguage,
                      selectedId: lastSelectedHintId)
            syncSelectedRoute(map, route: vm.selectedRoute, language: lastLanguage)
            syncSelection(map, selection: vm.selection)
            syncPlaces(map, pins: vm.displayPlacePins, selectedId: vm.selectedPlaceId, language: lastLanguage)
            syncHome(map, home: vm.displayHomePin)
            applyInitialCameraIfNeeded(map, exploration: vm.displayExploration)
            if let command = vm.cameraCommand {
                apply(command, to: map)
                // Вне прохода обновления SwiftUI — обнулять можно прямо здесь.
                vm.cameraCommand = nil
            }
        }

        // MARK: Camera

        /// The initial camera must not be applied while the map still has a
        /// zero frame (setRegion on an unlaid-out MKMapView lands at a broken
        /// zoom). SwiftUI gives no post-layout callback for representables,
        /// so retry shortly.
        /// Рамка, данная снаружи, — ОДИН раз и только пока данных нет.
        func applyPresetCameraIfNeeded(_ map: MKMapView, bounds: GeoBounds?) {
            guard let bounds, !didPresetCamera, !didSetInitialCamera else { return }
            guard map.frame.width > 0 else {
                if !cameraRetryScheduled {
                    cameraRetryScheduled = true
                    Task { @MainActor [weak self, weak map] in
                        try? await Task.sleep(nanoseconds: 80_000_000)
                        guard let self, let map else { return }
                        self.cameraRetryScheduled = false
                        self.applyPresetCameraIfNeeded(map, bounds: bounds)
                    }
                }
                return
            }
            didPresetCamera = true
            map.setVisibleMapRect(
                bounds.mapRect,
                edgePadding: MapCameraCommand.Padding.overview.insets(
                    safeArea: map.safeAreaInsets, size: map.bounds.size),
                animated: false
            )
        }

        func applyInitialCameraIfNeeded(_ map: MKMapView, exploration: MapExploration) {
            guard !didSetInitialCamera, !exploration.isEmpty else { return }
            let covered = framesWholeRoutes
                ? GeoBounds(coveringRoutes: exploration.trips.map(\.route))
                : AtlasFirstFrame.bounds(middles: exploration.trips.map(\.coordinate),
                                         routes: exploration.trips.map(\.route))
            guard let bounds = covered else { return }

            guard map.frame.width > 0 else {
                if !cameraRetryScheduled {
                    cameraRetryScheduled = true
                    Task { @MainActor [weak self, weak map] in
                        try? await Task.sleep(nanoseconds: 80_000_000)
                        guard let self, let map else { return }
                        self.cameraRetryScheduled = false
                        self.applyInitialCameraIfNeeded(map, exploration: exploration)
                    }
                }
                return
            }

            didSetInitialCamera = true
            map.setVisibleMapRect(
                bounds.mapRect,
                edgePadding: MapCameraCommand.Padding.overview.insets(
                    safeArea: map.safeAreaInsets, size: map.bounds.size),
                animated: didPresetCamera
            )
        }

        func apply(_ command: MapCameraCommand, to map: MKMapView) {
            switch command {
            case .fit(let bounds, let padding):
                didSetInitialCamera = true
                map.setUserTrackingMode(.none, animated: false)
                let insets = padding.insets(safeArea: map.safeAreaInsets, size: map.bounds.size)
                map.setVisibleMapRect(bounds.mapRect, edgePadding: insets, animated: true)
            case .userLocation:
                didSetInitialCamera = true
                if let location = map.userLocation.location {
                    let bounds = GeoBounds(around: location.coordinate, metres: 3_000)
                    map.setVisibleMapRect(
                        bounds.mapRect,
                        edgePadding: MapCameraCommand.Padding.trip.insets(
                            safeArea: map.safeAreaInsets, size: map.bounds.size),
                        animated: true)
                } else {
                    map.setUserTrackingMode(.follow, animated: true)
                }
            }
        }

        // MARK: Delegate

        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            // Вуаль НИКОГДА не приглушается: приглушённый туман — это снова
            // полупрозрачная вуаль, ради снятия которой всё и затевалось.
            if let veil = overlay as? FogVeilOverlay {
                return FogVeilRenderer(veil: veil)
            }
            if let vein = overlay as? RouteVeinOverlay {
                return RouteVeinRenderer(vein: vein)
            }
            return MKOverlayRenderer(overlay: overlay)
        }

        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            switch annotation {
            case is MKUserLocation:
                return nil
            case let cluster as MKClusterAnnotation:
                // Горсть печатей и горсть поездок — разные кластеры: у первой
                // тёмный медальон с цветом вида, у второй белый пин.
                if cluster.memberAnnotations.contains(where: { $0 is SealAnnotation }) {
                    return mapView.dequeueReusableAnnotationView(
                        withIdentifier: SealClusterView.reuseID, for: cluster)
                }
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: TripClusterView.reuseID, for: cluster)
                return view
            case let label as RegionLabelAnnotation:
                return mapView.dequeueReusableAnnotationView(
                    withIdentifier: RegionLabelView.reuseID, for: label)
            case let endpoint as RouteEndpointAnnotation:
                return mapView.dequeueReusableAnnotationView(
                    withIdentifier: RouteEndpointView.reuseID, for: endpoint)
            case let seal as SealAnnotation:
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: SealView.reuseID, for: seal)
                if pendingRevealSealId == seal.id {
                    pendingRevealSealId = nil
                    fadeIn(view)
                }
                return view
            case is HomeAnnotation:
                return mapView.dequeueReusableAnnotationView(
                    withIdentifier: HomePinView.reuseID, for: annotation)
            case let place as AtlasPlaceAnnotation:
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: PlacePinView.reuseID, for: place)
                if let pin = view as? PlacePinView {
                    paint(pin, with: place, selectedId: installedPlaceSelection)
                }
                // Своё имя, а не `place_pin` вкладки «Места»: её карта живёт в дереве
                // и тогда, когда открыт «Атлас», и тест попадал в её невидимую булавку.
                view.accessibilityIdentifier = "atlas_place_pin"
                return view
            case let hint as RiddleHintAnnotation:
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: RiddleHintView.reuseID, for: hint) as? RiddleHintView
                let metresPerPoint = mapView.metersPerScreenPoint
                if metresPerPoint > 0, metresPerPoint.isFinite {
                    view?.lod = HintBadgeLOD.level(
                        diameterPt: CGFloat(hint.radiusMetres * 2 / metresPerPoint))
                }
                return view
            case let pin as TripPinAnnotation:
                let view = mapView.dequeueReusableAnnotationView(
                    withIdentifier: TripPinView.reuseID, for: pin) as? TripPinView
                view?.setSelectedAppearance(pin.tripId == selectedTripId)
                return view
            default:
                return nil
            }
        }

        /// MapKit's own selection is not used to drive anything: it fired for
        /// clusters but never for trip pins on this SDK — the pin highlighted
        /// and nothing opened. One tap handler below decides everything
        /// instead, so behaviour does not depend on which selection callback
        /// the current iOS happens to send. This just clears MapKit's state so
        /// no annotation stays stuck in its selected look.
        func mapView(_ mapView: MKMapView, didSelect annotation: MKAnnotation) {
            mapView.deselectAnnotation(annotation, animated: false)
        }

        func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
            guard let annotation = view.annotation else { return }
            mapView.deselectAnnotation(annotation, animated: false)
        }

        // MARK: Экранная вуаль

        /// Вуаль встала в дерево карты: снимаем оверлеи тумана и жилки (иначе
        /// одно и то же рисуется дважды и невидимо) и отдаём ей данные.
        func screenVeilTookOver(_ host: MapHostController) {
            let map = host.map
            map.removeOverlays(map.overlays.filter {
                $0 is FogVeilOverlay || ($0 as? RouteVeinOverlay)?.style == .network
            })
            host.setRevealedLayer(lastRevealed)
            host.screenVeil.setHints(lastHints, selectedId: selectedHintId)
            if let route = installedRoute, let line = route.polylines(for: .fine).first {
                map.removeOverlays(map.overlays.compactMap {
                    ($0 as? RouteVeinOverlay)?.style == .selected ? $0 : nil
                })
                host.screenVeil.setSelectedRoute(line)
            }
            host.screenVeil.startTracking(tail: 1.5)
        }

        /// Вуаль ушла с экраном: туман возвращается плиточному рендереру,
        /// иначе карта осталась бы голой.
        func screenVeilStoodDown(_ host: MapHostController) {
            let map = host.map
            if let veil = installedVeil, !map.overlays.contains(where: { $0 is FogVeilOverlay }) {
                map.addOverlay(veil, level: .aboveLabels)
            }
            if let vein = installedVein, !map.overlays.contains(where: {
                ($0 as? RouteVeinOverlay)?.style == .network
            }) {
                map.addOverlay(vein, level: .aboveLabels)
            }
            if let route = installedRoute, !map.overlays.contains(where: {
                ($0 as? RouteVeinOverlay)?.style == .selected
            }) {
                map.addOverlay(route, level: .aboveLabels)
            }
        }

        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            guard let host, host.screenVeilAttached else { return }
            host.screenVeil.startTracking()
            host.fogMetal.startTracking()
        }

        func mapViewDidChangeVisibleRegion(_ mapView: MKMapView) {
            // Значок подсказки живёт в точках экрана, а круг под ним — в
            // метрах: «что от значка видно» меняется прямо под пальцем, и
            // ждать `regionDidChange` нельзя — именно так три «?» и съезжались
            // в кучу посреди щипка. Подпись региона/страны живёт в точках
            // экрана тем же приёмом — bbox из бандла, а не сама карта, растёт
            // и сжимается вместе с ней.
            updateHintLOD(mapView)
            updateLabelVisibility(mapView)
            guard let host, host.screenVeilAttached else { return }
            // Ловит движения, начавшиеся без `regionWillChange` (программный
            // полёт камеры): `startTracking` заводит `CADisplayLink`, если его
            // нет, и продлевает хвост, если есть.
            host.screenVeil.startTracking()
            host.fogMetal.startTracking()
            // И ПРИВЯЗЫВАЕМСЯ ПРЯМО ЗДЕСЬ, а не ждём своего тика.
            //
            // Здесь MapKit только что назвал новую камеру, и его плитки поедут
            // в транзакции ЭТОГО витка главного цикла. Тик `CADisplayLink` —
            // другой момент кадра, и всё, что нарисовано по камере, взятой в
            // нём, отстаёт от карты на кадр: на жесте это видно как «туман и
            // надписи плывут вместе с пальцем» (владелец на устройстве,
            // 26 сен). Прежняя редакция этого комментария объясняла, почему
            // `sync` здесь НЕ нужен («тот же кадр сделает `CADisplayLink`»), —
            // и была неверна. Двойной работы нет: `redrawIfNeeded` и `sync`
            // на неизменившейся камере считают то же самое и стоят десятки
            // микросекунд, а расхождение стоило всей плавности.
            host.fogMetal.followCamera()
            host.screenVeil.sync(map: mapView)
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            reportVisibleMapRect(mapView)
            if let host, host.screenVeilAttached {
                // Камера встала — один ЧЁТКИЙ кадр под новый масштаб.
                host.screenVeil.extendTracking(tail: 0.6)
                host.screenVeil.sync(map: mapView)
                host.screenVeil.maybeRender(map: mapView, settled: true)
                // Металу заказывать нечего: он и так рисует каждый кадр, ему
                // нужен только хвост — доехать инерцию и погаснуть.
                host.fogMetal.extendTracking(tail: 0.6)
            }
            updateHintLOD(mapView)
            updateLabelVisibility(mapView)
            let newLevel = MapZoomLevel.of(mapView.region.span.latitudeDelta)
            guard newLevel != level else { return }
            level = newLevel
            applyLevel(mapView, animated: true)
            onZoomLevelChange?(newLevel)
        }

        func reportVisibleMapRect(_ map: MKMapView) {
            let rect = map.visibleMapRect
            guard rect.width > 0, rect.height > 0 else { return }
            if let lastReportedMapRect,
               lastReportedMapRect.origin.x == rect.origin.x,
               lastReportedMapRect.origin.y == rect.origin.y,
               lastReportedMapRect.size.width == rect.size.width,
               lastReportedMapRect.size.height == rect.size.height { return }
            lastReportedMapRect = rect
            DispatchQueue.main.async { [weak self] in
                self?.onVisibleMapRectChange?(rect)
            }
        }

        // MARK: Tap

        /// The single entry point for every tap on the map: pin, cluster, or
        /// the territory behind them. Doing the hit test here rather than
        /// splitting it between this recogniser and MapKit's selection is what
        /// makes «tap a pin → trip card» work at all, and it also stops a
        /// cluster tap from selecting the region underneath it.
        @objc func handleTap(_ recognizer: UITapGestureRecognizer) {
            guard let map = mapView else { return }
            // Pinching out to see more of the map used to open whichever
            // region the last finger happened to be over: two fingers rarely
            // land or lift together, and the straggler reads as a clean tap.
            guard !FingerWatch.shouldIgnoreTap(
                activeTouches: fingers?.activeTouches ?? 0,
                secondsSinceMultiTouch: fingers?.secondsSinceMultiTouch
            ) else { return }
            handleTap(at: recognizer.location(in: map), on: map)
        }

        /// Видны ли булавки МЕСТ на этом масштабе.
        ///
        /// С отдаления их нет вовсе (владелец 26 сен): булавка не
        /// масштабируется вместе с картой, и на карте края десяток
        /// одинаковых кружков спорил с самим открытым миром за внимание.
        /// Место — это «поностальгировать», а не система координат экрана,
        /// и появляться оно должно по мере приближения, вместе с дорогами,
        /// которые к нему ведут. Порог — тот же `.region`, на котором
        /// «Атлас» показывает остальную мелочь.
        static func placesVisible(span: CLLocationDegrees) -> Bool {
            MapZoomLevel.of(span) >= .region
        }

        /// Радиус цели у булавки места — половина минимальной цели HIG (44 pt).
        ///
        /// Круг, а не прямоугольник: булавка круглая, и палец, промахнувшийся
        /// по диагонали, промахивается одинаково во все стороны.
        static let placeTouchRadius: CGFloat = 22

        /// Тот же тап, но ТОЧКОЙ: распознаватель остаётся снаружи, и разбор
        /// «что под пальцем» проверяется тестом, а не открытым экраном
        /// (тот же приём, что у `AutoTripPolicy` и `JourneyEditSheet`).
        func handleTap(at point: CGPoint, on map: MKMapView) {
            var nearest: (annotation: MKAnnotation, distance: CGFloat)?
            for annotation in map.annotations {
                // Route endpoints are labels on the trip already open. Letting
                // them win the hit test would swallow taps meant for the road.
                guard !(annotation is RouteEndpointAnnotation) else { continue }
                // Подпись региона — капитель на карте, не контрол (правило
                // «не притворяемся», см. `RegionLabelView`): нажатия она не
                // ждёт и открывать ей нечего. Выбывает из хит-теста по той же
                // причине, что и концы маршрута — тап обязан дойти до того,
                // что под ней, будь то дорога или пустой туман.
                guard !(annotation is RegionLabelAnnotation) else { continue }
                // Подсказка выбывает из общего хит-теста, но не из нажатий:
                // у неё своя цель — значок ИЛИ кольцо, — и считает её `hint(at:
                // on:)` ниже. В общем списке она мерилась бы рамкой значка, и
                // кольцо остались бы не нажать.
                guard !(annotation is RiddleHintAnnotation) else { continue }
                // Булавка МЕСТА меряется КООРДИНАТОЙ, а не рамкой вида.
                //
                // Рамка живёт в системе координат контейнера аннотаций
                // MapKit, а не карты, и существует она только пока MapKit
                // держит вид: `map.view(for:)` отдаёт `nil` у всего, что он
                // решил не показывать. Тест `AtlasPlaceTapTests` ловил на
                // этом промах даже РОВНО ПО ТОЧКЕ — то есть попадание
                // зависело не от пальца, а от того, выдал ли MapKit вид.
                // Координата же есть всегда и переводится в точку экрана той
                // же проекцией, которой нарисована сама булавка.
                // Дом меряется КООРДИНАТОЙ по той же причине, что и место:
                // рамка вида живёт в контейнере аннотаций MapKit и исчезает
                // вместе с видом, который MapKit решил не показывать.
                if annotation is HomeAnnotation {
                    let centre = map.convert(annotation.coordinate, toPointTo: map)
                    let distance = hypot(centre.x - point.x, centre.y - point.y)
                    guard distance <= Self.placeTouchRadius else { continue }
                    if nearest == nil || distance < nearest!.distance {
                        nearest = (annotation, distance)
                    }
                    continue
                }
                if let place = annotation as? AtlasPlaceAnnotation {
                    // Невидимую булавку нельзя нажать: цель считается по
                    // координате и рамки не спрашивает, поэтому без этого
                    // гейта место открывалось бы с карты края, где самой
                    // булавки на экране нет.
                    guard Self.placesVisible(span: map.region.span.latitudeDelta)
                    else { continue }
                    let centre = map.convert(place.coordinate, toPointTo: map)
                    let distance = hypot(centre.x - point.x, centre.y - point.y)
                    guard distance <= Self.placeTouchRadius else { continue }
                    if nearest == nil || distance < nearest!.distance {
                        nearest = (annotation, distance)
                    }
                    continue
                }
                guard let view = map.view(for: annotation), !view.isHidden else { continue }
                let target = view.frame.insetBy(dx: -6, dy: -6)
                guard target.contains(point) else { continue }
                let distance = hypot(view.center.x - point.x, view.center.y - point.y)
                if nearest == nil || distance < nearest!.distance {
                    nearest = (annotation, distance)
                }
            }

            if let hit = nearest?.annotation {
                if let cluster = hit as? MKClusterAnnotation {
                    zoom(into: cluster, on: map)
                } else if let pin = hit as? TripPinAnnotation {
                    Haptics.tap()
                    onSelectTrip?(pin.tripId)
                } else if let seal = hit as? SealAnnotation {
                    Haptics.tap()
                    onSelectDiscovery?(seal.id)
                } else if let place = hit as? AtlasPlaceAnnotation {
                    Haptics.tap()
                    onSelectPlace?(place.pin.id)
                } else if hit is HomeAnnotation {
                    Haptics.tap()
                    onSelectHome?()
                }
                // Точка города — подпись, а не контрол: тап по ней не делает
                // ничего (так было и до 0.7.0).
                return
            }

            // Подсказка загадки — ПЕРЕД дорогой: её кольцо это волосяная линия
            // с запасом в 12 pt, а дорога под ним никуда не девается — до неё
            // палец дотянется в любом другом месте того же круга.
            if let hint = hint(at: point, on: map) {
                Haptics.tap()
                (map.view(for: hint) as? RiddleHintView)?.flashPress()
                onSelectHint?(hint.hintId)
                return
            }

            // Nothing pinned here — but the road under your finger belongs to
            // a trip, and up close that road is the only thing on screen. This
            // is what makes it fine to drop most pins at street zoom.
            if level != .far {
                let onThisRoad = trips(near: point, on: map)
                if !onThisRoad.isEmpty {
                    Haptics.tap()
                    onSelectRoad?(onThisRoad)
                    return
                }
            }
            onTapMap?(map.convert(point, toCoordinateFrom: map))
        }

        /// Every trip whose route passes within finger reach of a screen
        /// point, closest first.
        ///
        /// Returning only the nearest one is what made the map feel like it
        /// held four trips: the roads you drive most belong to a dozen, and
        /// tapping one always answered with the same trip.
        ///
        /// Preview polylines are short (a few hundred vertices) and this runs
        /// once per tap.
        private func trips(near point: CGPoint, on map: MKMapView) -> [UUID] {
            guard map.bounds.width > 0 else { return [] }
            // Everything below is in MAP points, so one conversion is all the
            // map view is asked for.
            let mapPointsPerScreenPoint = map.visibleMapRect.width / Double(map.bounds.width)
            let reach = 26 * mapPointsPerScreenPoint
            let target = MKMapPoint(map.convert(point, toCoordinateFrom: map))
            let touch = MKMapRect(x: target.x - reach, y: target.y - reach,
                                  width: reach * 2, height: reach * 2)

            var hits: [(id: UUID, distance: Double)] = []
            for route in routePoints {
                // Whole-route reject first: at street zoom this discards every
                // trip on the other side of the country in one comparison.
                guard route.box.insetBy(dx: -reach, dy: -reach).intersects(touch) else { continue }
                var best = Double.greatestFiniteMagnitude
                var previous = route.points[0]
                for index in 1..<route.points.count {
                    let current = route.points[index]
                    defer { previous = current }
                    guard min(previous.x, current.x) - reach <= target.x,
                          target.x <= max(previous.x, current.x) + reach,
                          min(previous.y, current.y) - reach <= target.y,
                          target.y <= max(previous.y, current.y) + reach
                    else { continue }
                    best = min(best, Self.distance(from: target, toSegment: previous, current))
                }
                if best <= reach { hits.append((route.id, best)) }
            }
            return hits.sorted { $0.distance < $1.distance }.map(\.id)
        }

        private static func distance(
            from p: MKMapPoint, toSegment a: MKMapPoint, _ b: MKMapPoint
        ) -> Double {
            let dx = b.x - a.x, dy = b.y - a.y
            let lengthSquared = dx * dx + dy * dy
            guard lengthSquared > 0 else { return hypot(p.x - a.x, p.y - a.y) }
            let t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / lengthSquared))
            return hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))
        }

        private func zoom(into cluster: MKClusterAnnotation, on map: MKMapView) {
            Haptics.selection()
            var box = MKMapRect.null
            for member in cluster.memberAnnotations {
                box = box.union(MKMapRect(
                    origin: MKMapPoint(member.coordinate),
                    size: MKMapSize(width: 1, height: 1)
                ))
            }
            guard !box.isNull else { return }
            // Trips that all start on the same driveway cluster into a
            // zero-size box, and zooming to that lands on the map's tightest
            // level with nothing readable on screen.
            let floor = 400 * MKMapPointsPerMeterAtLatitude(
                MKMapPoint(x: box.midX, y: box.midY).coordinate.latitude)
            if box.width < floor || box.height < floor {
                box = MKMapRect(
                    x: box.midX - max(box.width, floor) / 2,
                    y: box.midY - max(box.height, floor) / 2,
                    width: max(box.width, floor),
                    height: max(box.height, floor)
                )
            }
            map.setVisibleMapRect(
                box,
                edgePadding: UIEdgeInsets(top: 140, left: 60, bottom: 220, right: 60),
                animated: true
            )
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer
        ) -> Bool { true }

    }
}

// MARK: - Нижняя панель

extension View {
    /// Сообщает карте, сколько низа экрана занимает её нижняя панель, — карта
    /// ровно на столько поднимает логотип Apple и ссылку «Legal»
    /// (`additionalSafeAreaInsets`).
    ///
    /// Измеряется, а не вписано числом: у сводки чужой карты высота зависит от
    /// содержимого (загрузка, отказ, пустота, числа), и неверная константа
    /// оставила бы «Legal» под панелью — то самое, из-за чего ревью
    /// возвращает сборки.
    ///
    /// Меряется РАССТОЯНИЕ ДО НИЗА ОКНА, а не собственная высота панели: см.
    /// `MapBottomInset.overlayHeight`. Следить достаточно за верхним краем —
    /// он двигается и когда панель растёт, и когда её кто-то поднял.
    func measuredBottomOverlay(_ height: Binding<CGFloat>) -> some View {
        background(
            GeometryReader { geo in
                let top = geo.frame(in: .global).minY
                Color.clear
                    .onAppear { height.wrappedValue = MapBottomInset.overlayHeight(
                        panelTop: top,
                        windowHeight: UIApplication.tt_windowHeight ?? (top + geo.size.height)
                    ) }
                    .onChange(of: top) { _, new in
                        height.wrappedValue = MapBottomInset.overlayHeight(
                            panelTop: new,
                            windowHeight: UIApplication.tt_windowHeight ?? (new + geo.size.height)
                        )
                    }
            }
        )
    }
}
