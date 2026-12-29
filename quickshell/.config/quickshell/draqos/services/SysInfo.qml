pragma Singleton

// CPU, RAM, temperatura y disco, leidos de /proc y /sys sin programas extra.
// La GPU NVIDIA no se consulta aqui a proposito: leerla la despierta.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property real cpu: 0                 // 0 a 1
    property real memUsed: 0             // bytes
    property real memTotal: 0
    readonly property real mem: memTotal > 0 ? memUsed / memTotal : 0
    property real swapUsed: 0
    property real swapTotal: 0
    property real temperature: -1        // grados del procesador; -1 si no hay sensor
    property real diskUsed: 0            // bytes de /
    property real diskTotal: 0
    readonly property real disk: diskTotal > 0 ? diskUsed / diskTotal : 0

    function gib(bytes) { return (bytes / 1073741824).toFixed(1); }

    property var lastCpu: null

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            if (temp.path !== "") temp.reload();
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const n = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const now = { idle: n[3] + n[4], total: n.reduce((a, b) => a + b, 0) };
            const last = root.lastCpu;
            if (last && now.total > last.total)
                root.cpu = 1 - (now.idle - last.idle) / (now.total - last.total);
            root.lastCpu = now;
        }
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: {
            const kb = {};
            for (const line of text().split("\n")) {
                const m = line.match(/^(\w+):\s+(\d+)/);
                if (m) kb[m[1]] = Number(m[2]) * 1024;
            }
            root.memTotal = kb.MemTotal;
            root.memUsed = kb.MemTotal - kb.MemAvailable;
            root.swapTotal = kb.SwapTotal;
            root.swapUsed = kb.SwapTotal - kb.SwapFree;
        }
    }

    // Busca una vez el sensor del procesador (k10temp en AMD, coretemp en Intel)
    Process {
        running: true
        command: ["sh", "-c", "for d in /sys/class/hwmon/hwmon*; do case $(cat $d/name) in k10temp|zenpower|coretemp) echo $d/temp1_input; exit;; esac; done"]
        stdout: StdioCollector { onStreamFinished: temp.path = text.trim() }
    }
    FileView {
        id: temp
        printErrors: false
        onLoaded: root.temperature = Number(text()) / 1000
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: df.running = true
    }
    Process {
        id: df
        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = text.trim().split("\n").pop().trim().split(/\s+/).map(Number);
                if (n.length === 2) { root.diskUsed = n[0]; root.diskTotal = n[1]; }
            }
        }
    }
}
