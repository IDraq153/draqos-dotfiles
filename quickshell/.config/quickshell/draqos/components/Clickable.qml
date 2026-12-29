// Zona pulsable con resalte. Base de todos los botones.
import QtQuick
import qs.theme

Rectangle {
    id: root

    property alias hovered: mouse.containsMouse
    property alias pressed: mouse.pressed
    property bool active: false
    property color baseColor: "transparent"
    property color hoverColor: Theme.alpha(Theme.textStrong, 0.10)
    property color activeColor: Theme.alpha(Theme.primary, 0.25)

    signal clicked
    signal rightClicked
    signal middleClicked
    signal scrolled(int steps)   // positivo hacia arriba

    radius: Theme.radiusSmall
    color: active ? activeColor : hovered && enabled ? hoverColor : baseColor
    opacity: enabled ? 1 : 0.45
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    MouseArea {
        id: mouse
        property int wheelRest: 0
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.RightButton) root.rightClicked();
            else if (event.button === Qt.MiddleButton) root.middleClicked();
            else root.clicked();
        }
        // El touchpad manda pasos pequenos: se acumulan hasta uno completo
        onWheel: event => {
            wheelRest += event.angleDelta.y;
            const steps = Math.trunc(wheelRest / 120);
            wheelRest -= steps * 120;
            if (steps !== 0) root.scrolled(steps);
        }
    }
}
