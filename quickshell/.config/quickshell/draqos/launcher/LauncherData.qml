pragma Singleton

// Lo que el lanzador recuerda y las listas que solo hace falta leer una vez.
// Los usos se guardan en ~/.local/state/draqos/lanzador.json. Los comandos que se
// escriben no se guardan: podrian llevar una contrasena.

import QtQuick
import Quickshell
import Quickshell.Io
import "search.js" as Search

Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    property var uses: ({})          // "app:firefox" -> veces abierta
    property var emojis: []
    property var programs: []        // ejecutables del PATH

    function count(key) { return uses[key] ?? 0; }
    function used(key) {
        uses = Object.assign({}, uses, { [key]: count(key) + 1 });
        usesFile.setText(JSON.stringify(uses, null, 2) + "\n");
    }

    // Al abrir el lanzador, por si se instalo algo
    function refresh() { programList.running = true; }
    function loadEmojis() { emojiFile.path = Quickshell.shellPath("launcher/emojis.json"); }

    FileView {
        id: usesFile
        path: (Quickshell.env("XDG_STATE_HOME") || root.home + "/.local/state") + "/draqos/lanzador.json"
        printErrors: false
        onLoaded: {
            try {
                root.uses = JSON.parse(text()) ?? {};
            } catch (e) {
                console.warn("lanzador.json no es JSON valido, se empieza de cero:", e);
            }
        }
    }

    FileView {
        id: emojiFile
        path: ""
        onLoaded: root.emojis = JSON.parse(text()).map(e => ({
            kind: "emoji", key: "emoji:" + e[0], emoji: e[0], title: e[1],
            name: Search.normalize(e[1]), extra: e[2]
        }))
    }

    Process {
        id: programList
        command: ["bash", "-c", "compgen -c | grep -vxF \"$(compgen -kb)\" | sort -u"]
        stdout: StdioCollector {
            onStreamFinished: root.programs = text.split("\n").filter(p => /^[\w.+-]{2,}$/.test(p))
        }
    }
}
