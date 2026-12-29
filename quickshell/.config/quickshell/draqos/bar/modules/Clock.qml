import QtQuick
import Quickshell
import qs.theme
import qs.services
import qs.components

Clickable {
    id: root
    implicitWidth: row.width + 14
    implicitHeight: 32
    active: popout.open
    onClicked: Panels.togglePopout(popout)

    SystemClock { id: clock; precision: SystemClock.Minutes }
    function capital(s) { return s.charAt(0).toUpperCase() + s.slice(1); }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Label {
            anchors.verticalCenter: parent.verticalCenter
            // Qt.formatDateTime usa AM/PM; el idioma solo afecta a la fecha
            text: Qt.formatDateTime(clock.date, Config.clock24h ? "HH:mm" : "h:mm AP")
            font { pixelSize: Theme.fontNormal + 2; weight: Font.Black }
            color: Theme.textStrong
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: root.capital(clock.date.toLocaleString(Config.locale, "dddd")); font.pixelSize: 11; lineHeight: 0.9 }
            Label { text: clock.date.toLocaleString(Config.locale, "d MMM").replace(".", ""); font.pixelSize: 11; lineHeight: 0.9; color: Theme.textMuted }
        }
    }

    Popout {
        id: popout
        target: root
        Calendar { today: clock.date }
    }
}
