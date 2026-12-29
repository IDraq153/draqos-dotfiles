// Nombre de la app encima del icono (Tooltip.qml sale hacia abajo).
import QtQuick
import Quickshell
import qs.theme
import qs.components
import qs.services

LazyLoader {
    id: root
    required property Item target
    property string text
    property bool shown: false
    property bool waited: false

    readonly property bool wanted: shown && text !== "" && Panels.popout === null && Panels.current === ""
    onWantedChanged: { waited = false; if (wanted) delay.restart(); else delay.stop(); }
    readonly property Timer delay: Timer { interval: 350; onTriggered: root.waited = true }

    active: wanted && waited

    PopupWindow {
        visible: true
        color: "transparent"
        mask: Region {}
        implicitWidth: card.width
        implicitHeight: card.height + 10
        anchor {
            item: root.target
            edges: Edges.Top
            gravity: Edges.Top
            adjustment: PopupAdjustment.Slide
        }
        Card {
            id: card
            radius: Theme.radiusSmall
            width: label.implicitWidth + 24
            height: label.implicitHeight + 14
            Label { id: label; anchors.centerIn: parent; text: root.text }
        }
    }
}
