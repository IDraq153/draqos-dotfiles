pragma Singleton

// Bateria leida de /sys (no necesita upower).

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool present: false
    property int percent: 0
    property string status: ""           // Charging, Discharging, Full, Not charging
    property real watts: 0
    property int minutes: 0              // para vaciarse o llenarse; 0 si no se sabe
    property int health: 0               // % de la capacidad original
    readonly property bool charging: status === "Charging"
    readonly property bool low: present && status === "Discharging" && percent <= 25
    readonly property bool critical: low && percent <= 10

    readonly property string statusText: ({
        "Charging": "Cargando", "Discharging": "En uso", "Full": "Completa", "Not charging": "Conectada, sin cargar"
    })[status] ?? "Desconocido"
    readonly property string icon: charging ? "batteryCharging" : critical ? "batteryAlert"
        : "battery" + Math.max(1, Math.round(percent / 10)) * 10

    Process {
        running: true
        command: ["sh", "-c", "for d in /sys/class/power_supply/BAT*; do [ -e $d/uevent ] && echo $d/uevent && exit; done"]
        stdout: StdioCollector { onStreamFinished: file.path = text.trim() }
    }
    Timer {
        interval: 10000
        running: file.path !== ""
        repeat: true
        onTriggered: file.reload()
    }
    FileView {
        id: file
        printErrors: false
        onLoaded: {
            const v = {};
            for (const line of text().split("\n")) {
                const at = line.indexOf("=");
                if (at > 0) v[line.slice(13, at)] = line.slice(at + 1);   // quita POWER_SUPPLY_
            }
            // Segun el fabricante vienen ENERGY/POWER (uWh, uW) o CHARGE/CURRENT (uAh, uA)
            const volts = v.ENERGY_FULL ? 1 : Number(v.VOLTAGE_NOW) / 1e6;
            const now = Number(v.ENERGY_NOW ?? v.CHARGE_NOW) * volts / 1e6;
            const full = Number(v.ENERGY_FULL ?? v.CHARGE_FULL) * volts / 1e6;
            const design = Number(v.ENERGY_FULL_DESIGN ?? v.CHARGE_FULL_DESIGN) * volts / 1e6;
            const power = Math.abs(Number(v.POWER_NOW ?? v.CURRENT_NOW) * volts / 1e6) || 0;
            root.percent = Number(v.CAPACITY);
            root.status = v.STATUS ?? "";
            root.watts = power;
            root.health = design > 0 ? Math.round(full / design * 100) : 0;
            const left = root.charging ? full - now : root.status === "Discharging" ? now : 0;
            root.minutes = power > 0.5 && left > 0 ? Math.round(left / power * 60) : 0;
            root.present = true;
        }
    }
}
