pragma Singleton

// Apps del dock: las fijadas en config.json ("dock.fijadas") mas las abiertas.
// Cada app se identifica por el id de su archivo .desktop; una ventana sin
// .desktop usa su app_id.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

Singleton {
    id: root

    readonly property var settings: Config.data.dock ?? ({})
    readonly property bool enabled: settings.activo ?? true
    readonly property bool autoHide: settings.autoocultar ?? false
    readonly property int iconSize: settings.icono ?? 40
    readonly property real opacity: settings.opacidad ?? 0.78

    // Se lee la lista de .desktop para recalcular cuando termina de cargar
    function entryFor(name) {
        const all = DesktopEntries.applications.values;
        return all.length ? (DesktopEntries.byId(name) ?? DesktopEntries.heuristicLookup(name)) : null;
    }
    function keyFor(name) { return entryFor(name)?.id ?? name.toLowerCase(); }

    // { clave: [ventanas] }, en el orden en que se abrieron
    readonly property var windows: {
        const map = {};
        for (const t of ToplevelManager.toplevels.values) {
            if (!t.appId || t.parent) continue;
            const key = keyFor(t.appId);
            (map[key] = map[key] ?? []).push(t);
        }
        return map;
    }

    // Claves fijadas; las que no estan instaladas ni abiertas no se muestran
    readonly property var pinned: {
        const list = [];
        for (const name of settings.fijadas ?? []) {
            const key = keyFor(name);
            if (!list.includes(key) && (entryFor(name) || windows[key])) list.push(key);
        }
        return list;
    }
    // Abiertas que no estan fijadas
    readonly property var running: Object.keys(windows).filter(k => !pinned.includes(k))

    function entry(key) { return entryFor(windows[key]?.[0]?.appId ?? key) ?? entryFor(key); }
    function title(key) { return entry(key)?.name ?? windows[key]?.[0]?.appId ?? key; }
    function icon(key) {
        const name = entry(key)?.icon || windows[key]?.[0]?.appId || key;
        if (name.startsWith("/")) return "file://" + name;
        return Quickshell.iconPath(name, true) || Quickshell.iconPath(name.toLowerCase(), true)
            || Quickshell.iconPath("application-x-executable", true);
    }

    // Ultima ventana usada de cada app, para volver a esa y no a la primera
    property var recent: ({})
    Connections {
        target: ToplevelManager
        function onActiveToplevelChanged() {
            const t = ToplevelManager.activeToplevel;
            if (t?.appId) root.recent[root.keyFor(t.appId)] = t;
        }
    }

    function run(command, directory) {
        Quickshell.execDetached({ command: command, workingDirectory: directory || Quickshell.env("HOME") });
    }
    function launch(key) {
        const e = entry(key);
        if (!e) return;
        // execute() no abre terminal por su cuenta
        run(e.runInTerminal ? ["kitty", "-e", ...e.command] : e.command, e.workingDirectory);
    }

    // Clic: abrir, traer al frente o pasar a la siguiente ventana de la app
    function activate(key) {
        const list = windows[key] ?? [];
        if (list.length === 0) { launch(key); return; }
        const current = list.findIndex(t => t.activated);
        focus(current >= 0 ? list[(current + 1) % list.length] : list.includes(recent[key]) ? recent[key] : list[0]);
    }
    // En el lienzo la vista viaja hasta la elegida (hypr/.config/hypr/lienzo.lua)
    function focus(toplevel) {
        const address = Hyprland.usingLua ? Hyprland.toplevels.values.find(h => h.wayland === toplevel)?.address : "";
        if (address) Hyprland.dispatch("function() require(\"lienzo\").choose(\"" + address.replace(/^(0x)?/, "0x") + "\") end");
        else toplevel.activate();
    }
    function closeAll(key) { for (const t of (windows[key] ?? []).slice()) t.close(); }

    function isPinned(key) { return pinned.includes(key); }
    // Fijar o quitar se guarda en config.json
    function togglePin(key) {
        const data = JSON.parse(JSON.stringify(Config.data));
        const dock = data.dock ?? (data.dock = {});
        const list = dock.fijadas ?? [];
        dock.fijadas = isPinned(key) ? list.filter(n => keyFor(n) !== key) : [...list, entry(key)?.id ?? key];
        Config.data = data;
        file.setText(JSON.stringify(data, null, 2) + "\n");
    }

    FileView {
        id: file
        path: Quickshell.shellPath("config.json")
        preload: false
        atomicWrites: false   // no reemplazar el enlace de Stow
        onSaveFailed: error => console.warn("Dock: no se pudo guardar config.json:", error)
    }
}
