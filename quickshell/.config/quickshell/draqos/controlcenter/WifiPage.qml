// Redes Wi-Fi. La clave se entrega a NetworkManager, que es quien la guarda.
import QtQuick
import Quickshell
import Quickshell.Networking
import qs.theme
import qs.components

Page {
    id: root
    readonly property var device: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    property string expanded: ""         // red con la fila abierta
    property string failed: ""           // red cuya conexion fallo
    property string reason: ""

    title: "Wi-Fi"
    on: Networking.wifiEnabled
    note: !device ? "No hay adaptador Wi-Fi" : !on ? "El Wi-Fi está apagado" : nets.values.length === 0 ? "Buscando redes..." : ""
    onToggled: Networking.wifiEnabled = !Networking.wifiEnabled

    // Solo busca redes con esta pagina abierta
    function scan() { if (device && on) device.scannerEnabled = true; }
    onDeviceChanged: scan()
    onOnChanged: scan()
    Component.onCompleted: scan()
    Component.onDestruction: if (device) device.scannerEnabled = false

    // Por tramos de senal, para que la lista no baile
    function bars(n) { return Math.max(0, Math.min(4, Math.round((n?.signalStrength ?? 0) * 4))); }
    function rank(n) { return (n.connected ? 100 : 0) + (n.known ? 50 : 0) + bars(n); }

    component Choice: Clickable {
        property string text
        width: 130
        height: 34
        baseColor: Theme.surfaceHigh
        hoverColor: Theme.outline
        Label { anchors.centerIn: parent; text: parent.text; font.pixelSize: Theme.fontSmall }
    }

    Repeater {
        model: ScriptModel {
            id: nets
            values: !root.on || !root.device ? [] : [...root.device.networks.values]
                .filter(n => n.name !== "")
                .sort((a, b) => root.rank(b) - root.rank(a) || a.name.localeCompare(b.name))
        }
        Card {
            id: row
            required property var modelData
            readonly property string ssid: modelData?.name ?? ""
            readonly property bool linked: modelData?.connected ?? false
            readonly property int security: modelData?.security ?? WifiSecurityType.Unknown
            readonly property bool open: security === WifiSecurityType.Open || security === WifiSecurityType.Owe
            readonly property bool personal: [WifiSecurityType.Sae, WifiSecurityType.Wpa2Psk, WifiSecurityType.WpaPsk].includes(security)
            readonly property bool unfolded: ssid !== "" && root.expanded === ssid
            readonly property bool askKey: unfolded && !linked
            width: parent.width
            height: 48 + (unfolded ? 46 : 0)
            radius: Theme.radiusSmall
            color: Theme.surface
            border.width: 0
            clip: true
            Behavior on height { NumberAnimation { duration: Theme.animFast } }

            function press() {
                root.failed = "";
                if (modelData.stateChanging) return;
                if (unfolded) root.expanded = "";
                else if (linked) root.expanded = ssid;
                else if (modelData.known || open) modelData.connect();
                else if (personal) root.expanded = ssid;
                else Quickshell.execDetached(["kitty", "nmtui", "connect"]);   // redes de empresa
            }
            function send() {
                if (key.text.length < 8) { root.failed = ssid; root.reason = "Mínimo 8 caracteres"; return; }
                root.failed = "";
                modelData.connectWithPsk(key.text);
                key.text = "";
                root.expanded = "";
            }
            onAskKeyChanged: {
                if (askKey) { key.forceActiveFocus(); return; }
                // Devuelve el teclado a la pagina, para que Escape siga sirviendo
                key.focus = false;
                root.forceActiveFocus();
            }

            Connections {
                target: row.modelData
                function onConnectionFailed(reason) {
                    const badKey = reason === ConnectionFailReason.NoSecrets || reason === ConnectionFailReason.WifiAuthTimeout;
                    root.failed = row.ssid;
                    root.reason = badKey ? "Clave incorrecta" : "No se pudo conectar";
                    if (badKey && row.personal) root.expanded = row.ssid;
                }
            }

            Clickable {
                width: parent.width
                height: 48
                active: row.linked
                onClicked: row.press()
                Icon { id: signal; x: 12; anchors.verticalCenter: parent.verticalCenter; name: "wifi" + root.bars(row.modelData) }
                Column {
                    anchors { left: signal.right; leftMargin: 12; right: lock.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                    Label { width: parent.width; text: row.ssid; font.pixelSize: 13; color: Theme.textStrong }
                    Label {
                        width: parent.width
                        visible: text !== ""
                        font.pixelSize: 11
                        color: root.failed === row.ssid ? Theme.red : Theme.textMuted
                        text: root.failed === row.ssid ? root.reason
                            : row.modelData?.state === ConnectionState.Connecting ? "Conectando..."
                            : row.modelData?.state === ConnectionState.Disconnecting ? "Desconectando..."
                            : row.linked ? "Conectada" : row.modelData?.known ? "Guardada" : ""
                    }
                }
                Icon {
                    id: lock
                    visible: !row.open
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    name: "lock"
                    font.pixelSize: 14
                    color: Theme.textMuted
                }
            }

            // Clave de una red nueva
            Rectangle {
                visible: row.askKey
                x: 8
                y: 52
                width: parent.width - 16
                height: 34
                radius: Theme.radiusSmall
                color: Theme.surfaceHigh
                TextInput {
                    id: key
                    anchors { left: parent.left; leftMargin: 12; right: peek.left; verticalCenter: parent.verticalCenter }
                    color: Theme.textStrong
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    echoMode: peek.on ? TextInput.Normal : TextInput.Password
                    clip: true
                    onAccepted: row.send()
                    Keys.onEscapePressed: { text = ""; root.expanded = ""; }
                    Label { visible: key.text === ""; anchors.verticalCenter: parent.verticalCenter; text: "Clave de la red"; font.pixelSize: 13; color: Theme.textMuted }
                }
                IconButton {
                    id: peek
                    property bool on: false
                    anchors { right: ok.left; verticalCenter: parent.verticalCenter }
                    size: 28
                    iconSize: 15
                    icon: on ? "eyeOff" : "eye"
                    onClicked: on = !on
                }
                IconButton {
                    id: ok
                    anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
                    size: 28
                    iconSize: 15
                    icon: "check"
                    iconColor: Theme.primary
                    onClicked: row.send()
                }
            }
            // Red conectada
            Row {
                visible: row.unfolded && row.linked
                x: 8
                y: 52
                spacing: 8
                Choice { text: "Desconectar"; onClicked: { root.expanded = ""; row.modelData.disconnect(); } }
                Choice { text: "Olvidar"; onClicked: { root.expanded = ""; row.modelData.forget(); } }
            }
        }
    }
}
