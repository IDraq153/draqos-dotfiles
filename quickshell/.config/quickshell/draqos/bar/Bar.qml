// Barra tipo isla, pegada arriba y centrada. Los modulos y su orden salen de
// "barra" en config.json; cada nombre es un archivo de bar/modules/.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.bar.modules   // para que Quickshell recargue al editar un modulo

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "draqos-bar"

    // Solo la isla recibe el raton; a los lados se pulsa lo que haya debajo
    mask: Region { item: island }

    Item {
        id: island
        readonly property int flare: 14      // curva hacia el borde de la pantalla
        readonly property int corner: 20
        anchors.horizontalCenter: parent.horizontalCenter
        width: modules.width + 28
        height: parent.height
        Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

        Shape {
            x: -island.flare
            width: island.width + island.flare * 2
            height: island.height
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                id: path
                readonly property real w: island.width + island.flare * 2
                readonly property real h: island.height
                readonly property real f: island.flare
                readonly property real c: island.corner
                fillColor: Theme.alpha(Theme.background, Theme.barOpacity)
                strokeWidth: -1
                startX: 0; startY: 0
                PathArc { x: path.f; y: path.f; radiusX: path.f; radiusY: path.f }
                PathLine { x: path.f; y: path.h - path.c }
                PathArc { x: path.f + path.c; y: path.h; radiusX: path.c; radiusY: path.c; direction: PathArc.Counterclockwise }
                PathLine { x: path.w - path.f - path.c; y: path.h }
                PathArc { x: path.w - path.f; y: path.h - path.c; radiusX: path.c; radiusY: path.c; direction: PathArc.Counterclockwise }
                PathLine { x: path.w - path.f; y: path.f }
                PathArc { x: path.w; y: 0; radiusX: path.f; radiusY: path.f }
                PathLine { x: 0; y: 0 }
            }
        }

        Row {
            id: modules
            anchors.centerIn: parent
            height: 32
            spacing: 4
            Repeater {
                model: Config.barModules
                Loader {
                    id: slot
                    required property string modelData
                    anchors.verticalCenter: parent?.verticalCenter
                    // Un modulo se oculta solo con shown: false
                    visible: status === Loader.Ready && (item.shown ?? true)
                    source: "modules/" + modelData + ".qml"
                    Binding { target: slot.item; property: "screen"; value: root.screen; when: slot.item !== null && "screen" in slot.item }
                    onStatusChanged: if (status === Loader.Error) console.warn("Barra: no se pudo cargar el modulo", modelData)
                }
            }
        }
    }
}
