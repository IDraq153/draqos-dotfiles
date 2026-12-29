// Mes con el dia de hoy marcado. Flechas o rueda para cambiar de mes.
import QtQuick
import qs.theme
import qs.services

Column {
    id: root
    property date today: new Date()
    property int offset: 0               // meses desde el actual
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int startDay: Config.locale.firstDayOfWeek % 7
    readonly property int lead: (first.getDay() - startDay + 7) % 7
    readonly property int cell: 36

    width: cell * 7
    spacing: 8

    Item {
        width: parent.width
        height: 36
        Label {
            anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
            text: {
                const s = root.first.toLocaleString(Config.locale, "MMMM yyyy");
                return s.charAt(0).toUpperCase() + s.slice(1);
            }
            font { pixelSize: Theme.fontLarge; bold: true }
            color: Theme.textStrong
        }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            IconButton { icon: "left"; size: 32; onClicked: root.offset-- }
            IconButton { icon: "right"; size: 32; onClicked: root.offset++ }
        }
    }

    Grid {
        columns: 7
        Repeater {
            model: 7
            Label {
                required property int index
                width: root.cell
                height: 24
                horizontalAlignment: Text.AlignHCenter
                text: Config.locale.dayName((root.startDay + index) % 7, Locale.NarrowFormat)
                color: Theme.textMuted
                font.pixelSize: Theme.fontSmall
            }
        }
        // Siempre 6 semanas, para que el tamano no cambie entre meses
        Repeater {
            model: 42
            Rectangle {
                id: day
                required property int index
                readonly property date date: new Date(root.first.getFullYear(), root.first.getMonth(), 1 + index - root.lead)
                readonly property bool isToday: date.toDateString() === root.today.toDateString()
                width: root.cell
                height: root.cell - 4
                radius: height / 2
                color: isToday ? Theme.primary : "transparent"
                Label {
                    anchors.centerIn: parent
                    text: day.date.getDate()
                    font.bold: day.isToday
                    color: day.isToday ? Theme.onPrimary : Theme.text
                    opacity: day.date.getMonth() === root.first.getMonth() ? 1 : 0.35
                }
            }
        }
    }

    WheelHandler { onWheel: event => root.offset += event.angleDelta.y > 0 ? -1 : 1 }
}
