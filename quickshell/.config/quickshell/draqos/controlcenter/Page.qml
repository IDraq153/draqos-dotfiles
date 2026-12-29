// Pagina de detalle (Wi-Fi, Bluetooth): titulo con flecha de volver, interruptor
// y una lista desplazable.
import QtQuick
import qs.theme
import qs.components

FocusScope {
    id: root
    property string title
    property bool on: false
    property string note                 // texto cuando no hay nada que listar
    default property alias rows: list.data
    signal back
    signal toggled

    Item {
        width: parent.width
        height: 36
        IconButton { id: arrow; icon: "left"; baseColor: Theme.surface; onClicked: root.back() }
        Label {
            anchors { left: arrow.right; leftMargin: 10; verticalCenter: parent.verticalCenter }
            text: root.title
            font { pixelSize: Theme.fontLarge; bold: true }
            color: Theme.textStrong
        }
        Rectangle {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            width: 46
            height: 26
            radius: 13
            color: root.on ? Theme.primary : Theme.surfaceHigh
            Rectangle {
                width: 20
                height: 20
                radius: 10
                anchors.verticalCenter: parent.verticalCenter
                x: root.on ? 23 : 3
                color: root.on ? Theme.onPrimary : Theme.textMuted
                Behavior on x { NumberAnimation { duration: Theme.animFast } }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.toggled() }
        }
    }
    Flickable {
        anchors { fill: parent; topMargin: 48 }
        contentHeight: list.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column { id: list; width: parent.width; spacing: 6 }
    }
    Label {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 120 }
        width: parent.width - 40
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.note
        color: Theme.textMuted
    }
}
