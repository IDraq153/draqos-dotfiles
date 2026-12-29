import QtQuick
import Quickshell.Widgets
import qs.theme
import qs.services
import qs.components

BarButton {
    id: root
    shown: Media.active
    handled: true
    active: popout.open
    icon: Media.playing ? "music" : "pause"
    iconColor: Theme.green
    text: Media.title.length > 22 ? Media.title.slice(0, 21).trim() + "…" : Media.title
    tooltip: Media.title + (Media.artist ? "\n" + Media.artist : "") + "\nClic derecho: pausar o seguir"
    onClicked: Panels.togglePopout(popout)
    onRightClicked: Media.player.togglePlaying()

    Popout {
        id: popout
        target: root
        Row {
            spacing: 16
            ClippingRectangle {
                width: 96
                height: 96
                radius: Theme.radius
                color: Theme.surface
                Icon { anchors.centerIn: parent; name: "music"; font.pixelSize: 40; color: Theme.textMuted }
                Image { anchors.fill: parent; source: Media.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize.width: 192 }
            }
            Column {
                width: 220
                spacing: 4
                Label { width: parent.width; text: Media.title; color: Theme.textStrong; font.bold: true }
                Label { width: parent.width; text: Media.artist; color: Theme.textMuted; font.pixelSize: Theme.fontSmall }
                Row {
                    spacing: 6
                    topPadding: 8
                    IconButton { icon: "previous"; enabled: Media.player?.canGoPrevious ?? false; onClicked: Media.player.previous() }
                    IconButton { icon: Media.playing ? "pause" : "play"; baseColor: Theme.primary; hoverColor: Theme.primary; iconColor: Theme.onPrimary; onClicked: Media.player.togglePlaying() }
                    IconButton { icon: "next"; enabled: Media.player?.canGoNext ?? false; onClicked: Media.player.next() }
                }
            }
        }
    }
}
