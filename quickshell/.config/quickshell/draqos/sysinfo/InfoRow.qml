// Fila "nombre: valor". Sin valor no se muestra.
import QtQuick
import qs.theme
import qs.components

Item {
    id: root
    property string label
    property string value
    property color valueColor: Theme.textStrong

    width: parent?.width ?? 0
    height: 22
    visible: value !== ""

    Label {
        id: name
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.textMuted
        font.pixelSize: Theme.fontSmall + 1
    }
    Label {
        anchors { left: name.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
        horizontalAlignment: Text.AlignRight
        text: root.value
        color: root.valueColor
        font.pixelSize: Theme.fontSmall + 1
    }
}
