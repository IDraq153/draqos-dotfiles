pragma Singleton

// Conexion actual (NetworkManager) y direccion IP.

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: root
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi && d.connected) ?? null
    readonly property var device: wired ?? wifi
    readonly property bool connected: device !== null
    readonly property var wifiNetwork: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property real signalStrength: wifiNetwork?.signalStrength ?? 0
    readonly property string name: wired ? "Cable" : wifiNetwork?.name ?? (connected ? "Wi-Fi" : "Sin red")
    property string ip: ""

    readonly property string icon: wired ? "ethernet" : !wifi ? "wifiOff"
        : "wifi" + Math.max(0, Math.min(4, Math.round(signalStrength * 4)))

    // La IP llega un poco despues que la conexion
    onDeviceChanged: { ip = ""; wait.restart(); }
    function refreshIp() { route.running = true; }
    Timer { id: wait; interval: 1500; running: true; onTriggered: root.refreshIp() }

    // Solo mira la tabla de rutas local, no envia nada a esa direccion
    Process {
        id: route
        command: ["ip", "-4", "route", "get", "1.1.1.1"]
        stdout: StdioCollector { onStreamFinished: root.ip = text.match(/src (\S+)/)?.[1] ?? "" }
    }
}
