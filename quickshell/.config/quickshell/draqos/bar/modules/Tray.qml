import QtQuick
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services
import qs.components

Row {
    id: root
    readonly property bool shown: SystemTray.items.values.length > 0
    spacing: 2

    Repeater {
        model: SystemTray.items
        Clickable {
            id: entry
            required property var modelData
            implicitWidth: 28
            implicitHeight: 32
            active: popout.open
            onClicked: {
                if (modelData.onlyMenu) Panels.togglePopout(popout);
                else modelData.activate();
            }
            onRightClicked: if (modelData.hasMenu) Panels.togglePopout(popout)
            onMiddleClicked: modelData.secondaryActivate()
            onScrolled: steps => modelData.scroll(steps * 120, false)

            IconImage { anchors.centerIn: parent; implicitSize: 18; source: entry.modelData.icon; asynchronous: true }
            Tooltip { target: entry; shown: entry.hovered; text: entry.modelData.tooltipTitle || entry.modelData.title || entry.modelData.id }
            Popout {
                id: popout
                target: entry
                TrayMenu { menu: entry.modelData.menu }
            }
        }
    }
}
