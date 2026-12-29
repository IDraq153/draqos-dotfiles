pragma Singleton

// Lee config.json, el unico archivo que hace falta tocar para el uso diario.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var data: ({})
    readonly property bool loaded: file.done

    readonly property var locale: Qt.locale(data.idioma || "es")
    readonly property bool clock24h: data.reloj24h ?? false
    readonly property int workspaces: data.espacios ?? 5
    readonly property bool weatherEnabled: data.clima?.activo ?? true
    readonly property string weatherCity: data.clima?.ciudad ?? ""
    readonly property var barModules: data.barra ?? []

    FileView {
        id: file
        property bool done: false
        path: Quickshell.shellPath("config.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.data = JSON.parse(text());
            } catch (e) {
                console.warn("config.json no es JSON valido, se mantiene lo anterior:", e);
            }
            done = true;
        }
    }
}
