//@ pragma UseQApplication
// DraqOS: escritorio con Quickshell. Se ejecuta con: qs -c draqos
// Guia para agregar partes: docs/escritorio-quickshell.md

import QtQuick
import Quickshell
import Quickshell.Io
import qs.theme
import qs.services
import qs.bar
import qs.session
import qs.controlcenter
import qs.notifications

ShellRoot {
    // Una barra por pantalla
    Variants {
        model: Quickshell.screens
        Bar {}
    }

    // Paneles. Cada parte nueva agrega aqui una linea.
    SessionPanel {}
    ControlCenter {}
    NotificationsPanel {}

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

    // qs -c draqos ipc call theme reload
    IpcHandler {
        target: "theme"
        function reload(): void { Theme.reload(); }
    }
}
