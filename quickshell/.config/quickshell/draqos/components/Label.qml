// Texto con la letra y el color del tema.
import QtQuick
import qs.theme

Text {
    color: Theme.text
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontNormal
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
}
