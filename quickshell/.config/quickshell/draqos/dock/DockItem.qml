// Icono de una app: clic abre o enfoca, clic central abre otra, clic derecho menu.
import QtQuick
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services

Clickable {
    id: root
    required property string modelData      // clave de la app
    required property var dock

    readonly property var windows: DockApps.windows[modelData] ?? []
    readonly property bool focused: windows.some(t => t.activated)
    readonly property string iconSource: DockApps.icon(modelData)

    width: dock.iconSize + 12
    height: dock.iconSize + 12
    radius: Theme.radius
    active: menu.open

    onClicked: DockApps.activate(modelData)
    onMiddleClicked: DockApps.launch(modelData)
    onRightClicked: { dock.openMenu = menu; Panels.togglePopout(menu); }

    IconImage {
        id: image
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.pressed ? 1 : -1
        implicitSize: root.dock.iconSize
        visible: root.iconSource !== ""
        source: root.iconSource
        scale: root.hovered ? 1.1 : 1
        Behavior on scale { NumberAnimation { duration: Theme.animFast } }
    }
    // Sin icono en el sistema: la inicial
    Label {
        anchors.centerIn: parent
        visible: root.iconSource === ""
        text: DockApps.title(root.modelData).charAt(0).toUpperCase()
        font.pixelSize: root.dock.iconSize * 0.6
        color: Theme.textStrong
    }

    // Un punto por ventana (hasta tres); el de la app enfocada se alarga
    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -3 }
        spacing: 3
        Repeater {
            model: Math.min(3, root.windows.length)
            Rectangle {
                required property int index
                width: root.focused && index === 0 ? 14 : 5
                height: 5
                radius: 3
                color: root.focused ? Theme.primary : Theme.textMuted
                Behavior on width { NumberAnimation { duration: Theme.animFast } }
            }
        }
    }

    DockTip { target: root; text: DockApps.title(root.modelData); shown: root.hovered }
    DockMenu { id: menu; target: root; app: root.modelData }
}
