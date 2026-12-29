// Centro de control: controles rapidos a la izquierda y monitor a la derecha.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services

Panel {
    name: "controlcenter"
    position: "top"

    FocusScope {
        id: body
        property string page: ""         // "", "wifi" o "bluetooth"
        width: 768
        height: Math.max(480, controls.implicitHeight, monitor.y + monitor.implicitHeight)
        focus: true
        // Escape vuelve de una pagina; en la principal cierra el panel
        Keys.onEscapePressed: event => {
            event.accepted = page !== "";
            page = "";
        }
        onPageChanged: if (page === "") forceActiveFocus()
        Component.onCompleted: { Brightness.refresh(); Net.refreshIp(); }

        Column {
            id: controls
            visible: body.page === ""
            width: 356
            spacing: 12

            Item {
                width: parent.width
                height: 36
                Label { anchors.verticalCenter: parent.verticalCenter; text: "Centro de control"; font.pixelSize: Theme.fontLarge; font.bold: true; color: Theme.textStrong }
                Row {
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    IconButton { icon: "lock"; baseColor: Theme.surface; onClicked: { Panels.close(); Quickshell.execDetached(["loginctl", "lock-session"]); } }
                    IconButton { icon: "power"; iconColor: Theme.red; baseColor: Theme.surface; onClicked: Panels.show("session") }
                }
            }

            Grid {
                columns: 2
                spacing: 12
                Tile {
                    icon: on ? "wifi4" : "wifiOff"
                    title: "Wi-Fi"
                    detail: !available ? "No disponible" : !Networking.wifiHardwareEnabled ? "Bloqueado" : !on ? "Apagado" : Net.wifiNetwork?.name ?? "Sin conectar"
                    available: Networking.devices.values.some(d => d.type === DeviceType.Wifi)
                    on: Networking.wifiEnabled
                    hasPage: true
                    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled
                    onOpened: body.page = "wifi"
                }
                Tile {
                    readonly property var adapter: Bluetooth.defaultAdapter
                    readonly property var linked: Bluetooth.devices.values.filter(d => d.connected)
                    icon: !on ? "bluetoothOff" : linked.length > 0 ? "bluetoothOn" : "bluetooth"
                    title: "Bluetooth"
                    detail: !available ? "No disponible" : adapter.state === BluetoothAdapterState.Blocked ? "Bloqueado" : !on ? "Apagado"
                        : linked.length === 1 ? linked[0].name : linked.length > 1 ? linked.length + " conectados" : "Encendido"
                    available: adapter !== null
                    on: adapter?.enabled ?? false
                    hasPage: true
                    onToggled: adapter.enabled = !adapter.enabled
                    onOpened: body.page = "bluetooth"
                }
                Tile {
                    icon: on ? "bellOff" : "bell"
                    title: "No molestar"
                    detail: on ? "Solo urgentes" : "Apagado"
                    on: Notifs.silenced
                    onToggled: Notifs.silenced = !Notifs.silenced
                }
                Tile {
                    readonly property var mic: Audio.source?.audio ?? null
                    icon: on ? "microphone" : "microphoneOff"
                    title: "Micrófono"
                    detail: !available ? "No disponible" : on ? "Encendido" : "Silenciado"
                    available: mic !== null
                    on: mic !== null && !Audio.micMuted
                    onToggled: mic.muted = !mic.muted
                }
                Tile {
                    icon: on ? "coffee" : "coffeeOff"
                    title: "Siempre activa"
                    detail: on ? "No se bloquea sola" : "Apagado"
                    on: Awake.active
                    onToggled: Awake.active = !Awake.active
                }
                Tile {
                    icon: "screenshot"
                    title: "Capturar"
                    detail: "Elegir una zona"
                    // Lo mismo que Super + O, una vez cerrado el panel
                    onToggled: {
                        Panels.close();
                        Quickshell.execDetached(["sh", "-c", 'sleep 0.4; zona=$(slurp) || exit; mkdir -p ~/Capturas; grim -g "$zona" - | tee ~/Capturas/captura-$(date +%F-%H%M%S).png | wl-copy']);
                    }
                }
            }

            Card {
                width: parent.width
                height: sliders.height + 28
                radius: Theme.radius
                color: Theme.surface
                Column {
                    id: sliders
                    x: 14
                    y: 14
                    width: parent.width - 28
                    spacing: 10
                    Slider {
                        width: parent.width
                        enabled: Audio.ready
                        icon: Audio.icon
                        value: Audio.volume
                        fill: Audio.muted ? Theme.textMuted : Theme.pink
                        onMoved: v => Audio.setVolume(v)
                        onIconClicked: Audio.toggleMute()
                    }
                    Slider {
                        width: parent.width
                        visible: Brightness.available
                        icon: "brightness"
                        value: Brightness.value
                        fill: Theme.yellow
                        onMoved: v => Brightness.change(v)
                    }
                }
            }

            Card {
                visible: Media.active
                width: parent.width
                height: 76
                radius: Theme.radius
                color: Theme.surface
                ClippingRectangle {
                    id: cover
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 52
                    height: 52
                    radius: Theme.radiusSmall
                    color: Theme.surfaceHigh
                    Icon { anchors.centerIn: parent; name: "music"; color: Theme.textMuted }
                    Image {
                        anchors.fill: parent
                        source: Media.art
                        sourceSize { width: 104; height: 104 }
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
                Column {
                    anchors { left: cover.right; leftMargin: 12; right: keys.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: Media.title; font.pixelSize: 13; font.bold: true; color: Theme.textStrong }
                    Label { width: parent.width; text: Media.artist; font.pixelSize: Theme.fontSmall; color: Theme.textMuted }
                }
                Row {
                    id: keys
                    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    IconButton { size: 32; icon: "previous"; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
                    IconButton { size: 32; icon: Media.playing ? "pause" : "play"; enabled: Media.player?.canTogglePlaying ?? false; onClicked: Media.player.togglePlaying() }
                    IconButton { size: 32; icon: "next"; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
                }
            }
        }

        Loader {
            width: 356
            height: parent.height
            active: body.page !== ""
            focus: active
            sourceComponent: body.page === "wifi" ? wifi : bluetooth
        }
        Component { id: wifi; WifiPage { onBack: body.page = "" } }
        Component { id: bluetooth; BluetoothPage { onBack: body.page = "" } }

        Label { x: 380; height: 36; text: "Sistema"; font.pixelSize: Theme.fontLarge; font.bold: true; color: Theme.textStrong }
        Label { anchors.right: parent.right; height: 36; text: Net.name + (Net.ip ? "  " + Net.ip : ""); font.pixelSize: Theme.fontSmall; color: Theme.textMuted }
        Monitor { id: monitor; x: 380; y: 48; width: 388 }
    }
}
