// Lista de notificaciones guardadas. Se abre con la campana de la barra.
import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

Panel {
    name: "notifications"
    position: "top"

    Column {
        id: page
        readonly property int count: Notifs.list.length
        width: 440
        spacing: 14
        focus: true

        SystemClock { id: clock; precision: SystemClock.Minutes }
        function age(ms) {
            const min = Math.floor((clock.date.getTime() - ms) / 60000);
            if (min < 1) return "ahora";
            if (min < 60) return "hace " + min + " min";
            if (min < 1440) return "hace " + Math.floor(min / 60) + " h";
            return new Date(ms).toLocaleString(Config.locale, "d MMM");
        }

        Keys.onUpPressed: view.flick(0, 900)
        Keys.onDownPressed: view.flick(0, -900)
        Keys.onDeletePressed: Notifs.clear()

        Item {
            width: parent.width
            height: 36
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Notificaciones" + (page.count > 0 ? "  " + page.count : "")
                font { pixelSize: Theme.fontLarge; bold: true }
                color: Theme.textStrong
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                Clickable {
                    width: quiet.width + 24
                    height: 32
                    radius: 16
                    baseColor: Theme.surface
                    active: Notifs.silenced
                    onClicked: Notifs.silenced = !Notifs.silenced
                    Row {
                        id: quiet
                        anchors.centerIn: parent
                        spacing: 6
                        Icon { name: "bellOff"; font.pixelSize: 15; color: Notifs.silenced ? Theme.primary : Theme.text; anchors.verticalCenter: parent.verticalCenter }
                        Label { text: "No molestar"; font.pixelSize: Theme.fontSmall; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                IconButton { size: 32; icon: "trash"; enabled: page.count > 0; baseColor: Theme.surface; onClicked: Notifs.clear() }
            }
        }

        Column {
            visible: page.count === 0
            width: parent.width
            topPadding: 40
            bottomPadding: 40
            spacing: 10
            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "cat"; font.pixelSize: 48; color: Theme.outline }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Nada pendiente"; color: Theme.textMuted }
        }

        ListView {
            id: view
            visible: page.count > 0
            width: parent.width
            height: Math.min(contentHeight, (Panels.focusedScreen?.height ?? 1080) * 0.65)
            clip: true
            spacing: 10
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: Notifs.list }
            delegate: NotificationCard {
                required property var modelData
                notif: modelData
                width: view.width
                bodyLines: 8
                color: Theme.surface
                age: page.age(Notifs.times[modelData?.id] ?? Date.now())
            }
            displaced: Transition { NumberAnimation { property: "y"; duration: Theme.animNormal; easing.type: Easing.OutCubic } }
        }
    }
}
