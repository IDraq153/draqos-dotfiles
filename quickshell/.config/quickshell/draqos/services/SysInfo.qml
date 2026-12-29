pragma Singleton

// CPU, RAM, temperatura, disco y GPU, leidos de /proc y /sys sin programas extra.
// De la NVIDIA solo se mira si esta dormida: leer sus sensores la despertaria.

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

    // Las GPU y todos los sensores se leen solo mientras un panel los ensena
    readonly property bool detailed: ["controlcenter", "sysinfo"].includes(Panels.current)
    // [{ path, driver, name, integrated, asleep, usage, vramUsed, vramTotal, temperature }]
    // usage de 0 a 1; usage y temperature valen -1 si no se conocen
    property var gpus: []
    readonly property var gpu: gpus.find(g => g.integrated) ?? null
    property var temps: []               // [{ label, value }] en grados
    // Ultimas 40 muestras de 0 a 1, una cada 3 s, la mas nueva al final
    property var history: ({ cpu: [], mem: [] })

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
            if (root.detailed) sensors.running = true;
        }
    }
    onDetailedChanged: if (detailed) sensors.running = true

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: {
            const n = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const now = { idle: n[3] + n[4], total: n.reduce((a, b) => a + b, 0) };
            const last = root.lastCpu;
            if (last && now.total > last.total) {
                root.cpu = 1 - (now.idle - last.idle) / (now.total - last.total);
                root.history = {
                    cpu: [...root.history.cpu, root.cpu].slice(-40),
                    mem: [...root.history.mem, root.mem].slice(-40)
                };
            }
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

    // Que GPU hay se mira una vez; los nombres salen de la lista PCI del sistema
    Process {
        running: true
        command: ["sh", Quickshell.shellPath("scripts/sensores.sh"), "tarjetas"]
        stdout: StdioCollector {
            onStreamFinished: root.gpus = text.split("\n").filter(l => l).map(line => {
                const [path, driver, raw] = line.split("\t");
                const nvidia = driver === "nouveau" || driver === "nvidia";
                // "GA107M [GeForce RTX 3050]" se queda en lo que va entre corchetes
                const name = raw?.match(/\[(.+)\]/)?.[1] ?? raw;
                const brand = nvidia ? "NVIDIA" : driver === "amdgpu" ? "AMD" : driver === "i915" || driver === "xe" ? "Intel" : "";
                return {
                    path, driver, name: (brand + " " + (name || "GPU")).trim(), integrated: !nvidia,
                    asleep: false, usage: -1, vramUsed: 0, vramTotal: 0, temperature: -1
                };
            })
        }
    }
    Process {
        id: sensors
        command: ["sh", Quickshell.shellPath("scripts/sensores.sh"), "leer"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = text.split("\n").map(l => l.split("\t"));
                root.temps = rows.filter(r => r[0] === "temp").map(r => ({ label: r[1], value: Number(r[2]) / 1000 }));
                root.gpus = root.gpus.map(g => {
                    const r = rows.find(r => r[0] === "gpu" && r[1] === g.path);
                    return !r ? g : Object.assign({}, g, {
                        asleep: r[2] === "suspended",
                        usage: r[3] ? Number(r[3]) / 100 : -1,
                        vramUsed: Number(r[4]), vramTotal: Number(r[5]),
                        temperature: r[6] ? Number(r[6]) / 1000 : -1
                    });
                });
            }
        }
    }
}
