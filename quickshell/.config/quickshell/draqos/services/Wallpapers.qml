pragma Singleton

// Fondos de pantalla: la lista de imagenes y el que esta puesto. El cambio lo hace
// ~/.local/bin/draqos-fondo, que tambien genera los colores con matugen.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string script: home + "/.local/bin/draqos-fondo"
    // Se cambian en config.json: "fondos": { "carpetas": [...] }
    readonly property var folders: Config.data.fondos?.carpetas
        ?? ["~/draqos-dotfiles/wallpapers", "~/Imágenes/Fondos", "~/Pictures/Wallpapers"]

    property var files: []             // rutas completas, por nombre
    property bool listed: false        // ya se busco al menos una vez
    property string current: ""        // ruta del que esta puesto
    property string shown: ""          // lo que pinta wallpapers/Wallpaper.qml
    property bool colors: true         // colores generados del fondo
    property bool matugen: true        // esta instalado
    property string error: ""
    property var pending: null         // lo ultimo pedido mientras se aplica otro
    readonly property bool busy: change.running

    function name(path) { return path.split("/").pop().replace(/\.[^.]+$/, ""); }

    // Al abrir Quickshell, el fondo que ya estaba puesto
    Process {
        running: true
        command: ["readlink", "-e", (Quickshell.env("XDG_STATE_HOME") || root.home + "/.local/state") + "/draqos/fondo"]
        stdout: StdioCollector {
            onStreamFinished: if (root.shown === "") root.shown = text.replace(/\n$/, "")
        }
    }

    function refresh() {
        error = "";
        list.running = true;
        state.running = true;
    }
    function set(path) { run(["poner", path]); }
    function setColors(on) { run(["colores", on ? "si" : "no"]); }
    function random() {
        const others = files.filter(f => f !== current);
        if (others.length > 0) set(others[Math.floor(Math.random() * others.length)]);
    }
    function run(args) {
        if (change.running) { pending = args; return; }
        error = "";
        change.command = [script, ...args];
        change.running = true;
    }

    Process {
        id: list
        // -L: las carpetas pueden ser enlaces. Las que no existen se saltan
        command: ["find", "-L", ...root.folders.map(f => f.replace(/^~(?=\/|$)/, root.home)),
            "-maxdepth", "3", "-type", "f", "-size", "+0",
            "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")", "-print0"]
        stdout: StdioCollector {
            onStreamFinished: {
                const found = [...new Set(text.split("\0").filter(f => f !== ""))];
                root.files = found.sort((a, b) => root.name(a).localeCompare(root.name(b)));
                root.listed = true;
            }
        }
    }

    Process {
        id: state
        command: [root.script, "estado"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                if (lines.length < 3) return;
                root.current = lines[0];
                root.colors = lines[1] === "si";
                root.matugen = lines[2] === "si";
            }
        }
    }

    Process {
        id: change
        property string problem: ""
        stderr: StdioCollector { onStreamFinished: change.problem = text.trim() }
        onExited: code => {
            state.running = true;
            if (root.pending) {
                const next = root.pending;
                root.pending = null;
                Qt.callLater(root.run, next);
            } else if (code !== 0) {
                Qt.callLater(() => root.error = change.problem || "No se pudo cambiar el fondo");
            }
        }
    }
}
