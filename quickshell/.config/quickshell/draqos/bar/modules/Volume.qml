import QtQuick
import qs.theme
import qs.services
import qs.components

BarButton {
    id: root
    shown: Audio.ready
    handled: true
    active: popout.open
    icon: Audio.icon
    iconColor: Audio.muted ? Theme.textMuted : Theme.text
    text: Audio.muted ? "mudo" : Math.round(Audio.volume * 100) + "%"
    tooltip: Audio.sinkName + "\nRueda: cambiar volumen\nClic derecho: silenciar"
    onClicked: { Brightness.refresh(); Panels.togglePopout(popout); }
    onRightClicked: Audio.toggleMute()
    onScrolled: steps => Audio.setVolume(Audio.volume + steps * 0.05)

    Popout {
        id: popout
        target: root
        Column {
            spacing: 10
            Label { text: Audio.sinkName; width: 260; color: Theme.textMuted; font.pixelSize: Theme.fontSmall }
            Slider {
                icon: Audio.icon
                value: Audio.volume
                fill: Audio.muted ? Theme.textMuted : Theme.pink
                onMoved: v => Audio.setVolume(v)
                onIconClicked: Audio.toggleMute()
            }
            Slider {
                visible: Brightness.available
                icon: "brightness"
                value: Brightness.value
                fill: Theme.yellow
                onMoved: v => Brightness.change(v)
            }
        }
    }
}
