// Tarjeta con titulo dentro del panel. Lo que se ponga dentro va en columna.
import QtQuick
import qs.theme
import qs.components

Rectangle {
    id: root
    property string icon
    property string title
    property string note                 // texto pequeno a la derecha del titulo
    property color noteColor: Theme.textMuted
    property alias spacing: body.spacing
    default property alias content: body.data
    readonly property real inner: width - Theme.padding * 2

    height: body.height + 48 + Theme.padding
    radius: Theme.radius
    color: Theme.surface

    Icon {
        id: glyph
        x: Theme.padding
        y: 12
        height: 24
        name: root.icon
        color: Theme.primary
    }
    Label {
        id: heading
        anchors { left: glyph.right; leftMargin: 10; verticalCenter: glyph.verticalCenter }
        text: root.title
        color: Theme.textStrong
        font.bold: true
    }
    Label {
        anchors { left: heading.right; leftMargin: 12; right: parent.right; rightMargin: Theme.padding; verticalCenter: glyph.verticalCenter }
        horizontalAlignment: Text.AlignRight
        text: root.note
        color: root.noteColor
        font.pixelSize: Theme.fontSmall
    }
    Column {
        id: body
        x: Theme.padding
        y: 48
        width: root.inner
        spacing: 6
    }
}
