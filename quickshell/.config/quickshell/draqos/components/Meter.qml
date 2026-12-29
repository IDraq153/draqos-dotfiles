// Fila de medida: icono, nombre, valor y barra de 0 a 1.
import QtQuick
import qs.theme

Item {
    id: root
    property string icon
    property string label
    property string valueText
    property real value: 0
    property color fill: Theme.primary

    implicitWidth: 260
    implicitHeight: 40

    Icon {
        id: glyph
        width: 28
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        name: root.icon
        color: root.fill
    }
    Label {
        anchors { left: glyph.right; leftMargin: 10; top: parent.top; topMargin: 4 }
        text: root.label
    }
    Label {
        anchors { right: parent.right; top: parent.top; topMargin: 4 }
        text: root.valueText
        color: Theme.textStrong
    }
    Rectangle {
        anchors { left: glyph.right; leftMargin: 10; right: parent.right; bottom: parent.bottom; bottomMargin: 4 }
        height: 6
        radius: 3
        color: Theme.surfaceHigh
        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.value))
            height: parent.height
            radius: 3
            color: root.fill
            Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
        }
    }
}
