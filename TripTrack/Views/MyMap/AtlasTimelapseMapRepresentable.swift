import MapKit
import SwiftUI

struct AtlasTimelapseMapRepresentable: UIViewControllerRepresentable {
    var cameraRect: MKMapRect?
    var appearance: AtlasMapAppearance
    var mesh: FogTimedMesh?
    var cutoff: Float
    var glowWindow: Float
    var glowGain: Float
    var glowFloor: Float = 0
    /// Тап по карте возвращает кнопки. Жест SwiftUI поверх карты касаний не получает:
    /// их забирает `MKMapView`, и во время проигрывания кнопки не возвращались ничем.
    var onTap: () -> Void = {}
    /// Текущая видимая область после сдвига/зума пользователем — чтобы экспорт
    /// снимал именно то место, куда человек навёл карту.
    var onVisibleMapRectChange: (MKMapRect) -> Void = { _ in }

    func makeUIViewController(context: Context) -> MapHostController {
        let controller = MapHostController()
        controller.setAppearance(appearance)
        let map = controller.map
        map.preferredConfiguration = MKStandardMapConfiguration(
            elevationStyle: .flat, emphasisStyle: .muted)
        map.overrideUserInterfaceStyle = .light
        map.pointOfInterestFilter = .excludingAll
        map.showsCompass = false
        map.showsScale = false
        map.showsUserLocation = false
        map.isPitchEnabled = false
        map.isRotateEnabled = false
        map.delegate = context.coordinator
        context.coordinator.host = controller
        context.coordinator.onTap = onTap
        context.coordinator.onVisibleMapRectChange = onVisibleMapRectChange
        let tap = UITapGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coordinator.handleTap))
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        map.addGestureRecognizer(tap)
        context.coordinator.applyCamera(cameraRect, to: map)
        context.coordinator.pending = (mesh, cutoff, glowWindow, glowGain, glowFloor)
        // Metal-туман садится на карту только из этого колбэка (`MapHostController.seatFogMetal`):
        // без него слоя не будет вовсе, и меш с порогом некуда отдать.
        controller.onVeilAttached = { [weak controller, weak coordinator = context.coordinator] in
            guard let controller, let coordinator else { return }
            coordinator.veilReady(on: controller)
        }
        controller.onVeilDetached = { [weak coordinator = context.coordinator] in
            coordinator?.installedMeshSignature = nil
        }
        context.coordinator.setMesh(mesh, on: controller)
        controller.fogMetal.veil?.setTimelapseCutoff(cutoff, glowWindow: glowWindow, glowGain: glowGain,
                                                     glowFloor: glowFloor)
        return controller
    }

    func updateUIViewController(_ controller: MapHostController, context: Context) {
        // Вид ставится только при смене: `setAppearance` заказывает кадр, и на
        // каждом тике проявления это был лишний кадр со СТАРЫМ порогом перед
        // настоящим. Два кадра за виток главного цикла съедали запас из трёх
        // drawable, и `nextDrawable` вставал на главном потоке (Sentry
        // APPLE-IOS-1D, ревью 0.9.6).
        if controller.appliedAppearance != appearance {
            controller.setAppearance(appearance)
        }
        context.coordinator.host = controller
        context.coordinator.onTap = onTap
        context.coordinator.onVisibleMapRectChange = onVisibleMapRectChange
        context.coordinator.pending = (mesh, cutoff, glowWindow, glowGain, glowFloor)
        context.coordinator.applyCamera(cameraRect, to: controller.map)
        context.coordinator.setMesh(mesh, on: controller)
        controller.fogMetal.veil?.setTimelapseCutoff(cutoff, glowWindow: glowWindow, glowGain: glowGain,
                                                     glowFloor: glowFloor)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
        weak var host: MapHostController?
        var onTap: () -> Void = {}
        var onVisibleMapRectChange: (MKMapRect) -> Void = { _ in }
        private var didApplyCamera = false
        var installedMeshSignature: [ObjectIdentifier]?
        /// Последние меш и порог от SwiftUI: вуаль может сесть позже, чем они пришли.
        var pending: (mesh: FogTimedMesh?, cutoff: Float, glowWindow: Float, glowGain: Float,
                      glowFloor: Float)?

        func veilReady(on controller: MapHostController) {
            installedMeshSignature = nil
            guard let pending else { return }
            setMesh(pending.mesh, on: controller)
            controller.fogMetal.veil?.setTimelapseCutoff(pending.cutoff, glowWindow: pending.glowWindow,
                                                         glowGain: pending.glowGain,
                                                         glowFloor: pending.glowFloor)
        }

        func applyCamera(_ rect: MKMapRect?, to map: MKMapView) {
            // До первой разметки у карты нулевой размер, и `setVisibleMapRect` вписал бы
            // прямоугольник в точку: камера улетала в ближайший масштаб, где дорог не видно.
            guard !didApplyCamera, let rect, rect.width > 0, rect.height > 0,
                  map.bounds.width > 1, map.bounds.height > 1 else { return }
            map.setVisibleMapRect(rect, edgePadding: .zero, animated: false)
            didApplyCamera = true
            onVisibleMapRectChange(map.visibleMapRect)
        }

        func setMesh(_ mesh: FogTimedMesh?, on controller: MapHostController) {
            let signature = mesh?.chunks.map(ObjectIdentifier.init)
            guard signature != installedMeshSignature, let veil = controller.fogMetal.veil else { return }
            installedMeshSignature = signature
            veil.setTimelapse(mesh: mesh)
        }

        @objc func handleTap() { onTap() }

        /// Рядом с жестами карты, а не вместо них: щипок и сдвиг остаются карте.
        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }

        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            host?.fogMetal.startTracking()
        }

        func mapViewDidChangeVisibleRegion(_ mapView: MKMapView) {
            host?.fogMetal.followCamera()
            if didApplyCamera {
                onVisibleMapRectChange(mapView.visibleMapRect)
            }
        }

        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            host?.fogMetal.extendTracking()
            if didApplyCamera {
                onVisibleMapRectChange(mapView.visibleMapRect)
            }
        }
    }
}
