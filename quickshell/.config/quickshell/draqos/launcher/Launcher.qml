// Lanzador: apps, comandos, emojis y archivos. Se abre con Super+Espacio.
// Tab cambia de categoria; tambien se entra escribiendo > : o / al principio.
import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services
import "search.js" as Search

Panel {
    name: "launcher"

    FocusScope {
        id: root
        focus: true
        implicitWidth: 640
        implicitHeight: layout.height

        readonly property var modes: [
            { id: "all", text: "Todo", icon: "apps", key: "", hint: "Buscar apps, comandos y archivos" },
            { id: "commands", text: "Comandos", icon: "console", key: ">", hint: "Escribe un comando" },
            { id: "emojis", text: "Emojis", icon: "emoji", key: ":", hint: "Buscar un emoji" },
            { id: "files", text: "Archivos", icon: "file", key: "/", hint: "Buscar en tu carpeta personal" }
        ]
        property int modeIndex: 0
        readonly property var mode: modes[modeIndex]
        readonly property string query: input.text.trim()
        property int selected: 0
        readonly property Item view: mode.id === "emojis" ? grid : list

        // --- Resultados ---

        readonly property var panelNames: ({
            controlcenter: ["Centro de control", "tune", "ajustes red volumen brillo"],
            notifications: ["Notificaciones", "bell", "avisos"],
            wallpapers: ["Fondos de pantalla", "image", "wallpaper colores"],
            sysinfo: ["Mi equipo", "computer", "sistema actualizaciones disco memoria"],
            session: ["Apagar o reiniciar", "power", "cerrar sesion salir"]
        })
        readonly property var actions: {
            const panels = Panels.names.filter(n => n !== "launcher").map(n => {
                const [title, icon, extra] = panelNames[n] ?? [n, "apps", ""];
                return { title: title, icon: icon, extra: extra, key: "panel:" + n, panel: n };
            });
            const orders = [
                { title: "Bloquear la pantalla", icon: "lock", extra: "candado", key: "accion:bloquear",
                  run: ["loginctl", "lock-session"] },
                { title: "Suspender", icon: "sleep", extra: "dormir", key: "accion:suspender",
                  run: ["systemctl", "suspend"] },
                // La pausa deja que el lanzador desaparezca de la captura
                { title: "Capturar una zona", icon: "camera", extra: "captura pantalla screenshot", key: "accion:captura",
                  run: ["sh", "-c", "sleep 0.4; zona=$(slurp) || exit; mkdir -p ~/Capturas; "
                      + "grim -g \"$zona\" - | tee ~/Capturas/captura-$(date +%F-%H%M%S).png | wl-copy"] }
            ];
            return panels.concat(orders).map(a => Object.assign(a, {
                kind: "action", tag: "Acción", name: Search.normalize(a.title), uses: LauncherData.count(a.key)
            }));
        }

        readonly property var apps: DesktopEntries.applications.values.map(e => ({
            kind: "app", tag: "App", key: "app:" + e.id, entry: e,
            title: e.name, detail: e.comment || e.genericName,
            image: iconSource(e.icon),
            name: Search.normalize(e.name),
            extra: Search.normalize([e.genericName, e.id, e.comment].concat(e.keywords).join(" ")),
            uses: LauncherData.count("app:" + e.id)
        })).sort((a, b) => a.name < b.name ? -1 : a.name > b.name ? 1 : 0)
        function iconSource(icon) {
            if (!icon) return "";
            return icon.startsWith("/") ? fileUrl(icon) : Quickshell.iconPath(icon, true);
        }
        function fileUrl(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }

        function commandRow(line) {
            return { kind: "command", tag: "Terminal", icon: "console", title: line, line: line,
                detail: "Ejecutar en kitty" };
        }
        readonly property var programRows: LauncherData.programs.map(p =>
            Object.assign(commandRow(p), { name: p.toLowerCase(), extra: "" }))

        readonly property var fileRows: files.results.map(f => ({
            kind: "file", tag: f.folder ? "Carpeta" : "Archivo", icon: f.folder ? "folder" : "file",
            title: f.title, detail: f.parent, path: f.path, parent: f.parent,
            image: !f.folder && /\.(png|jpe?g|webp|gif|svg)$/i.test(f.title) ? fileUrl(f.path) : ""
        }))

        readonly property var results: {
            switch (mode.id) {
            case "commands": {
                const found = Search.rank(actions, query, 20);
                if (query === "") return found;
                const others = Search.rank(programRows, query, 30).filter(r => r.line !== query);
                return [commandRow(query)].concat(found, others);
            }
            case "emojis":
                return Search.rank(LauncherData.emojis.map(e =>
                    Object.assign({ uses: LauncherData.count(e.key) }, e)), query, 2000);
            case "files":
                return fileRows;
            }
            if (query === "") return Search.rank(apps, "", 500);
            const found = Search.rank(apps.concat(actions), query, 30);
            const command = LauncherData.programs.includes(query.split(/\s+/)[0]) ? [commandRow(query)] : [];
            // Mientras fd busca no se ponen los archivos anteriores: son de otro texto
            const near = files.enabled && files.resultsQuery === query ? fileRows.slice(0, 6) : [];
            return found.concat(command, near);
        }
        // Los archivos llegan despues que el resto: solo se vuelve al principio si
        // cambia lo que se busca, no cuando la lista crece
        onQueryChanged: selected = 0
        onModeIndexChanged: selected = 0
        onResultsChanged: selected = Math.max(0, Math.min(selected, results.length - 1))

        FileSearch {
            id: files
            enabled: root.mode.id === "files" || root.mode.id === "all" && root.query.length >= 3
            query: root.query
        }

        Component.onCompleted: LauncherData.refresh()

        // --- Acciones ---

        function setMode(i) {
            modeIndex = (i + modes.length) % modes.length;
            if (mode.id === "emojis") LauncherData.loadEmojis();
        }
        function move(step) {
            if (results.length === 0) return;
            selected = Math.max(0, Math.min(selected + step, results.length - 1));
        }

        // other: con Ctrl+Enter. Un comando va sin terminal; de un archivo, su carpeta
        function activate(result, other) {
            if (!result) return;
            if (result.key) LauncherData.used(result.key);
            if (result.panel) {
                Panels.show(result.panel);
                return;
            }
            Panels.close();
            switch (result.kind) {
            case "app": {
                const entry = result.entry;
                Quickshell.execDetached({
                    command: entry.runInTerminal ? ["kitty"].concat(entry.command) : entry.command,
                    workingDirectory: entry.workingDirectory || LauncherData.home
                });
                break;
            }
            case "action":
                Quickshell.execDetached(result.run);
                break;
            case "command":
                // bash interactivo, para que valgan los alias; al terminar sigue abierto
                Quickshell.execDetached({
                    command: other ? ["bash", "-c", result.line]
                        : ["kitty", "bash", "-ic", "eval \"$1\"; exec bash", "bash", result.line],
                    workingDirectory: LauncherData.home
                });
                break;
            case "emoji":
                Quickshell.execDetached(["wl-copy", "--", result.emoji]);
                break;
            case "file":
                Quickshell.execDetached({
                    command: [Quickshell.shellPath("launcher/abrir.sh"),
                        other ? result.path.slice(0, result.path.lastIndexOf("/")) || "/" : result.path],
                    workingDirectory: LauncherData.home
                });
                break;
            }
        }

        // --- Vista ---

        Column {
            id: layout
            width: parent.width
            spacing: 14

            Rectangle {
                width: parent.width
                height: 52
                radius: height / 2
                color: Theme.surface

                Icon {
                    id: glass
                    anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                    name: root.modeIndex === 0 ? "search" : root.mode.icon
                    color: Theme.primary
                    font.pixelSize: 20
                }
                TextInput {
                    id: input
                    focus: true
                    anchors {
                        left: glass.right; leftMargin: 14
                        right: parent.right; rightMargin: 20
                        verticalCenter: parent.verticalCenter
                    }
                    clip: true
                    color: Theme.textStrong
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.onPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontLarge
                    maximumLength: 500

                    onTextEdited: {
                        const i = root.modes.findIndex(m => m.key !== "" && m.key === text.charAt(0));
                        if (root.modeIndex !== 0 || i < 0) return;
                        root.setMode(i);
                        text = text.slice(1);
                    }

                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        const inGrid = root.view === grid;
                        const row = inGrid ? grid.columns : 1;
                        event.accepted = true;
                        switch (event.key) {
                        case Qt.Key_Down: root.move(row); break;
                        case Qt.Key_Up: root.move(-row); break;
                        case Qt.Key_PageDown: root.move(row * 6); break;
                        case Qt.Key_PageUp: root.move(-row * 6); break;
                        case Qt.Key_Tab: root.setMode(root.modeIndex + 1); break;
                        case Qt.Key_Backtab: root.setMode(root.modeIndex - 1); break;
                        case Qt.Key_Return:
                        case Qt.Key_Enter:
                            if (!event.isAutoRepeat) root.activate(root.results[root.selected], ctrl);
                            break;
                        case Qt.Key_Right:
                            if (inGrid) root.move(1); else event.accepted = false;
                            break;
                        case Qt.Key_Left:
                            if (inGrid) root.move(-1); else event.accepted = false;
                            break;
                        case Qt.Key_Backspace:
                            if (text === "" && root.modeIndex !== 0) root.setMode(0);
                            else event.accepted = false;
                            break;
                        default: event.accepted = false;
                        }
                    }

                    Label {
                        anchors.fill: parent
                        visible: input.text === ""
                        text: root.mode.hint
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontLarge
                    }
                }
            }

            Row {
                spacing: Theme.spacing
                Repeater {
                    model: root.modes
                    Clickable {
                        id: chip
                        required property var modelData
                        required property int index
                        width: chipContent.width + 28
                        height: 32
                        radius: height / 2
                        baseColor: Theme.surface
                        hoverColor: Theme.surfaceHigh
                        activeColor: Theme.primary
                        active: root.modeIndex === index
                        onClicked: root.setMode(index)

                        Row {
                            id: chipContent
                            anchors.centerIn: parent
                            spacing: 8
                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: chip.modelData.icon
                                font.pixelSize: 15
                                color: chip.active ? Theme.onPrimary : Theme.textMuted
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: chip.modelData.text
                                font.pixelSize: Theme.fontSmall + 1
                                color: chip.active ? Theme.onPrimary : Theme.text
                            }
                        }
                    }
                }
            }

            // Alto fijo: la tarjeta no cambia de tamano al escribir
            Item {
                width: parent.width
                height: 408

                ListView {
                    id: list
                    anchors.fill: parent
                    visible: root.view === list
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: visible ? root.results : []
                    delegate: ResultRow {
                        required property var modelData
                        required property int index
                        width: list.width
                        result: modelData
                        selected: root.selected === index
                        onClicked: root.activate(modelData, false)
                    }
                }

                GridView {
                    id: grid
                    readonly property int columns: 10
                    anchors.fill: parent
                    visible: root.view === grid
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    cellWidth: width / columns
                    cellHeight: 58
                    model: visible ? root.results : []
                    delegate: Clickable {
                        id: cell
                        required property var modelData
                        required property int index
                        width: grid.cellWidth - 4
                        height: grid.cellHeight - 4
                        radius: Theme.radius
                        active: root.selected === index
                        onClicked: root.activate(modelData, false)
                        Text {
                            anchors.centerIn: parent
                            text: cell.modelData.emoji ?? ""
                            color: Theme.textStrong
                            textFormat: Text.PlainText
                            font.family: "Noto Color Emoji"
                            font.pixelSize: 28
                        }
                    }
                }

                Label {
                    anchors.centerIn: parent
                    visible: root.results.length === 0
                    text: files.busy ? "Buscando…" : "Sin resultados"
                    color: Theme.textMuted
                }
            }

            Label {
                width: parent.width
                color: Theme.textMuted
                font.pixelSize: Theme.fontSmall
                text: {
                    const r = root.results[root.selected];
                    if (!r) return "Tab cambia de categoría · Escape cierra";
                    if (r.kind === "emoji") return r.title + " · Enter lo copia";
                    if (r.kind === "file") return "Enter abre · Ctrl+Enter abre su carpeta · Tab cambia de categoría";
                    if (r.kind === "command") return "Enter ejecuta en kitty · Ctrl+Enter sin terminal · Tab cambia de categoría";
                    return "Enter abre · Tab cambia de categoría · Escape cierra";
                }
            }
        }

        onSelectedChanged: Qt.callLater(reveal)
        function reveal() {
            if (results.length > 0) view.positionViewAtIndex(selected, mode.id === "emojis" ? GridView.Contain : ListView.Contain);
        }
    }
}
