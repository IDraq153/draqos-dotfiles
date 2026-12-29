// Columna derecha: actualizaciones, noticias de Arch y limpieza.
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
    id: root
    spacing: 12
    property real listHeight: 200        // alto de la lista de paquetes

    // Con noticias sin leer, "Actualizar" pide una segunda pulsacion
    property bool armed: false
    Timer { id: disarm; interval: 6000; onTriggered: root.armed = false }

    function ago(date) {
        const m = Math.floor((Date.now() - date) / 60000);
        if (m < 1) return "ahora mismo";
        if (m < 60) return "hace " + m + " min";
        if (m < 1440) return "hace " + Math.floor(m / 60) + " h";
        const d = Math.floor(m / 1440);
        return "hace " + d + (d === 1 ? " día" : " días");
    }
    function upgrade() {
        if (News.pending.length > 0 && !armed) { armed = true; disarm.restart(); return; }
        Updates.upgrade();
    }

    readonly property string problem: Updates.pacmanState === "falta" ? "Falta pacman-contrib para poder buscar"
        : Updates.pacmanState === "error" ? "No se pudo consultar pacman. ¿Hay conexión?"
        : Updates.aurState === "error" ? "No se pudo consultar el AUR" : ""

    Section {
        id: updates
        width: parent.width
        icon: "updates"
        title: "Actualizaciones"
        note: Updates.checking ? "Buscando..." : root.problem !== "" ? root.problem
            : Updates.lastCheck ? "Revisado " + root.ago(Updates.lastCheck) : "Sin revisar todavía"
        noteColor: !Updates.checking && root.problem !== "" ? Theme.yellow : Theme.textMuted
        spacing: 10

        Row {
            width: parent.width
            spacing: 10
            Repeater {
                model: [
                    { name: "pacman", count: Updates.pacman, known: Updates.pacmanState === "ok" || Updates.pacman > 0 },
                    { name: "AUR", count: Updates.aur, known: Updates.aurState === "ok" || Updates.aur > 0 }
                ]
                Rectangle {
                    required property var modelData
                    width: (updates.inner - 10) / 2
                    height: 58
                    radius: Theme.radiusSmall
                    color: Theme.background
                    Label {
                        id: number
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.known ? modelData.count : "–"
                        font.pixelSize: 28
                        color: modelData.count > 0 ? Theme.primary : Theme.textMuted
                    }
                    Label {
                        anchors { left: number.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                        text: modelData.name
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: root.listHeight
            ListView {
                id: list
                anchors.fill: parent
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: [...Updates.aurList.map(p => Object.assign({ aur: true }, p)), ...Updates.pacmanList]
                delegate: Item {
                    id: entry
                    required property var modelData
                    width: list.width - 10
                    height: 24
                    Label {
                        width: parent.width * 0.42
                        anchors.verticalCenter: parent.verticalCenter
                        text: entry.modelData.name + (entry.modelData.aur ? "  AUR" : "")
                        color: entry.modelData.aur ? Theme.yellow : Theme.text
                        font.pixelSize: Theme.fontSmall + 1
                    }
                    Label {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: parent.width * 0.56
                        horizontalAlignment: Text.AlignRight
                        text: entry.modelData.from + "  →  " + entry.modelData.to
                        elide: Text.ElideMiddle
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontSmall
                    }
                }
                // Marca de desplazamiento
                Rectangle {
                    parent: list
                    visible: list.contentHeight > list.height
                    x: list.width - 4
                    y: list.visibleArea.yPosition * list.height
                    width: 4
                    height: list.visibleArea.heightRatio * list.height
                    radius: 2
                    color: Theme.outline
                }
            }
            Label {
                anchors.centerIn: parent
                visible: list.count === 0
                text: Updates.checking ? "Buscando actualizaciones..." : Updates.lastCheck ? "Todo al día" : "Sin datos todavía"
                color: Theme.textMuted
            }
        }

        Row {
            spacing: 10
            TextButton {
                visible: Updates.pacmanState !== "falta"
                focus: true
                main: true
                icon: root.armed ? "alert" : "updates"
                text: root.armed ? "Hay avisos sin leer. ¿Seguir?" : "Actualizar"
                enabled: Updates.total > 0
                onClicked: root.upgrade()
            }
            TextButton {
                visible: Updates.pacmanState === "falta"
                main: true
                icon: "package"
                text: "Instalar pacman-contrib"
                onClicked: Updates.installContrib()
            }
            TextButton {
                icon: "refresh"
                text: "Buscar"
                enabled: !Updates.checking
                onClicked: Updates.refresh()
            }
        }
        Label {
            width: parent.width
            visible: Updates.aur > 0 && Machine.aurHelper === ""
            text: "Sin yay ni paru: la terminal dará las órdenes para el AUR"
            color: Theme.textMuted
            font.pixelSize: Theme.fontSmall
        }
    }

    Section {
        width: parent.width
        icon: News.pending.length > 0 ? "alert" : "news"
        title: News.pending.length > 0 ? "Léelo antes de actualizar" : "Noticias de Arch"
        note: News.failed ? "No se pudieron consultar"
            : News.pending.length > 0 ? "" : News.items.length > 0 ? "Nada pide intervención" : ""
        border.width: News.pending.length > 0 ? 1 : 0
        border.color: Theme.yellow

        Repeater {
            // Los avisos pendientes; si no hay, las dos ultimas noticias
            model: News.pending.length > 0 ? News.pending.slice(0, 3) : News.items.slice(0, 2)
            Clickable {
                id: story
                required property var modelData
                width: parent.width
                height: 44
                onClicked: { Qt.openUrlExternally(modelData.link); Panels.close(); }
                Label {
                    anchors { left: parent.left; right: open.left; top: parent.top; leftMargin: 8; rightMargin: 8; topMargin: 4 }
                    text: story.modelData.title
                    font.pixelSize: Theme.fontSmall + 1
                }
                Label {
                    anchors { left: parent.left; bottom: parent.bottom; leftMargin: 8; bottomMargin: 4 }
                    text: story.modelData.date.toLocaleDateString(Config.locale, "d MMM yyyy")
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSmall
                }
                Icon {
                    id: open
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    name: "openLink"
                    color: Theme.textMuted
                }
            }
        }
        TextButton {
            visible: News.pending.length > 0
            icon: "check"
            text: "Ya las leí"
            onClicked: News.markRead()
        }
    }

    Section {
        id: cleaning
        width: parent.width
        icon: "package"
        title: "Paquetes"
        note: Machine.lastUpgrade ? "Última actualización " + root.ago(Machine.lastUpgrade) : ""
        spacing: 0
        InfoRow { label: "Instalados"; value: Machine.packages + " (" + Machine.foreign + " del AUR)" }
        InfoRow { label: "Caché de paquetes"; value: SysInfo.gib(Machine.cacheSize) + " GiB" }
        InfoRow {
            label: "Huérfanos"
            value: Machine.orphans
            valueColor: Machine.orphans > 0 ? Theme.yellow : Theme.textStrong
        }
        Item { width: 1; height: 8 }
        TextButton {
            icon: "broom"
            text: "Limpiar caché y huérfanos"
            onClicked: Updates.clean()
        }
    }
}
