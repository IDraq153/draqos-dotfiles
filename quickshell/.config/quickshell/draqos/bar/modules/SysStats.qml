import QtQuick
import qs.theme
import qs.services
import qs.components

Clickable {
    id: root
    implicitWidth: row.width + 14
    implicitHeight: 32
    active: popout.open
    onClicked: Panels.togglePopout(popout)

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon { name: "cpu"; color: SysInfo.cpu > 0.9 ? Theme.red : Theme.blue; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
        // Ancho fijo para que la barra no baile
        Label { text: Math.round(SysInfo.cpu * 100) + "%"; width: 32; font.pixelSize: Theme.fontSmall + 1; anchors.verticalCenter: parent.verticalCenter }
        Icon { name: "memory"; color: SysInfo.mem > 0.9 ? Theme.red : Theme.pink; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
        Label { text: Math.round(SysInfo.mem * 100) + "%"; width: 32; font.pixelSize: Theme.fontSmall + 1; anchors.verticalCenter: parent.verticalCenter }
    }

    Popout {
        id: popout
        target: root
        Column {
            spacing: 8
            Meter { icon: "cpu"; label: "CPU"; fill: Theme.blue; value: SysInfo.cpu; valueText: Math.round(value * 100) + "%" }
            Meter { icon: "memory"; label: "RAM"; fill: Theme.pink; value: SysInfo.mem; valueText: SysInfo.gib(SysInfo.memUsed) + " / " + SysInfo.gib(SysInfo.memTotal) + " GiB" }
            Meter {
                visible: SysInfo.swapTotal > 0
                icon: "memory"; label: "Swap"; fill: Theme.textMuted
                value: SysInfo.swapTotal > 0 ? SysInfo.swapUsed / SysInfo.swapTotal : 0
                valueText: SysInfo.gib(SysInfo.swapUsed) + " / " + SysInfo.gib(SysInfo.swapTotal) + " GiB"
            }
            Meter {
                visible: SysInfo.temperature >= 0
                icon: "temperature"; label: "Temperatura"
                fill: SysInfo.temperature >= 85 ? Theme.red : Theme.yellow
                value: SysInfo.temperature / 100; valueText: Math.round(SysInfo.temperature) + " °C"
            }
            Meter { icon: "disk"; label: "Disco /"; fill: Theme.green; value: SysInfo.disk; valueText: SysInfo.gib(SysInfo.diskUsed) + " / " + SysInfo.gib(SysInfo.diskTotal) + " GiB" }
        }
    }
}
