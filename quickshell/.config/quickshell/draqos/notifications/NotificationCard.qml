// Una notificacion: imagen o icono, titulo, texto, progreso y botones. La usan
// los avisos y el panel. Clic: abrir. Clic derecho o la X: descartar.
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services

Card {
    id: root
    required property var notif
    property string age                  // "hace 5 min"
    property int bodyLines: 4
    readonly property bool hovered: hover.hovered
    readonly property bool critical: notif?.urgency === NotificationUrgency.Critical
    readonly property var buttons: (notif?.actions ?? []).filter(a => a.identifier !== "default" && a.text !== "")
    readonly property int progress: notif?.hints?.value ?? -1

    // El icono puede ser una ruta o el nombre de uno del tema
    readonly property string picture: {
        if (!notif) return "";
        if (notif.image) return notif.image;
        const icon = notif.appIcon;
        if (icon.startsWith("/")) return "file://" + icon;
        return icon.startsWith("file:") ? icon : icon ? Quickshell.iconPath(icon, true) : "";
    }
    // Se quitan las imagenes del texto, que podrian cargarse de internet, y un "<"
    // suelto se muestra tal cual en vez de cortar la frase
    readonly property string body: (notif?.body ?? "").trim().replace(/<img[^>]*>?/gi, "")
        .replace(/<(?!\/?(b|i|u|a|br|p|strong|em)\b)/gi, "&lt;").replace(/\r?\n/g, "<br>")

    radius: Theme.radius
    border.width: critical ? 1 : 0      // solo las urgentes llevan borde
    border.color: Theme.red
    implicitHeight: content.height + 24

    HoverHandler { id: hover }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: event => {
            if (event.button === Qt.LeftButton) Notifs.activate(root.notif);
            else root.notif.dismiss();
        }
    }

    Item {
        id: badge
        x: 12
        y: 12
        width: 40
        height: 40
        Rectangle {
            anchors.fill: parent
            visible: image.status !== Image.Ready
            radius: Theme.radiusSmall
            color: Theme.alpha(root.critical ? Theme.red : Theme.primary, 0.18)
            Icon { anchors.centerIn: parent; name: root.critical ? "alert" : "bell"; color: root.critical ? Theme.red : Theme.primary }
        }
        ClippingRectangle {
            anchors.fill: parent
            visible: image.status === Image.Ready
            radius: Theme.radiusSmall
            color: "transparent"
            Image {
                id: image
                anchors.fill: parent
                source: root.picture
                sourceSize { width: 80; height: 80 }
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
    }

    Column {
        id: content
        anchors { left: badge.right; leftMargin: 12; right: parent.right; rightMargin: 12 }
        y: 12
        spacing: 3

        Item {
            width: parent.width
            height: 20
            Label {
                width: Math.min(implicitWidth, parent.width - 28 - (ageLabel.visible ? ageLabel.implicitWidth + 8 : 0))
                anchors.verticalCenter: parent.verticalCenter
                text: root.notif?.appName || "Aviso"
                font.pixelSize: Theme.fontSmall
                color: root.critical ? Theme.red : Theme.textMuted
            }
            Label {
                id: ageLabel
                visible: root.age !== "" && !root.hovered
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: root.age
                font.pixelSize: Theme.fontSmall
                color: Theme.textMuted
            }
            IconButton {
                visible: root.hovered
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                size: 24
                icon: "close"
                iconSize: 14
                onClicked: root.notif.dismiss()
            }
        }
        Label {
            width: parent.width
            visible: text !== ""
            text: root.notif?.summary ?? ""
            color: Theme.textStrong
            font.bold: true
            wrapMode: Text.Wrap
            maximumLineCount: 2
        }
        Label {
            width: parent.width
            visible: root.body !== ""
            text: root.body
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            maximumLineCount: root.bodyLines
            linkColor: Theme.blue
            onLinkActivated: link => { if (/^(https?|mailto):/i.test(link)) Qt.openUrlExternally(link); }
        }
        Rectangle {
            visible: root.progress >= 0
            width: parent.width
            height: 6
            radius: 3
            color: Theme.surfaceHigh
            Rectangle {
                width: parent.width * Math.min(100, Math.max(0, root.progress)) / 100
                height: parent.height
                radius: 3
                color: Theme.primary
            }
        }
        Flow {
            visible: root.buttons.length > 0
            width: parent.width
            topPadding: 5
            spacing: 6
            Repeater {
                model: root.buttons
                Clickable {
                    required property var modelData
                    width: Math.min(name.implicitWidth + 24, content.width)
                    height: 30
                    baseColor: Theme.surfaceHigh
                    hoverColor: Theme.outline
                    onClicked: modelData.invoke()
                    Label {
                        id: name
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        horizontalAlignment: Text.AlignHCenter
                        text: parent.modelData.text
                        font.pixelSize: Theme.fontSmall
                    }
                }
            }
        }
    }
}
