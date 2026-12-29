pragma Singleton

// Lleva que panel esta abierto. Solo hay uno a la vez, ya sea un panel grande
// (components/Panel.qml) o un desplegable de la barra (components/Popout.qml).

import QtQuick
import Quickshell
import Quickshell.Hyprland

Singleton {
    id: root

    property string current: ""       // panel grande abierto
    property var popout: null         // desplegable abierto
    property var names: []            // paneles que ya existen

    // Pantalla con el foco: ahi se abren los paneles
    readonly property var focusedScreen: {
        const name = Hyprland.focusedMonitor?.name;
        return Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0] ?? null;
    }

    function register(name) { if (!names.includes(name)) names = [...names, name]; }
    function unregister(name) { names = names.filter(n => n !== name); }
    function available(name) { return names.includes(name); }

    function show(name) {
        if (!available(name)) return false;
        popout = null;
        current = name;
        return true;
    }
    function toggle(name) {
        if (current === name) { close(); return true; }
        return show(name);
    }
    function togglePopout(item) {
        const next = popout === item ? null : item;
        current = "";
        popout = next;
    }
    function close() { current = ""; popout = null; }
}
