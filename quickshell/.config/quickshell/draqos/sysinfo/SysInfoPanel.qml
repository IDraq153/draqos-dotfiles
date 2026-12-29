// Panel "Mi equipo": estado del sistema, actualizaciones, noticias y limpieza.
// Los datos vienen de services/SysInfo, Machine, Updates y News.
import QtQuick
import qs.theme
import qs.components
import qs.services

Panel {
    name: "sysinfo"

    FocusScope {
        id: body
        focus: true
        width: 920
        // En pantallas bajas el contenido se desplaza
        height: Math.min(header.height + 16 + columns.height, (Panels.focusedScreen?.height ?? 1080) - 150)

        Component.onCompleted: {
            Machine.refresh();
            Net.refreshIp();
        }

        Item {
            id: header
            width: parent.width
            height: 44
            Icon {
                id: logo
                anchors.verticalCenter: parent.verticalCenter
                name: "arch"
                font.pixelSize: 34
                color: Theme.primary
            }
            Column {
                anchors { left: logo.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
                Label { text: "Mi equipo"; font.pixelSize: Theme.fontLarge; font.bold: true; color: Theme.textStrong }
                Label { text: [Machine.host, Machine.model].filter(t => t).join(" · "); color: Theme.textMuted; font.pixelSize: Theme.fontSmall + 1 }
            }
            IconButton {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                icon: "close"
                onClicked: Panels.close()
            }
        }

        Flickable {
            anchors { top: header.bottom; topMargin: 16; left: parent.left; right: parent.right; bottom: parent.bottom }
            contentHeight: columns.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Row {
                id: columns
                spacing: 12
                SystemColumn { id: system; width: (body.width - 12) / 2 }
                PackagesColumn { width: (body.width - 12) / 2 }
            }
        }
    }
}
