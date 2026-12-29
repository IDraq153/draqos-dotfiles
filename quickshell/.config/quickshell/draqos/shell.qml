//@ pragma UseQApplication
// DraqOS: escritorio con Quickshell. Se ejecuta con: qs -c draqos
// Guia para agregar partes: docs/escritorio-quickshell.md

import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.services
import qs.bar
import qs.dock
import qs.session
import qs.launcher
import qs.sysinfo
import qs.wallpapers
import qs.lienzo
import qs.controlcenter
import qs.notifications

ShellRoot {
    // El fondo, con fundido al cambiarlo
    Variants {
        model: Quickshell.screens
        Wallpaper {}
    }

    // Una barra por pantalla
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    // Y un dock abajo
    Variants {
        model: Quickshell.screens
        Dock {}
    }

    // Paneles. Cada parte nueva agrega aqui una linea.
    SessionPanel {}
    Launcher {}
    SysInfoPanel {}
    WallpaperPanel {}
    ControlCenter {}
    NotificationsPanel {}

    // Las ventanas vistas de lejos (hypr/.config/hypr/lienzo.lua)
    Lienzo {}

    // Avisos que aparecen arriba a la derecha
    NotificationPopups {}

    // qs -c draqos ipc call panel toggle session
    IpcHandler {
        target: "panel"
        function toggle(name: string): bool { return Panels.toggle(name); }
        function open(name: string): bool { return Panels.show(name); }
        function close(): void { Panels.close(); }
        function list(): string { return Panels.names.join("\n"); }
    }

    // qs -c draqos ipc call fondo mostrar /ruta/imagen (lo usa draqos-fondo)
    IpcHandler {
        target: "fondo"
        function mostrar(path: string): void { Wallpapers.shown = path; }
    }

    // qs -c draqos ipc call theme reload
    IpcHandler {
        target: "theme"
        function reload(): void { Theme.reload(); }
    }
}
