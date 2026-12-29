// Una fila de resultado: icono, nombre, detalle y de que tipo es.
import QtQuick
import Quickshell
import qs.theme
import qs.components

Clickable {
    id: root
    required property var result
    property bool selected: false

    height: 52
    radius: Theme.radius
    active: selected
    activeColor: Theme.alpha(Theme.primary, 0.20)

    Item {
        id: picture
        width: 34
        height: 34
        anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }

        // Icono de la app o miniatura; si no hay, un simbolo sobre un recuadro
        Image {
            id: image
            anchors.fill: parent
            source: root.result.image ?? ""
            sourceSize: Qt.size(68, 68)
            asynchronous: true
            fillMode: root.result.kind === "file" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
        }
        Rectangle {
            anchors.fill: parent
            visible: image.status !== Image.Ready
            radius: Theme.radiusSmall
            color: Theme.surfaceHigh
            Icon {
                anchors.centerIn: parent
                visible: (root.result.icon ?? "") !== ""
                name: root.result.icon ?? ""
                color: Theme.primary
            }
            Label {
                anchors.centerIn: parent
                visible: (root.result.icon ?? "") === ""
                text: root.result.title.charAt(0).toUpperCase()
                color: Theme.primary
                font.pixelSize: Theme.fontLarge
            }
        }
    }

    Column {
        anchors {
            left: picture.right; leftMargin: 14
            right: tag.left; rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 1
        Label {
            width: parent.width
            text: root.result.title
            color: Theme.textStrong
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: root.result.detail ?? ""
            color: Theme.textMuted
            font.pixelSize: Theme.fontSmall
            elide: root.result.kind === "file" ? Text.ElideMiddle : Text.ElideRight
        }
    }

    Label {
        id: tag
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        text: root.result.tag ?? ""
        color: Theme.textMuted
        font.pixelSize: Theme.fontSmall
    }
}
