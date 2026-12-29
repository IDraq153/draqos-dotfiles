// Boton redondo con un icono.
import QtQuick
import qs.theme

Clickable {
    id: root
    property alias icon: glyph.name
    property alias iconColor: glyph.color
    property alias iconSize: glyph.font.pixelSize
    property int size: 36

    implicitWidth: size
    implicitHeight: size
    radius: size / 2

    Icon {
        id: glyph
        anchors.centerIn: parent
    }
}
