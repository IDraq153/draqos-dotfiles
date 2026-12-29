// Panel grande sobre el escritorio (centro de control, lanzador, fondos...).
// Se abre con Panels.toggle(name) o "qs -c draqos ipc call panel toggle NOMBRE"
// y se cierra con Escape o pulsando fuera. El contenido solo existe mientras
// esta abierto.
//
//     Panel {
//         name: "launcher"
//         Item { implicitWidth: 600; implicitHeight: 400 }
//     }
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services

Scope {
    id: root
    required property string name
    default property Component content
    property real dim: 0.35                 // oscurecido del fondo
    property int padding: Theme.radiusLarge
    // Posicion de la tarjeta: "center", "top" o "bottom"
    property string position: "center"
    readonly property bool open: Panels.current === name

    Component.onCompleted: Panels.register(name)
    Component.onDestruction: Panels.unregister(name)

    LazyLoader {
        active: root.open

        PanelWindow {
            id: window
            // Se fija al abrir, para que no salte de pantalla con el foco
            Component.onCompleted: screen = Panels.focusedScreen
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "draqos-" + root.name
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            Rectangle {
                anchors.fill: parent
                color: Theme.alpha("#000000", root.dim)
                NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animNormal; easing.type: Easing.OutCubic }
                MouseArea { anchors.fill: parent; onClicked: Panels.close() }
            }

            FocusScope {
                id: scope
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: Panels.close()

                Card {
                    id: card
                    width: loader.width + root.padding * 2
                    height: loader.height + root.padding * 2
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.position === "top" ? Theme.barHeight + 24
                        : root.position === "bottom" ? parent.height - height - 24
                        : (parent.height - height) / 2

                    // Que un clic en la tarjeta no la cierre
                    MouseArea { anchors.fill: parent }

                    Loader {
                        id: loader
                        x: root.padding
                        y: root.padding
                        focus: true
                        sourceComponent: root.content
                    }
                    NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animNormal; easing.type: Easing.OutCubic }
                    NumberAnimation on scale { from: 0.96; to: 1; duration: Theme.animNormal + 60; easing.type: Easing.OutQuint }
                }
            }
        }
    }
}
