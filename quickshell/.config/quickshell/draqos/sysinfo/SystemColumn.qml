// Columna izquierda: rendimiento, discos y datos del equipo.
import QtQuick
import qs.theme
import qs.components
import qs.services

Column {
    id: root
    spacing: 12

    property date now: new Date()
    Timer { interval: 30000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // SysInfo.gpus: [{ name, driver, integrated, asleep, usage, vramUsed, vramTotal, temperature }]
    readonly property var gpus: SysInfo.gpus

    function percent(v) { return Math.round(v * 100) + "%"; }
    function level(v, normal) { return v > 0.9 ? Theme.red : normal; }
    function duration(ms) {
        const m = Math.max(0, Math.floor(ms / 60000));
        const d = Math.floor(m / 1440), h = Math.floor(m % 1440 / 60);
        return (d ? d + " d " : "") + (d || h ? h + " h " : "") + m % 60 + " min";
    }
    function gpuText(g) {
        if (g.asleep) return "Dormida";
        const parts = [];
        if (g.usage >= 0) parts.push(percent(g.usage));
        if (g.temperature >= 0) parts.push(Math.round(g.temperature) + " °C");
        return parts.join(" · ") || "Activa";
    }

    Section {
        id: load
        width: parent.width
        icon: "cpu"
        title: "Rendimiento"

        Meter {
            width: parent.width
            icon: "cpu"; label: "CPU"
            fill: root.level(value, Theme.blue)
            value: SysInfo.cpu
            valueText: root.percent(value) + (SysInfo.temperature >= 0 ? " · " + Math.round(SysInfo.temperature) + " °C" : "")
        }
        Meter {
            width: parent.width
            icon: "memory"; label: "RAM"
            fill: root.level(value, Theme.pink)
            value: SysInfo.mem
            valueText: SysInfo.gib(SysInfo.memUsed) + " de " + SysInfo.gib(SysInfo.memTotal) + " GiB"
        }
        Repeater {
            model: root.gpus
            Meter {
                required property var modelData
                width: parent.width
                icon: "gpu"
                label: modelData.integrated ? "GPU integrada" : "GPU dedicada"
                fill: modelData.asleep ? Theme.textMuted : root.level(value, Theme.yellow)
                value: Math.max(0, modelData.usage)
                valueText: root.gpuText(modelData)
            }
        }
        // Resto de sensores: SSD, Wi-Fi...
        InfoRow {
            label: "Otras temperaturas"
            value: SysInfo.temps.filter(t => !/^(Procesador|Gráfica)$/.test(t.label))
                .map(t => t.label + " " + Math.round(t.value) + "°").join("  ")
        }
    }

    Section {
        width: parent.width
        icon: "disk"
        title: "Discos"
        Repeater {
            model: Machine.disks
            Meter {
                required property var modelData
                width: parent.width
                icon: "disk"
                label: modelData.mount
                fill: root.level(value, Theme.green)
                value: modelData.size > 0 ? 1 - modelData.free / modelData.size : 0
                valueText: SysInfo.gib(modelData.free) + " GiB libres de " + SysInfo.gib(modelData.size)
            }
        }
    }

    Section {
        width: parent.width
        icon: "computer"
        title: "Equipo"
        spacing: 0
        InfoRow { label: "Sistema"; value: Machine.os + " (rolling)" }
        InfoRow {
            label: "Kernel"
            value: Machine.kernel + (Machine.rebootNeeded ? " · falta reiniciar" : "")
            valueColor: Machine.rebootNeeded ? Theme.yellow : Theme.textStrong
        }
        InfoRow { label: "Encendido hace"; value: Machine.bootTime ? root.duration(root.now - Machine.bootTime) : "" }
        InfoRow { label: "Procesador"; value: Machine.cpuName }
        Repeater {
            model: root.gpus
            InfoRow {
                required property var modelData
                label: modelData.integrated ? "GPU integrada" : "GPU dedicada"
                value: modelData.name + " (" + modelData.driver + ")"
            }
        }
        InfoRow {
            label: "Batería"
            value: !Battery.present ? "" : Battery.percent + "% · " + Battery.statusText
                + (Battery.minutes > 0 ? " · " + root.duration(Battery.minutes * 60000) : "")
                + (Battery.health > 0 ? " · salud " + Battery.health + "%" : "")
            valueColor: Battery.low ? Theme.red : Theme.textStrong
        }
        InfoRow {
            label: "Red"
            value: Net.name + (Net.wifiNetwork && !Net.wired ? " · señal " + root.percent(Net.signalStrength) : "")
        }
        InfoRow { label: "IP local"; value: Net.ip }
    }
}
