import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.theme
import qs.services

// Puntos de los espacios de trabajo: alargado el actual, claro si tiene ventanas.
Item {
    id: root
    property var screen: null
    readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
    readonly property int activeId: monitor?.activeWorkspace?.id ?? -1
    // Siempre los primeros de config.json, mas los que existan por encima
    readonly property var ids: {
        const list = [];
        for (let i = 1; i <= Config.workspaces; i++) list.push(i);
        for (const w of Hyprland.workspaces.values)
            if (w.id > Config.workspaces && (w.monitor === null || w.monitor === monitor)) list.push(w.id);
        return list;
    }

    function go(id) {
        Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.focus({ workspace = " + id + " })" : "workspace " + id);
    }

    implicitWidth: row.width + 12
    implicitHeight: 32

    WheelHandler {
        property int rest: 0
        onWheel: event => {
            rest += event.angleDelta.y;
            if (Math.abs(rest) < 120) return;
            const next = root.activeId + (rest > 0 ? -1 : 1);
            rest = 0;
            if (next >= 1 && next <= 10) root.go(next);
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        Repeater {
            model: ScriptModel { values: root.ids }
            Item {
                id: slot
                required property int modelData
                readonly property var workspace: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
                readonly property bool active: root.activeId === modelData
                readonly property bool occupied: (workspace?.toplevels.values.length ?? 0) > 0
                width: dot.width + 6
                height: 32

                Rectangle {
                    id: dot
                    anchors.centerIn: parent
                    width: slot.active ? 28 : 10
                    height: 10
                    radius: 5
                    color: slot.active ? Theme.primary
                        : slot.workspace?.urgent ? Theme.yellow
                        : mouse.containsMouse ? Theme.textStrong
                        : slot.occupied ? Theme.textMuted : Theme.surfaceHigh
                    Behavior on width { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: Theme.animFast } }
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.go(slot.modelData)
                }
            }
        }
    }
}
