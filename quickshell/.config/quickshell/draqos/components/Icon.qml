// Icono por nombre (ver theme/Icons.qml): Icon { name: "power" }
import QtQuick
import qs.theme

Text {
    property string name
    text: Icons.get(name)
    color: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: Theme.iconSize
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
