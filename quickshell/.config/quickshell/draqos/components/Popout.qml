// Desplegable bajo un boton de la barra. Se abre con Panels.togglePopout(id) y
// se cierra al pulsar fuera, con Escape o al abrir otra cosa.
//
//     Popout {
//         id: popout
//         target: boton
//         Column { ... }        // el contenido decide el tamano
//     }
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.theme
import qs.services

LazyLoader {
    id: root
    required property Item target
    default property Component content
    property int maxHeight: 560
    readonly property bool open: Panels.popout === root
    active: open

    PopupWindow {
        id: popup
        visible: true
        color: "transparent"
        // Alto fijo: si la ventana cambia de tamano recien abierta deja de dibujarse.
        // Lo que sobra es transparente y deja pasar los clics.
        implicitWidth: Math.max(1, card.width)
        implicitHeight: root.maxHeight
        mask: Region { item: card }
        anchor {
            item: root.target
            edges: Edges.Bottom
            gravity: Edges.Bottom
            adjustment: PopupAdjustment.Slide
            margins.bottom: -4
        }

        HyprlandFocusGrab {
            active: true
            windows: [popup, root.target.QsWindow.window]
            onCleared: if (root.open) Panels.close()
        }

        Card {
            id: card
            y: 12
            width: loader.width + Theme.padding * 2
            height: loader.height + Theme.padding * 2
            focus: true
            Keys.onEscapePressed: Panels.close()

            Loader {
                id: loader
                x: Theme.padding
                y: Theme.padding
                sourceComponent: root.content
            }
            NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animNormal }
            NumberAnimation on y { from: 0; to: 12; duration: Theme.animNormal; easing.type: Easing.OutCubic }
        }
    }
}
