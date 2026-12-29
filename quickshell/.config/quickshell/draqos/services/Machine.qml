pragma Singleton

// Datos del equipo que cambian poco: nombre, kernel, discos, paquetes, cache...
// Lo que se mueve cada segundo (CPU, RAM, GPU, temperaturas) esta en SysInfo.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string host: ""
    property string model: ""
    property string cpuName: ""
    property string kernel: ""
    property string os: ""
    property var bootTime: null

    property var disks: []               // [{ source, type, size, used, free, mount }]
    property int packages: 0
    property int foreign: 0              // instalados desde el AUR
    property int orphans: 0
    property real cacheSize: 0           // bytes
    property string aurHelper: ""        // paru, yay o vacio
    property var lastUpgrade: null       // Date de la ultima actualizacion completa
    property bool rebootNeeded: false    // el kernel en uso ya no es el instalado

    function refresh() { local.running = true; }

    // Los subvolumenes de btrfs repiten disco: se deja el punto de montaje mas corto
    function addDisk(list, f) {
        const d = { source: f[0], type: f[1], size: Number(f[2]), used: Number(f[3]), free: Number(f[4]), mount: f.slice(5).join(" ") };
        const same = list.findIndex(x => x.source === d.source);
        if (same < 0) list.push(d);
        else if (d.mount.length < list[same].mount.length) list[same] = d;
    }

    Process {
        id: local
        running: true
        command: [Quickshell.env("HOME") + "/.local/bin/draqos-mantenimiento", "estado"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = {};
                const disks = [];
                for (const line of text.split("\n")) {
                    const f = line.trim().split(/\s+/);
                    if (f[0] === "disco") root.addDisk(disks, f.slice(1));
                    else v[f[0]] = f[1] ?? "";
                }
                root.disks = disks;
                root.packages = Number(v.paquetes) || 0;
                root.foreign = Number(v.ajenos) || 0;
                root.orphans = Number(v.huerfanos) || 0;
                root.cacheSize = Number(v.cache) || 0;
                root.aurHelper = v.ayudante ?? "";
                root.rebootNeeded = v.reinicio === "1";
                // pacman escribe -0500 y Date necesita -05:00
                const when = new Date((v.ultima ?? "").replace(/([+-]\d\d)(\d\d)$/, "$1:$2"));
                root.lastUpgrade = isNaN(when) ? null : when;
            }
        }
    }

    // Una sola lectura al arrancar
    Process {
        running: true
        command: ["sh", "-c", "cat /proc/sys/kernel/hostname; echo $(cat /sys/class/dmi/id/product_name 2>/dev/null); uname -r; . /etc/os-release; echo $PRETTY_NAME; sed -n 's/^model name[^:]*: //p' /proc/cpuinfo | head -n1; sed -n 's/^btime //p' /proc/stat"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n");
                root.host = l[0];
                root.model = l[1];
                root.kernel = l[2];
                root.os = l[3];
                root.cpuName = l[4].replace(/\((R|TM)\)/g, "").replace(/ (w\/|with) .*| \d+-Core Processor.*| @.*/, "").trim();
                root.bootTime = new Date(Number(l[5]) * 1000);
            }
        }
    }
}
