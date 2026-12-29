// Boton de la barra: icono, texto opcional y ayuda.
// Con panel: "nombre" abre ese panel; si aun no existe se usa fallback, una orden
// que hace algo parecido, o el boton queda atenuado si no hay ninguna.
import QtQuick
import Quickshell
import qs.theme
import qs.services

Clickable {
    id: root
    property bool shown: true
    property string icon
    property color iconColor: Theme.text
    property int iconSize: Theme.iconSize
    property string text
    property string tooltip
    property string panel
    property var fallback: []
    property bool handled: false         // true si el modulo atiende clicked el mismo

    readonly property bool panelReady: panel !== "" && Panels.available(panel)
    readonly property bool usable: handled || panelReady || fallback.length > 0

    implicitWidth: Math.max(32, content.width + 14)
    implicitHeight: 32
    opacity: usable ? 1 : 0.5
    active: panelReady && Panels.current === panel

    onClicked: {
        if (panelReady) Panels.toggle(panel);
        else if (fallback.length > 0) Quickshell.execDetached(fallback);
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            name: root.icon
            color: root.iconColor
            font.pixelSize: root.iconSize
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            font.pixelSize: Theme.fontSmall + 1
        }
    }

    Tooltip {
        target: root
        text: root.tooltip
        shown: root.hovered
    }
}
