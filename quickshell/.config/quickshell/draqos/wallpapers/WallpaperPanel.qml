// Selector de fondos en cuadricula (Super + W). Se queda abierto al elegir, para
// ver como quedan el fondo y los colores.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services

Panel {
    name: "wallpapers"
    dim: 0.2

    Column {
        id: body
        spacing: Theme.padding
        focus: true

        readonly property var screen: Panels.focusedScreen
        readonly property int columns: (screen?.width ?? 1920) < 1200 ? 3 : 4
        readonly property int thumbWidth: 232
        readonly property int thumbHeight: 131
        readonly property int gap: 14
        readonly property int rows: Math.max(1, Math.min(Math.ceil(Wallpapers.files.length / columns), Math.floor(((screen?.height ?? 1080) - 330) / (thumbHeight + gap)), 4))

        Component.onCompleted: Wallpapers.refresh()

        // Empieza en el que esta puesto
        property bool placed: false
        function place() {
            if (placed || grid.count === 0 || Wallpapers.current === "") return;
            placed = true;
            grid.currentIndex = Math.max(0, Wallpapers.files.indexOf(Wallpapers.current));
            grid.positionViewAtIndex(grid.currentIndex, GridView.Contain);
        }
        Connections {
            target: Wallpapers
            function onFilesChanged() { Qt.callLater(body.place); }
            function onCurrentChanged() { Qt.callLater(body.place); }
        }

        function choose(index) {
            placed = true;
            grid.currentIndex = index;
            Wallpapers.set(Wallpapers.files[index]);
        }
        function toggleColors() { if (Wallpapers.matugen) Wallpapers.setColors(!Wallpapers.colors); }

        Keys.onPressed: event => {
            const page = body.columns * body.rows;
            let to = -1;
            switch (event.key) {
            case Qt.Key_Left: to = grid.currentIndex - 1; break;
            case Qt.Key_Right: to = grid.currentIndex + 1; break;
            case Qt.Key_Up: to = grid.currentIndex - body.columns; break;
            case Qt.Key_Down: to = grid.currentIndex + body.columns; break;
            case Qt.Key_PageUp: to = Math.max(0, grid.currentIndex - page); break;
            case Qt.Key_PageDown: to = Math.min(grid.count - 1, grid.currentIndex + page); break;
            case Qt.Key_Home: to = 0; break;
            case Qt.Key_End: to = grid.count - 1; break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
            case Qt.Key_Space:
                if (!event.isAutoRepeat && grid.count > 0) body.choose(grid.currentIndex);
                event.accepted = true;
                return;
            case Qt.Key_C: if (!event.isAutoRepeat) body.toggleColors(); event.accepted = true; return;
            case Qt.Key_R: if (!event.isAutoRepeat) Wallpapers.random(); event.accepted = true; return;
            default: return;
            }
            event.accepted = true;
            body.placed = true;
            if (to >= 0 && to < grid.count) grid.currentIndex = to;
        }

        // Cabecera
        Item {
            width: grid.width
            height: 36
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Fondos de pantalla"
                font.pixelSize: Theme.fontLarge
                font.bold: true
                color: Theme.textStrong
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: Theme.spacing

                // Muestra de los colores en uso
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    rightPadding: 8
                    spacing: 6
                    Repeater {
                        model: [Theme.primary, Theme.red, Theme.yellow, Theme.green, Theme.blue, Theme.pink]
                        Rectangle {
                            required property color modelData
                            width: 16; height: 16; radius: 8
                            color: modelData
                            Behavior on color { ColorAnimation { duration: Theme.animNormal } }
                        }
                    }
                }
                Clickable {
                    width: colorsLabel.implicitWidth + 28
                    height: 36
                    radius: 18
                    baseColor: Theme.surface
                    hoverColor: Theme.surfaceHigh
                    active: Wallpapers.colors && Wallpapers.matugen
                    enabled: Wallpapers.matugen
                    onClicked: body.toggleColors()
                    Label {
                        id: colorsLabel
                        anchors.centerIn: parent
                        text: !Wallpapers.matugen ? "Falta instalar matugen" : Wallpapers.colors ? "Colores del fondo" : "Colores DraqOS"
                    }
                }
                Clickable {
                    width: randomLabel.implicitWidth + 28
                    height: 36
                    radius: 18
                    baseColor: Theme.surface
                    hoverColor: Theme.surfaceHigh
                    enabled: Wallpapers.files.length > 1
                    onClicked: Wallpapers.random()
                    Label { id: randomLabel; anchors.centerIn: parent; text: "Al azar" }
                }
            }
        }

        GridView {
            id: grid
            width: body.columns * cellWidth
            height: body.rows * cellHeight
            cellWidth: body.thumbWidth + body.gap
            cellHeight: body.thumbHeight + body.gap
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: Wallpapers.files
            highlightMoveDuration: Theme.animFast

            delegate: Item {
                id: cell
                required property string modelData
                required property int index
                readonly property bool selected: GridView.isCurrentItem
                readonly property bool inUse: modelData === Wallpapers.current
                width: grid.cellWidth
                height: grid.cellHeight

                ClippingRectangle {
                    anchors.fill: parent
                    anchors.margins: body.gap / 2
                    radius: Theme.radius
                    color: Theme.surface

                    Image {
                        id: image
                        anchors.fill: parent
                        // Cada parte por separado: un "#" o un "%" en el nombre romperia la ruta
                        source: "file://" + cell.modelData.split("/").map(encodeURIComponent).join("/")
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(body.thumbWidth * 2, body.thumbHeight * 2)
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
                    }
                    Label {
                        anchors.centerIn: parent
                        width: parent.width - 24
                        horizontalAlignment: Text.AlignHCenter
                        visible: image.status === Image.Error
                        text: "No se puede mostrar"
                        color: Theme.textMuted
                        font.pixelSize: Theme.fontSmall
                    }
                    MouseArea {
                        id: mouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: body.choose(cell.index)
                    }
                    // Nombre, al pasar por encima o con las flechas
                    Rectangle {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 28
                        color: Theme.alpha(Theme.background, 0.8)
                        opacity: cell.selected || mouse.containsMouse ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                        Label {
                            anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                            text: Wallpapers.name(cell.modelData)
                            font.pixelSize: Theme.fontSmall
                        }
                    }
                }
                // Borde por fuera de la imagen, para que no lo tape
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: body.gap / 2 - 3
                    radius: Theme.radius + 3
                    color: "transparent"
                    border.width: cell.selected ? 3 : 0
                    border.color: Theme.primary
                }
                Rectangle {
                    x: body.gap / 2 + 10
                    y: body.gap / 2 + 10
                    width: 24; height: 24; radius: 12
                    visible: cell.inUse
                    color: Theme.primary
                    Icon { anchors.centerIn: parent; name: "check"; font.pixelSize: 15; color: Theme.onPrimary }
                }
            }

            Label {
                anchors.centerIn: parent
                width: parent.width - 40
                visible: Wallpapers.listed && grid.count === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                color: Theme.textMuted
                text: "No hay imágenes. Pon algunas en " + Wallpapers.folders.join(" o ")
            }
        }

        Label {
            width: grid.width
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: Theme.fontSmall
            color: Wallpapers.error !== "" ? Theme.red : Theme.textMuted
            text: Wallpapers.error !== "" ? Wallpapers.error
                : Wallpapers.busy ? "Aplicando…"
                : "Flechas y Enter para elegir  ·  C colores  ·  R al azar  ·  Escape para salir"
        }
    }
}
