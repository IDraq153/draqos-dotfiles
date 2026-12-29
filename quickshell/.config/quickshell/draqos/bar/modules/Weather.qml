import QtQuick
import qs.theme
import qs.services
import qs.components

// Aparece cuando hay datos; sin internet no molesta.
BarButton {
    id: root
    shown: Weather.ready
    handled: true
    active: popout.open
    icon: Weather.current?.icon ?? ""
    iconColor: Theme.yellow
    text: (Weather.current?.temp ?? "") + "°"
    tooltip: (Weather.current?.text ?? "") + "\n" + Weather.place
    onClicked: Panels.togglePopout(popout)

    Popout {
        id: popout
        target: root
        Column {
            id: body
            spacing: 14
            width: 280
            readonly property var now: Weather.current ?? ({})
            Row {
                spacing: 14
                Icon { name: body.now.icon ?? ""; color: Theme.yellow; font.pixelSize: 44 }
                Column {
                    Label { text: body.now.temp + "°"; font { pixelSize: Theme.fontHuge; bold: true } color: Theme.textStrong }
                    Label { text: (body.now.text ?? "") + " en " + Weather.place; color: Theme.textMuted; width: 210 }
                }
            }
            Label {
                text: "Sensación " + body.now.feels + "°   Humedad " + body.now.humidity + "%   Viento " + body.now.wind + " km/h"
                font.pixelSize: Theme.fontSmall
                width: parent.width
            }
            Row {
                Repeater {
                    model: Weather.days
                    Column {
                        id: day
                        required property var modelData
                        required property int index
                        width: 70
                        spacing: 4
                        Label { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Theme.fontSmall; color: Theme.textMuted
                            text: day.index === 0 ? "hoy" : day.modelData.date.toLocaleString(Config.locale, "ddd").replace(".", "") }
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: day.modelData.icon; font.pixelSize: 24 }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: Theme.fontSmall
                            text: day.modelData.max + "° " + day.modelData.min + "°" }
                    }
                }
            }
        }
    }
}
