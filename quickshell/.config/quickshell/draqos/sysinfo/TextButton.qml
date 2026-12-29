// Boton con icono y texto. main: true lo pinta con el color de acento.
import QtQuick
import qs.theme
import qs.components

Clickable {
    id: root
    property string icon
    property string text
    property bool main: false
    readonly property color ink: main ? Theme.onPrimary : Theme.textStrong

    implicitWidth: row.width + 28
    implicitHeight: 36
    baseColor: main ? Theme.primary : Theme.surfaceHigh
    hoverColor: main ? Qt.lighter(Theme.primary, 1.12) : Theme.outline
    border.width: activeFocus ? 2 : 0
    border.color: Theme.textStrong
    activeFocusOnTab: enabled
    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) clicked(); }
    Keys.onEnterPressed: event => { if (!event.isAutoRepeat) clicked(); }
    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) clicked(); }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon { name: root.icon; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
        Label { text: root.text; color: root.ink; anchors.verticalCenter: parent.verticalCenter }
    }
}
