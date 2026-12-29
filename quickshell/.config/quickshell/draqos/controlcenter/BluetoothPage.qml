// Dispositivos Bluetooth. Busca nuevos solo mientras la pagina esta abierta.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.theme
import qs.components

Page {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter

    title: "Bluetooth"
    on: adapter?.enabled ?? false
    note: !adapter ? "Bluetooth no está disponible"
        : adapter.state === BluetoothAdapterState.Blocked ? "Bloqueado por el modo avión"
        : !on ? "El Bluetooth está apagado" : found.values.length === 0 ? "Buscando dispositivos..." : ""
    onToggled: if (adapter) adapter.enabled = !adapter.enabled

    onOnChanged: search()
    Component.onCompleted: search()
    Component.onDestruction: if (adapter?.discovering) adapter.discovering = false
    function search() { if (on && !adapter.discovering) adapter.discovering = true; }

    function glyph(kind) {
        if (/headset|headphone|audio/.test(kind)) return "headphones";
        if (/mouse/.test(kind)) return "mouse";
        if (/keyboard/.test(kind)) return "keyboard";
        if (/gaming/.test(kind)) return "gamepad";
        return /phone/.test(kind) ? "phone" : "bluetooth";
    }

    Repeater {
        model: ScriptModel {
            id: found
            // Los que no dicen su nombre no ayudan a elegir
            values: !root.on ? [] : [...Bluetooth.devices.values]
                .filter(d => d.paired || d.deviceName !== "")
                .sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || a.name.localeCompare(b.name))
        }
        Clickable {
            id: row
            required property var modelData
            property bool wanted: false  // se conecta al terminar de emparejar
            readonly property bool busy: (modelData?.pairing ?? false)
                || modelData?.state === BluetoothDeviceState.Connecting || modelData?.state === BluetoothDeviceState.Disconnecting
            width: parent.width
            height: 48
            baseColor: Theme.surface
            hoverColor: Theme.surfaceHigh
            active: modelData?.connected ?? false
            onClicked: {
                if (busy) return;
                if (modelData.connected) modelData.disconnect();
                else if (modelData.paired) modelData.connect();
                else { wanted = true; modelData.pair(); }
            }
            onRightClicked: if (modelData.paired) modelData.forget()

            Connections {
                target: row.modelData
                function onPairedChanged() {
                    if (!row.wanted || !row.modelData.paired) return;
                    row.wanted = false;
                    row.modelData.trusted = true;
                    row.modelData.connect();
                }
            }

            Icon { id: kind; x: 12; anchors.verticalCenter: parent.verticalCenter; name: root.glyph(row.modelData?.icon ?? "") }
            Column {
                anchors { left: kind.right; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                Label { width: parent.width; text: row.modelData?.name ?? ""; font.pixelSize: 13; color: Theme.textStrong }
                Label {
                    width: parent.width
                    font.pixelSize: 11
                    color: Theme.textMuted
                    text: {
                        const d = row.modelData;
                        if (!d) return "";
                        if (d.pairing) return "Emparejando...";
                        if (d.state === BluetoothDeviceState.Connecting) return "Conectando...";
                        if (d.connected) return "Conectado" + (d.batteryAvailable ? ", batería " + Math.round(d.battery * 100) + "%" : "");
                        return d.paired ? "Clic derecho: olvidar" : "Nuevo, clic para emparejar";
                    }
                }
            }
        }
    }
}
