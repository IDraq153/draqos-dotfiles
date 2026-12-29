// Fondo redondeado de paneles, desplegables y tarjetas.
import QtQuick
import qs.theme

Rectangle {
    radius: Theme.radiusLarge
    color: Theme.alpha(Theme.background, Theme.panelOpacity)
    border.width: 1
    border.color: Theme.alpha(Theme.outline, 0.5)
}
