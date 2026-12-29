// Avisos que aparecen arriba a la derecha. Con el raton encima no se van.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services

LazyLoader {
    id: root
    readonly property int maxVisible: 4  // el resto espera su turno
    active: Notifs.popups.length > 0

    PanelWindow {
        Component.onCompleted: screen = Panels.focusedScreen
        // Alto completo y fijo; solo las tarjetas reciben el raton
        anchors { top: true; bottom: true; right: true }
        implicitWidth: 380 + Theme.padding * 2
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "draqos-notifications"
        mask: Region { item: column }

        Column {
            id: column
            x: Theme.padding
            y: 12
            width: 380
            spacing: 10
            move: Transition { NumberAnimation { property: "y"; duration: Theme.animNormal; easing.type: Easing.OutCubic } }

            Repeater {
                model: ScriptModel { values: Notifs.popups.slice(0, root.maxVisible) }
                NotificationCard {
                    id: card
                    required property var modelData
                    readonly property real arrived: Notifs.times[modelData?.id] ?? 0
                    readonly property int duration: modelData ? Notifs.duration(modelData) : 0
                    notif: modelData
                    width: column.width

                    // Vuelve a contar si el aviso cambia o al quitar el raton
                    onArrivedChanged: if (timer.running) timer.restart()
                    Timer {
                        id: timer
                        interval: card.duration || 1
                        running: card.duration > 0 && !card.hovered
                        onTriggered: Notifs.hide(card.modelData)
                    }

                    transform: Translate { id: slide }
                    NumberAnimation { target: slide; property: "x"; running: true; from: 60; to: 0; duration: Theme.animNormal; easing.type: Easing.OutCubic }
                    NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animNormal }
                }
            }
        }
    }
}
