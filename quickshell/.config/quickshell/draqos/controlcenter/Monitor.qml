// Monitor del sistema: medidores, grafica de CPU y RAM, GPU, disco, bateria y sensores.
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
    id: root
    spacing: 12

    readonly property var gpu: SysInfo.gpu
    readonly property var otherGpus: SysInfo.gpus.filter(g => g !== gpu)
    function percent(v) { return v < 0 ? "--" : Math.round(v * 100) + "%"; }
    function heat(t) { return t >= 85 ? Theme.red : t >= 70 ? Theme.yellow : Theme.green; }
    function pair(used, total) { return SysInfo.gib(used) + " / " + SysInfo.gib(total) + " GiB"; }

    component Box: Card {
        width: root.width
        radius: Theme.radius
        color: Theme.surface
    }
    component Fact: Item {
        id: fact
        property string icon
        property color tint: Theme.textMuted
        property string label
        property string value
        width: root.width - 28
        height: 20
        Icon { id: glyph; width: 20; anchors.verticalCenter: parent.verticalCenter; name: fact.icon; font.pixelSize: 15; color: fact.tint }
        Label {
            anchors { left: glyph.right; leftMargin: 8; right: amount.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: fact.label
            font.pixelSize: 13
        }
        Label { id: amount; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: fact.value; font.pixelSize: 13; color: Theme.textStrong }
    }

    Box {
        height: 128
        Row {
            anchors.centerIn: parent
            spacing: 12
            Gauge { icon: "cpu"; label: "CPU"; fill: SysInfo.cpu > 0.9 ? Theme.red : Theme.blue; value: SysInfo.cpu; valueText: root.percent(value) }
            Gauge { icon: "memory"; label: "RAM"; fill: SysInfo.mem > 0.9 ? Theme.red : Theme.pink; value: SysInfo.mem; valueText: root.percent(value) }
            Gauge { icon: "gpu"; label: "GPU"; fill: Theme.yellow; value: root.gpu?.usage ?? -1; valueText: root.percent(value) }
            Gauge {
                icon: "temperature"
                label: "Temperatura"
                fill: root.heat(SysInfo.temperature)
                value: SysInfo.temperature / 100
                valueText: SysInfo.temperature < 0 ? "--" : Math.round(SysInfo.temperature) + "°"
            }
        }
    }

    Box {
        height: 112
        Label { x: 14; y: 10; text: "CPU"; color: Theme.blue; font.pixelSize: Theme.fontSmall }
        Label { x: 48; y: 10; text: "RAM  " + root.pair(SysInfo.memUsed, SysInfo.memTotal); color: Theme.pink; font.pixelSize: Theme.fontSmall }
        Label { anchors.right: parent.right; anchors.rightMargin: 14; y: 10; text: "2 min"; color: Theme.textMuted; font.pixelSize: Theme.fontSmall }
        Item {
            anchors { fill: parent; topMargin: 34; leftMargin: 14; rightMargin: 14; bottomMargin: 12 }
            Graph { anchors.fill: parent; values: SysInfo.history.mem; stroke: Theme.pink }
            Graph { anchors.fill: parent; values: SysInfo.history.cpu; stroke: Theme.blue }
        }
    }

    Box {
        height: facts.height + 24
        Column {
            id: facts
            x: 14
            y: 12
            width: parent.width - 28
            spacing: 8

            Fact {
                visible: root.gpu !== null
                icon: "gpu"
                tint: Theme.yellow
                label: root.gpu?.name ?? ""
                value: root.gpu?.vramTotal > 0 ? root.pair(root.gpu.vramUsed, root.gpu.vramTotal) : ""
            }
            Repeater {
                model: root.otherGpus
                Fact {
                    required property var modelData
                    icon: "gpu"
                    tint: modelData.asleep ? Theme.textMuted : Theme.green
                    label: modelData.name
                    value: modelData.asleep ? "Dormida" : "Despierta"
                }
            }
            Fact { icon: "disk"; tint: Theme.green; label: "Disco /"; value: root.pair(SysInfo.diskUsed, SysInfo.diskTotal) }
            Fact {
                visible: Battery.present
                icon: Battery.icon
                tint: Battery.low ? Theme.red : Theme.green
                label: "Batería: " + Battery.statusText.toLowerCase()
                value: Battery.percent + "%" + (Battery.minutes > 0 ? "  " + Math.floor(Battery.minutes / 60) + " h " + Battery.minutes % 60 + " min" : "")
            }
            Flow {
                visible: SysInfo.temps.length > 0
                width: parent.width
                spacing: 6
                Repeater {
                    model: SysInfo.temps.filter(t => t.label !== "Procesador")   // ya tiene su medidor
                    Rectangle {
                        id: chip
                        required property var modelData
                        width: chipText.implicitWidth + 16
                        height: 24
                        radius: 12
                        color: Theme.surfaceHigh
                        Label {
                            id: chipText
                            anchors.centerIn: parent
                            text: chip.modelData.label + " " + Math.round(chip.modelData.value) + "°"
                            font.pixelSize: Theme.fontSmall
                            color: chip.modelData.value >= 70 ? root.heat(chip.modelData.value) : Theme.text
                        }
                    }
                }
            }
        }
    }

    Clickable {
        visible: Panels.available("sysinfo")
        width: parent.width
        height: 40
        radius: Theme.radius
        baseColor: Theme.surface
        hoverColor: Theme.surfaceHigh
        onClicked: Panels.show("sysinfo")
        Row {
            anchors.centerIn: parent
            spacing: 8
            Icon { name: "computer"; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
            Label { text: "Mi equipo"; anchors.verticalCenter: parent.verticalCenter }
        }
    }
}
