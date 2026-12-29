// Dock flotante abajo y centrado. Ajustes en "dock" de config.json.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    readonly property int gap: 8             // separacion del borde inferior
    readonly property int count: DockApps.pinned.length + DockApps.running.length
    // Los iconos se achican si no caben en la pantalla
    readonly property int iconSize: Math.max(20, Math.min(DockApps.iconSize, Math.floor((modelData.width - 80) / Math.max(1, count)) - 14))
    readonly property int dockHeight: iconSize + 22

    // Con autoocultar aparece al llevar el raton al borde de abajo
    property DockMenu openMenu: null
    readonly property bool menuOpen: openMenu !== null && Panels.popout === openMenu
    readonly property bool revealed: !DockApps.autoHide || hover.hovered || linger.running || menuOpen

    visible: DockApps.enabled && count > 0
    anchors { bottom: true; left: true; right: true }
    implicitHeight: dockHeight + gap
    exclusiveZone: DockApps.autoHide ? 0 : dockHeight + gap
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "draqos-dock"

    // Solo el dock recibe el raton; a los lados se pulsa lo que haya debajo
    mask: Region { item: zone }

    Timer { id: linger; interval: 400 }

    Item {
        id: zone
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        width: card.width
        height: root.revealed ? root.height : 3
        HoverHandler { id: hover; onHoveredChanged: if (!hovered) linger.restart() }

        Rectangle {
            id: card
            anchors.horizontalCenter: parent.horizontalCenter
            y: root.revealed ? parent.height - height - root.gap : parent.height + 4
            width: row.width + 16
            height: root.dockHeight
            radius: Theme.radiusLarge
            color: Theme.alpha(Theme.background, DockApps.opacity)
            border.width: 1
            border.color: Theme.alpha(Theme.outline, 0.6)
            Behavior on y { enabled: DockApps.autoHide; NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 2
                Repeater {
                    model: ScriptModel { values: DockApps.pinned }
                    DockItem { dock: root }
                }
                Item {
                    visible: DockApps.pinned.length > 0 && DockApps.running.length > 0
                    width: 11
                    height: root.iconSize + 12
                    Rectangle { anchors.centerIn: parent; width: 1; height: parent.height - 16; color: Theme.outline }
                }
                Repeater {
                    model: ScriptModel { values: DockApps.running }
                    DockItem { dock: root }
                }
            }
        }
    }
}
