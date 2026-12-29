pragma Singleton

// Estado de las notificaciones para la campana de la barra. Lo llenara la parte
// de notificaciones; mientras tanto la campana usa mako.

import Quickshell

Singleton {
    property int unread: 0
    property bool silenced: false
}
