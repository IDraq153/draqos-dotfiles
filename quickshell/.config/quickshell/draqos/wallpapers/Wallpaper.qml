// El fondo de pantalla, con un fundido al cambiarlo. Va en la capa de encima de
// swaybg, que sigue debajo como respaldo (Waybar, o una imagen que Qt no abre).
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.theme
import qs.services

PanelWindow {
    id: root
    required property var modelData
    screen: modelData

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}                       // los clics pasan al escritorio
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "draqos-wallpaper"

    property Picture top: first           // la imagen que se ve o esta entrando
    readonly property string path: Wallpapers.shown
    visible: path !== "" && top.status !== Image.Error

    function show() {
        if (path === "") return;
        // Cada parte por separado: un "#" o un "%" en el nombre romperia la ruta
        const url = "file://" + path.split("/").map(encodeURIComponent).join("/");
        if (top.source.toString() === url) return;
        fade.complete();
        const next = top === first ? second : first;
        const previous = top;
        next.opacity = 0;
        next.z = 1;
        previous.z = 0;
        top = next;
        next.source = url;
        // Si la anterior no llego a cargar, no hay nada que conservar
        if (previous.status !== Image.Ready) previous.source = "";
        start();
    }
    function start() {
        if (top.status === Image.Ready && top.opacity === 0 && !fade.running) fade.start();
    }
    onPathChanged: show()
    Component.onCompleted: show()

    NumberAnimation {
        id: fade
        target: root.top
        property: "opacity"
        from: 0; to: 1
        duration: Theme.animSlow
        easing.type: Easing.InOutQuad
        onFinished: (root.top === first ? second : first).source = ""   // libera la memoria
    }

    component Picture: Image {
        anchors.fill: parent
        opacity: 0
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.modelData.width, root.modelData.height)
        onStatusChanged: if (this === root.top) root.start()
    }
    Picture { id: first }
    Picture { id: second }
}
