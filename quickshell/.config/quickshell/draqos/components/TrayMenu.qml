// Menu de un icono de la bandeja, con submenus en el mismo sitio.
import QtQuick
import QtQml
import Quickshell
import Quickshell.Widgets
import qs.theme
import qs.services

Column {
    id: root
    required property var menu
    property var trail: []               // submenus abiertos
    readonly property int rowWidth: 240
    width: rowWidth                      // fijo aunque el menu aun no haya llegado
    spacing: 2

    // El menu principal sigue abierto mientras se ve un submenu: al cerrarlo la
    // aplicacion borraria tambien los submenus.
    QsMenuOpener { id: main; menu: root.menu }
    Instantiator {
        id: subs
        model: ScriptModel { values: root.trail }
        QsMenuOpener { required property var modelData; menu: modelData }
    }
    readonly property var entries: trail.length === 0 ? main.children : subs.count >= trail.length ? subs.objectAt(trail.length - 1).children : null

    Clickable {
        visible: root.trail.length > 0
        width: root.rowWidth
        height: 32
        onClicked: root.trail = root.trail.slice(0, -1)
        Icon { id: back; name: "left"; x: 6; anchors.verticalCenter: parent.verticalCenter }
        Label { text: "Volver"; anchors { left: back.right; leftMargin: 8; verticalCenter: parent.verticalCenter } }
    }

    Repeater {
        model: root.entries
        Item {
            id: row
            required property var modelData
            width: root.rowWidth
            height: modelData.isSeparator ? 9 : 32

            Rectangle {
                visible: row.modelData.isSeparator
                anchors.centerIn: parent
                width: parent.width - 16
                height: 1
                color: Theme.outline
            }
            Clickable {
                visible: !row.modelData.isSeparator
                enabled: row.modelData.enabled
                anchors.fill: parent
                onClicked: {
                    if (row.modelData.hasChildren) { root.trail = [...root.trail, row.modelData]; return; }
                    row.modelData.triggered();
                    Panels.close();
                }
                Item {
                    id: mark
                    x: 8
                    width: 18
                    height: parent.height
                    Icon { anchors.centerIn: parent; visible: row.modelData.checkState === Qt.Checked; name: "check"; color: Theme.primary }
                    IconImage { anchors.centerIn: parent; implicitSize: 16; visible: row.modelData.icon !== "" && row.modelData.checkState !== Qt.Checked; source: row.modelData.icon }
                }
                Label {
                    anchors { left: mark.right; leftMargin: 8; right: parent.right; rightMargin: 26; verticalCenter: parent.verticalCenter }
                    text: row.modelData.text
                }
                Icon { visible: row.modelData.hasChildren; name: "right"; anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } }
            }
        }
    }
}
