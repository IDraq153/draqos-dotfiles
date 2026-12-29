// Menu de clic derecho: ventanas abiertas, acciones de la app y fijar.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.theme
import qs.components
import qs.services

LazyLoader {
    id: root
    required property Item target
    required property string app
    readonly property bool open: Panels.popout === root
    active: open

    PopupWindow {
        id: popup
        readonly property int rowWidth: 260
        readonly property var windows: DockApps.windows[root.app] ?? []
        readonly property var entry: DockApps.entry(root.app)

        visible: true
        color: "transparent"
        implicitWidth: card.width
        implicitHeight: 480              // fijo, ver components/Popout.qml
        mask: Region { item: card }
        anchor {
            item: root.target
            edges: Edges.Top
            gravity: Edges.Top
            adjustment: PopupAdjustment.Slide
        }

        HyprlandFocusGrab {
            active: true
            windows: [popup, root.target.QsWindow.window]
            onCleared: if (root.open) Panels.close()
        }

        component MenuRow: Clickable {
            property alias text: label.text
            property int reserved: 0
            width: popup.rowWidth
            height: 32
            Label {
                id: label
                anchors { left: parent.left; leftMargin: 10; right: parent.right; rightMargin: 10 + parent.reserved; verticalCenter: parent.verticalCenter }
            }
        }
        component Separator: Item {
            width: popup.rowWidth
            height: 9
            Rectangle { anchors.centerIn: parent; width: parent.width - 16; height: 1; color: Theme.outline }
        }

        Card {
            id: card
            y: parent.height - height - 12
            width: column.width + Theme.spacing * 2
            height: column.height + Theme.spacing * 2
            focus: true
            Keys.onEscapePressed: Panels.close()
            NumberAnimation on opacity { from: 0; to: 1; duration: Theme.animNormal }

            Column {
                id: column
                x: Theme.spacing
                y: Theme.spacing
                spacing: 2

                Label {
                    width: popup.rowWidth
                    leftPadding: 10
                    height: 24
                    text: DockApps.title(root.app)
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSmall
                }
                Repeater {
                    model: popup.windows
                    MenuRow {
                        required property var modelData
                        text: modelData.title || DockApps.title(root.app)
                        reserved: 28
                        active: modelData.activated
                        onClicked: { DockApps.focus(modelData); Panels.close(); }
                        onMiddleClicked: modelData.close()
                        IconButton {
                            anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
                            size: 28
                            icon: "close"
                            iconSize: 14
                            onClicked: parent.modelData.close()
                        }
                    }
                }
                Separator { visible: popup.windows.length > 0 }
                Repeater {
                    model: popup.entry?.actions ?? []
                    MenuRow {
                        required property var modelData
                        text: modelData.name
                        onClicked: { DockApps.run(modelData.command); Panels.close(); }
                    }
                }
                MenuRow {
                    visible: popup.entry !== null
                    text: popup.windows.length > 0 ? "Abrir otra" : "Abrir"
                    onClicked: { DockApps.launch(root.app); Panels.close(); }
                }
                MenuRow {
                    text: DockApps.isPinned(root.app) ? "Quitar del dock" : "Fijar al dock"
                    onClicked: { const app = root.app; Panels.close(); DockApps.togglePin(app); }
                }
                MenuRow {
                    visible: popup.windows.length > 0
                    text: popup.windows.length > 1 ? "Cerrar todas" : "Cerrar"
                    onClicked: { DockApps.closeAll(root.app); Panels.close(); }
                }
            }
        }
    }
}
