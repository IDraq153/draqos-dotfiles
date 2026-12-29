// Medidor circular de 0 a 1. Con value negativo queda vacio.
import QtQuick
import QtQuick.Shapes
import qs.theme
import qs.components

Item {
    id: root
    property real value: 0
    property string icon
    property string label
    property string valueText
    property color fill: Theme.primary
    property real shown: Math.max(0, Math.min(1, value))
    Behavior on shown { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }

    implicitWidth: 80
    implicitHeight: 104

    component Arc: ShapePath {
        property real amount: 1
        strokeWidth: 7
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        PathAngleArc { centerX: 40; centerY: 40; radiusX: 35; radiusY: 35; startAngle: 135; sweepAngle: 270 * amount }
    }
    Shape {
        width: 80
        height: 80
        preferredRendererType: Shape.CurveRenderer
        Arc { strokeColor: Theme.surfaceHigh }
        Arc { strokeColor: root.shown > 0.005 ? root.fill : "transparent"; amount: root.shown }
    }
    Column {
        width: 80
        y: 19
        spacing: 1
        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: root.icon; color: root.fill; font.pixelSize: 16 }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: root.valueText; color: Theme.textStrong; font.bold: true }
    }
    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 82; text: root.label; font.pixelSize: Theme.fontSmall; color: Theme.textMuted }
}
