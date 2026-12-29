// Control deslizante de 0 a 1. No cambia value: avisa con moved(valor).
import QtQuick
import qs.theme

Item {
    id: root
    property real value: 0
    property string icon
    property color fill: Theme.primary
    signal moved(real value)
    signal iconClicked

    implicitWidth: 260
    implicitHeight: 32

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Theme.surfaceHigh

        Rectangle {
            readonly property real wanted: Math.max(0, Math.min(1, root.value))
            width: parent.height + (parent.width - parent.height) * wanted
            height: parent.height
            radius: height / 2
            color: root.fill
        }
        Label {
            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            text: Math.round(root.value * 100) + "%"
            font.pixelSize: Theme.fontSmall
            color: root.value > 0.85 ? Theme.onPrimary : Theme.text
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function update(x) {
            const h = track.height;
            root.moved(Math.max(0, Math.min(1, (x - h / 2) / (track.width - h))));
        }
        onPressed: event => update(event.x)
        onPositionChanged: event => { if (pressed) update(event.x); }
        onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + (event.angleDelta.y > 0 ? 0.05 : -0.05))))
    }

    // El icono queda encima del extremo izquierdo y se puede pulsar aparte
    MouseArea {
        width: root.height
        height: root.height
        cursorShape: Qt.PointingHandCursor
        onClicked: root.iconClicked()
        Icon {
            anchors.centerIn: parent
            name: root.icon
            color: Theme.onPrimary
        }
    }
}
