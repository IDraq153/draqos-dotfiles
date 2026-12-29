// Texto de ayuda bajo un elemento. shown: true lo muestra tras una pausa.
import QtQuick
import Quickshell
import qs.theme
import qs.services

LazyLoader {
    id: root
    required property Item target
    property string text
    property bool shown: false
    property bool waited: false

    readonly property bool wanted: shown && text !== "" && Panels.popout === null && Panels.current === ""
    onWantedChanged: { waited = false; if (wanted) delay.restart(); else delay.stop(); }
    readonly property Timer delay: Timer { interval: 450; onTriggered: root.waited = true }

    active: wanted && waited

    PopupWindow {
        visible: true
        color: "transparent"
        mask: Region {}
        implicitWidth: card.width
        implicitHeight: card.height
        anchor {
            item: root.target
            edges: Edges.Bottom
            gravity: Edges.Bottom
            adjustment: PopupAdjustment.Slide
            margins.bottom: -8
        }
        Card {
            id: card
            radius: Theme.radiusSmall
            width: label.implicitWidth + 24
            height: label.implicitHeight + 16
            Label { id: label; anchors.centerIn: parent; text: root.text }
        }
    }
}
