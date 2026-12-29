pragma Singleton

// Actualizaciones pendientes de pacman y del AUR. Solo consulta: checkupdates usa
// una copia aparte de la base de datos y nada se instala desde aqui. Actualizar y
// limpiar abren kitty con draqos-mantenimiento, donde se escribe la contrasena.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int pacman: pacmanList.length
    readonly property int aur: aurList.length
    readonly property int total: pacman + aur
    property var pacmanList: []          // [{ name, from, to }]
    property var aurList: []
    property string pacmanState: ""      // ok, error, falta (sin pacman-contrib) o vacio
    property string aurState: ""         // ok, error o vacio
    property var lastCheck: null         // ultima consulta sin errores
    readonly property alias checking: search.running

    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/draqos-mantenimiento"
    readonly property int hours: Config.data.actualizaciones?.cadaHoras ?? 3   // 0: solo a mano

    function refresh() {
        search.running = true;
        News.refresh();
        Machine.refresh();
    }
    // Suelto del escritorio: si Quickshell se reinicia, la terminal sigue
    function openTerminal(title, args) {
        Panels.close();
        Quickshell.execDetached(["kitty", "--class", "draqos-mantenimiento", "--title", title, ...args]);
    }
    function upgrade() { openTerminal("Actualizar", [tool, "actualizar"]); }
    function clean() { openTerminal("Limpiar paquetes", [tool, "limpiar"]); }
    function installContrib() { openTerminal("Instalar pacman-contrib", ["sudo", "pacman", "-S", "--needed", "pacman-contrib"]); }

    // Compara la hora real en vez de usar un temporizador largo, que se para al suspender
    property real nextCheck: Date.now() + 30000
    Timer {
        interval: 30000
        repeat: true
        running: root.hours > 0
        onTriggered: if (Date.now() >= root.nextCheck) root.refresh()
    }

    Process {
        id: search
        command: [root.tool, "buscar"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lists = { p: [], a: [] };
                const state = { pacman: "error", aur: "error" };
                for (const line of text.split("\n")) {
                    const f = line.split(" ");
                    if (lists[f[0]] && f.length === 4) lists[f[0]].push({ name: f[1], from: f[2], to: f[3] });
                    else if (state[f[0]]) state[f[0]] = f[1];
                }
                // Con un error se conserva lo que ya se sabia
                if (state.pacman === "ok") root.pacmanList = lists.p;
                if (state.aur === "ok") root.aurList = lists.a;
                root.pacmanState = state.pacman;
                root.aurState = state.aur;
                const failed = state.pacman === "error" || state.aur === "error";
                if (!failed) root.lastCheck = new Date();
                root.nextCheck = Date.now() + (failed ? 600000 : root.hours * 3600000);
            }
        }
    }

    // Lo llama draqos-mantenimiento al terminar: qs -c draqos ipc call updates refresh
    IpcHandler {
        target: "updates"
        function refresh(): void { root.refresh(); }
        function count(): string { return root.pacman + " " + root.aur; }
    }
}
