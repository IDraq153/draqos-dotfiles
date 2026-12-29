pragma Singleton

// Numero de actualizaciones pendientes. Lo llenara la parte "Mi equipo";
// mientras sea 0 el aviso de la barra no aparece.

import Quickshell

Singleton {
    property int pacman: 0
    property int aur: 0
    readonly property int total: pacman + aur
}
