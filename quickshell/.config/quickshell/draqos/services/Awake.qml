pragma Singleton

// Evita que hypridle bloquee la pantalla por inactividad mientras active es true.
// Se apaga solo al cerrar sesion o al volver a Waybar.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    property bool active: false
    Process {
        running: active
        command: ["systemd-inhibit", "--what=idle", "--who=DraqOS", "--why=Mantener la pantalla encendida", "sleep", "infinity"]
        onExited: active = false
    }
}
