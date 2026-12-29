// Linea con las ultimas muestras de 0 a 1, la mas nueva a la derecha.
import QtQuick
import QtQuick.Shapes
import qs.theme

Shape {
    id: root
    property var values: []
    property int slots: 40
    property color stroke: Theme.primary

    readonly property var points: values.length < 2 ? [] : values.map((v, i) => Qt.point(
        width - (values.length - 1 - i) * width / (slots - 1), 1 + (height - 2) * (1 - Math.max(0, Math.min(1, v)))))
    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: Theme.alpha(root.stroke, 0.15)
        PathPolyline { path: root.points.length === 0 ? [] : [Qt.point(root.points[0].x, root.height), ...root.points, Qt.point(root.width, root.height)] }
    }
    ShapePath {
        strokeColor: root.stroke
        strokeWidth: 2
        fillColor: "transparent"
        joinStyle: ShapePath.RoundJoin
        PathPolyline { path: root.points }
    }
}
