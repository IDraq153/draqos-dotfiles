// Busca archivos con fd en la carpeta personal, una busqueda a la vez: si el texto
// cambia, corta la que estaba en marcha y empieza la nueva.
import QtQuick
import Quickshell.Io
import "search.js" as Search

Item {
    id: root
    property bool enabled: false
    property string query
    property int limit: 60
    property var results: []
    property string resultsQuery        // a que texto corresponden los resultados
    readonly property bool busy: enabled && (resultsQuery !== query || !loaded)
    property bool loaded: false

    onQueryChanged: request()
    onEnabledChanged: request()
    Component.onCompleted: request()

    function request() { if (enabled) wait.restart(); else wait.stop(); }
    function start() {
        fd.query = root.query;
        fd.command = Search.fdArgs(root.query, LauncherData.home);
        fd.running = true;
    }

    Timer {
        id: wait
        interval: 90
        onTriggered: {
            if (fd.running) fd.running = false;    // onRunningChanged empieza la nueva
            else root.start();
        }
    }

    Process {
        id: fd
        property string query
        stdout: StdioCollector { id: output }
        onRunningChanged: {
            if (running || !root.enabled) return;
            if (query !== root.query) {
                if (!wait.running) root.start();
                return;
            }
            root.results = Search.files(output.text, query, LauncherData.home, root.limit);
            root.resultsQuery = query;
            root.loaded = true;
        }
    }
}
