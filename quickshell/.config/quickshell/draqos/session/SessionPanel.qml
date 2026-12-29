// Menu de sesion. Cerrar sesion, reiniciar y apagar piden una segunda pulsacion.
import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

Panel {
    name: "session"

    Column {
        id: body
        spacing: 20
        focus: true
        property int selected: 0
        property int armed: -1

        readonly property var options: [
            { icon: "lock", text: "Bloquear", ask: false, run: ["loginctl", "lock-session"] },
            { icon: "sleep", text: "Suspender", ask: false, run: ["systemctl", "suspend"] },
            { icon: "logout", text: "Cerrar sesión", ask: true,
              run: ["sh", "-c", "command -v hyprshutdown >/dev/null && exec hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"] },
            { icon: "restart", text: "Reiniciar", ask: true, run: ["systemctl", "reboot"] },
            { icon: "power", text: "Apagar", ask: true, run: ["systemctl", "poweroff"] }
        ]

        function press(i) {
            selected = i;
            if (options[i].ask && armed !== i) {
                armed = i;
                disarm.restart();
                return;
            }
            Panels.close();
            Quickshell.execDetached(options[i].run);
        }
        function move(step) {
            armed = -1;
            selected = (selected + step + options.length) % options.length;
        }

        Keys.onLeftPressed: move(-1)
        Keys.onRightPressed: move(1)
        Keys.onTabPressed: move(1)
        Keys.onReturnPressed: event => { if (!event.isAutoRepeat) press(selected); }
        Keys.onEnterPressed: event => { if (!event.isAutoRepeat) press(selected); }

        Timer { id: disarm; interval: 4000; onTriggered: body.armed = -1 }

        Row {
            spacing: 12
            Repeater {
                model: body.options
                Clickable {
                    id: option
                    required property var modelData
                    required property int index
                    readonly property bool armed: body.armed === index
                    width: 112
                    height: 104
                    radius: Theme.radiusLarge
                    baseColor: Theme.surface
                    hoverColor: Theme.surfaceHigh
                    activeColor: Theme.red
                    active: armed
                    border.width: body.selected === index ? 2 : 0
                    border.color: Theme.primary
                    onClicked: body.press(index)

                    Column {
                        anchors.centerIn: parent
                        spacing: 10
                        Icon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: option.modelData.icon
                            font.pixelSize: 30
                            color: option.armed ? Theme.onPrimary : option.modelData.icon === "power" ? Theme.red : Theme.textStrong
                        }
                        Label {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: option.armed ? "¿Seguro?" : option.modelData.text
                            font.pixelSize: Theme.fontSmall
                            color: option.armed ? Theme.onPrimary : Theme.text
                        }
                    }
                }
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: body.armed >= 0 ? "Pulsa otra vez para confirmar" : "Flechas y Enter, o Escape para salir"
            color: Theme.textMuted
            font.pixelSize: Theme.fontSmall
        }
    }
}
