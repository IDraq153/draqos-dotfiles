// Control rapido: el boton enciende o apaga y la flecha, si hay, abre su pagina.
import QtQuick
import qs.theme
import qs.components

Item {
    id: root
    property string icon
    property string title
    property string detail
    property bool on: false
    property bool available: true
    property bool hasPage: false
    signal toggled
    signal opened

    implicitWidth: 172
    implicitHeight: 60

    Clickable {
        anchors.fill: parent
        radius: Theme.radius
        enabled: root.available
        active: root.on
        baseColor: Theme.surface
        hoverColor: Theme.surfaceHigh
        onClicked: root.toggled()
        onRightClicked: if (root.hasPage) root.opened()

        Rectangle {
            id: badge
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 38
            height: 38
            radius: 19
            color: root.on ? Theme.primary : Theme.surfaceHigh
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            Icon { anchors.centerIn: parent; name: root.icon; color: root.on ? Theme.onPrimary : Theme.text }
        }
        Column {
            anchors { left: badge.right; leftMargin: 10; right: parent.right; rightMargin: root.hasPage ? 32 : 8; verticalCenter: parent.verticalCenter }
            Label { width: parent.width; text: root.title; font.pixelSize: 13; font.bold: true; color: Theme.textStrong }
            Label { width: parent.width; text: root.detail; font.pixelSize: Theme.fontSmall; color: Theme.textMuted }
        }
    }
    IconButton {
        visible: root.hasPage && root.available
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        size: 28
        icon: "right"
        onClicked: root.opened()
    }
}
