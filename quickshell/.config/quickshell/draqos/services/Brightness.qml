pragma Singleton

// Brillo de la pantalla con brightnessctl, con la misma curva que las teclas.
// Llama a refresh() antes de mostrarlo.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool available: false
    property real value: 0               // 0 a 1

    function refresh() { if (!set.running) get.running = true; }
    function change(v) {
        value = Math.max(0.05, Math.min(1, v));
        if (!set.running) set.send();
    }

    Process {
        id: get
        command: ["brightnessctl", "-e4", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = text.match(/,(\d+)%,/);
                root.available = m !== null;
                if (m) root.value = Number(m[1]) / 100;
            }
        }
    }
    // Una orden a la vez: al arrastrar solo se manda el ultimo valor
    Process {
        id: set
        property int sent: -1
        function send() {
            sent = Math.round(root.value * 100);
            command = ["brightnessctl", "-q", "-e4", "-n2", "-c", "backlight", "set", sent + "%"];
            running = true;
        }
        onExited: if (Math.round(root.value * 100) !== sent) send()
    }
}
