// El lienzo visto de lejos (Super + Tab, o la rueda hacia abajo sobre el fondo):
// todas las ventanas del espacio de trabajo en su sitio, en miniatura y en vivo.
// Se abre alejandose desde lo que se ve y se cierra acercandose a donde se elija.
//
//   clic en una ventana   ir a ella          arrastrarla   moverla
//   clic en el fondo      ir a ese punto     arrastrarlo   mover la vista
//   rueda                 acercar y alejar (hasta el fondo, entra ahi)
//   flechas y Enter       elegir ventana     O  ordenar    Escape  volver
//
// Las ordenes las cumple hypr/.config/hypr/lienzo.lua.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services

Scope {
    id: root
    readonly property string name: "lienzo"

    Component.onCompleted: Panels.register(name)
    Component.onDestruction: Panels.unregister(name)

    function lua(call) { Hyprland.dispatch("function() require(\"lienzo\")." + call + " end"); }

    // Mientras la vista alejada tiene el teclado, Hyprland no da el foco a otra
    // ventana: se pide al cerrarse
    property string chosen: ""
    Timer { id: focusChosen; interval: 60; onTriggered: { root.lua("focusOn(\"" + root.chosen + "\")"); root.chosen = ""; } }

    LazyLoader {
        active: Panels.current === root.name

        PanelWindow {
            id: window
            Component.onCompleted: {
                screen = Panels.focusedScreen;
                root.lua("restore()");
                asked.start();
            }
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "draqos-lienzo"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
            readonly property int originX: monitor?.x ?? 0
            readonly property int originY: monitor?.y ?? 0

            // Hyprland tarda un momento en contestar donde esta cada ventana
            Timer { id: asked; interval: 25; onTriggered: { Hyprland.refreshToplevels(); ready.start(); } }
            Timer { id: ready; interval: 60; onTriggered: { map.load(); map.fit(); root.lua("peek()"); } }

            // Tapa las ventanas de verdad, que siguen debajo
            Rectangle {
                anchors.fill: parent
                color: Theme.background
                opacity: map.loaded && !map.leaving ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: map.duration } }
                Image {
                    anchors.fill: parent
                    // Enlace que mantiene draqos-fondo; sin cache, porque la ruta no cambia
                    source: "file://" + (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/draqos/fondo"
                    cache: false
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(window.width, window.height)
                    asynchronous: true
                    opacity: 0.45
                }
            }

            FocusScope {
                id: map
                anchors.fill: parent
                focus: true

                readonly property int duration: 320
                property bool loaded: false
                property bool leaving: false
                property var items: []           // { address, title, toplevel, x, y, w, h }
                property string selected: ""
                property string opening: ""     // la elegida, que crece hasta quedar maximizada

                // Vista: el punto del lienzo que cae en el centro, y la escala
                property real camX: width / 2
                property real camY: height / 2
                property real zoom: 1
                property bool smooth: true
                Behavior on camX { enabled: map.smooth; NumberAnimation { duration: map.duration; easing.type: Easing.OutCubic } }
                Behavior on camY { enabled: map.smooth; NumberAnimation { duration: map.duration; easing.type: Easing.OutCubic } }
                Behavior on zoom { enabled: map.smooth; NumberAnimation { duration: map.duration; easing.type: Easing.OutCubic } }

                // Centro de la zona sin barra ni dock: ahi centra lienzo.lua
                readonly property var reserved: window.monitor?.lastIpcObject?.reserved ?? [0, 0, 0, 0]
                readonly property real middleX: (reserved[0] + width - reserved[2]) / 2
                readonly property real middleY: (reserved[1] + height - reserved[3]) / 2

                function toMapX(px) { return camX + (px - width / 2) / zoom; }
                function toMapY(py) { return camY + (py - height / 2) / zoom; }

                function load() {
                    const id = window.monitor?.activeWorkspace?.id;
                    const list = [];
                    for (const t of Hyprland.toplevels.values) {
                        const o = t.lastIpcObject;
                        if (!o?.at || o.workspace?.id !== id || !o.mapped || o.hidden || o.pinned) continue;
                        list.push({ address: t.address.replace(/^(0x)?/, "0x"), title: t.title, toplevel: t.wayland,
                                    recent: o.focusHistoryID ?? 0,
                                    x: o.at[0] - window.originX, y: o.at[1] - window.originY, w: o.size[0], h: o.size[1] });
                    }
                    // La usada hace menos, encima
                    list.sort((a, b) => b.recent - a.recent);
                    items = list;
                    if (!list.some(i => i.address === selected)) selected = list[list.length - 1]?.address ?? "";
                    loaded = true;
                }

                // Que quepa todo, tambien lo que se estaba viendo
                function fit() {
                    let x1 = 0, y1 = 0, x2 = width, y2 = height;
                    for (const i of items) {
                        x1 = Math.min(x1, i.x); y1 = Math.min(y1, i.y);
                        x2 = Math.max(x2, i.x + i.w); y2 = Math.max(y2, i.y + i.h);
                    }
                    smooth = true;
                    zoom = Math.max(0.08, Math.min(0.6, (width - 140) / (x2 - x1), (height - 200) / (y2 - y1)));
                    camX = (x1 + x2) / 2;
                    camY = (y1 + y2) / 2;
                }

                // Acercarse hasta tamano real y cerrar. x, y: centro de lo que se vera
                function land(x, y) {
                    if (leaving) return;
                    smooth = true;
                    leaving = true;
                    camX = x; camY = y; zoom = 1;
                    leave.start();
                }
                // Un momento despues, con la miniatura ya copiada en "frozen": al cambiar
                // de tamano la ventana, su captura se corta y queda en blanco
                Timer { id: going; interval: 40; onTriggered: root.lua("go(\"" + root.chosen + "\")") }
                Timer { id: leave; interval: map.duration; onTriggered: { Panels.close(); if (root.chosen !== "") focusChosen.start(); } }

                function go(address) {
                    const i = items.find(i => i.address === address);
                    if (!i || leaving) return;
                    root.chosen = address;
                    opening = address;
                    land(i.x + i.w / 2 + width / 2 - middleX, i.y + i.h / 2 + height / 2 - middleY);
                    going.start();
                }
                function goTo(x, y) {
                    if (leaving) return;
                    root.lua("view(" + (x + window.originX) + ", " + (y + window.originY) + ")");
                    land(x + width / 2 - middleX, y + height / 2 - middleY);
                }
                function back() { land(width / 2, height / 2); }

                function zoomAt(px, py, factor) {
                    if (leaving) return;
                    const next = zoom * factor;
                    if (next > 0.85) { goTo(toMapX(px), toMapY(py)); return; }
                    const z = Math.max(0.06, next);
                    const x = toMapX(px), y = toMapY(py);
                    smooth = false;
                    zoom = z;
                    camX = x - (px - width / 2) / z;
                    camY = y - (py - height / 2) / z;
                }

                function select(dirX, dirY) {
                    const from = items.find(i => i.address === selected);
                    if (!from) return;
                    let best = null, bestCost = 0;
                    for (const i of items) {
                        const dx = i.x + i.w / 2 - from.x - from.w / 2, dy = i.y + i.h / 2 - from.y - from.h / 2;
                        const along = dx * dirX + dy * dirY, across = Math.abs(dx * dirY) + Math.abs(dy * dirX);
                        if (i === from || along <= 0 || across > along * 2) continue;
                        const cost = along + across * 2;
                        if (!best || cost < bestCost) { best = i; bestCost = cost; }
                    }
                    if (best) selected = best.address;
                }

                Timer { id: reload; interval: 120; onTriggered: { map.load(); map.fit(); } }

                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_Escape: back(); break;
                    case Qt.Key_Left: select(-1, 0); break;
                    case Qt.Key_Right: select(1, 0); break;
                    case Qt.Key_Up: select(0, -1); break;
                    case Qt.Key_Down: select(0, 1); break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                    case Qt.Key_Space: go(selected); break;
                    case Qt.Key_O:
                        root.lua("tidy()");
                        // Primero que Hyprland las mueva, luego preguntar
                        refresh.start();
                        break;
                    default: return;
                    }
                    event.accepted = true;
                }
                Timer { id: refresh; interval: 80; onTriggered: { Hyprland.refreshToplevels(); reload.start(); } }

                // Fondo: arrastrar, clic y rueda
                MouseArea {
                    id: ground
                    anchors.fill: parent
                    property real lastX
                    property real lastY
                    property bool moved: false
                    cursorShape: pressed && moved ? Qt.ClosedHandCursor : Qt.ArrowCursor
                    onPressed: mouse => { lastX = mouse.x; lastY = mouse.y; moved = false; }
                    onPositionChanged: mouse => {
                        if (map.leaving || !moved && Math.hypot(mouse.x - lastX, mouse.y - lastY) < 5) return;
                        moved = true;
                        map.smooth = false;
                        map.camX -= (mouse.x - lastX) / map.zoom;
                        map.camY -= (mouse.y - lastY) / map.zoom;
                        lastX = mouse.x; lastY = mouse.y;
                    }
                    onClicked: mouse => { if (!moved) map.goTo(map.toMapX(mouse.x), map.toMapY(mouse.y)); }
                }
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => map.zoomAt(event.x, event.y, Math.pow(1.0014, event.angleDelta.y))
                }

                // Lo que se veia al abrir
                Rectangle {
                    x: (0 - map.camX) * map.zoom + map.width / 2
                    y: (0 - map.camY) * map.zoom + map.height / 2
                    width: map.width * map.zoom
                    height: map.height * map.zoom
                    radius: Theme.radius
                    color: Theme.alpha(Theme.textStrong, 0.05)
                    border { width: 1; color: Theme.alpha(Theme.textStrong, 0.18) }
                    opacity: map.loaded && !map.leaving ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
                }

                Repeater {
                    model: map.items
                    Item {
                        id: thumb
                        required property var modelData
                        property real mapX: modelData.x
                        property real mapY: modelData.y
                        readonly property bool selected: map.selected === modelData.address
                        // 0 en su sitio, 1 maximizada entre la barra y el dock
                        property real grown: map.opening === modelData.address ? 1 : 0
                        Behavior on grown { NumberAnimation { duration: map.duration; easing.type: Easing.OutCubic } }
                        function mix(from, to) { return from + (to - from) * grown; }
                        x: mix((mapX - map.camX) * map.zoom + map.width / 2, map.reserved[0])
                        y: mix((mapY - map.camY) * map.zoom + map.height / 2, map.reserved[1])
                        width: mix(modelData.w * map.zoom, map.width - map.reserved[0] - map.reserved[2])
                        height: mix(modelData.h * map.zoom, map.height - map.reserved[1] - map.reserved[3])
                        z: grown > 0 ? 2 : mouse.drag.active || mouse.moved ? 1 : 0

                        readonly property bool chosen: map.opening === modelData.address
                        onChosenChanged: if (chosen) frozen.scheduleUpdate()

                        ClippingRectangle {
                            anchors.fill: parent
                            radius: Theme.radius * Math.max(0.5, map.zoom)
                            color: Theme.alpha(Theme.surface, preview.hasContent || thumb.chosen ? 0 : 0.9)
                            ScreencopyView {
                                id: preview
                                anchors.fill: parent
                                captureSource: thumb.modelData.toplevel
                                live: true
                                opacity: thumb.chosen ? 0 : 1
                            }
                            ShaderEffectSource {
                                id: frozen
                                anchors.fill: parent
                                sourceItem: preview
                                live: false
                                visible: thumb.chosen
                            }
                        }
                        Rectangle {
                            anchors { fill: parent; margins: -3 }
                            radius: Theme.radius * Math.max(0.5, map.zoom) + 3
                            color: "transparent"
                            border { width: 3; color: Theme.primary }
                            opacity: thumb.selected && !map.leaving ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                        }
                        Rectangle {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                            width: Math.min(caption.implicitWidth + 24, parent.width - 16)
                            height: 26
                            radius: 13
                            color: Theme.alpha(thumb.selected ? Theme.primary : Theme.background, thumb.selected ? 1 : 0.85)
                            opacity: map.loaded && !map.leaving && parent.width > 60 ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                            Label {
                                id: caption
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                horizontalAlignment: Text.AlignHCenter
                                text: thumb.modelData.title
                                font.pixelSize: Theme.fontSmall
                                color: thumb.selected ? Theme.onPrimary : Theme.text
                            }
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: moved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            property real grabX
                            property real grabY
                            property bool moved: false
                            onEntered: map.selected = thumb.modelData.address
                            onPressed: e => { grabX = e.x; grabY = e.y; moved = false; }
                            onPositionChanged: e => {
                                if (!pressed || map.leaving || !moved && Math.hypot(e.x - grabX, e.y - grabY) < 5) return;
                                moved = true;
                                thumb.mapX += (e.x - grabX) / map.zoom;
                                thumb.mapY += (e.y - grabY) / map.zoom;
                            }
                            onReleased: {
                                if (!moved) { map.go(thumb.modelData.address); return; }
                                // La lista no se cambia entera: se perderian las miniaturas
                                thumb.modelData.x = thumb.mapX;
                                thumb.modelData.y = thumb.mapY;
                                moved = false;
                                root.lua("put(\"" + thumb.modelData.address + "\", " + (thumb.mapX + window.originX) + ", " + (thumb.mapY + window.originY) + ")");
                            }
                        }
                    }
                }

                Label {
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 28 }
                    text: map.items.length === 0 ? "No hay ventanas en este espacio"
                        : "Clic para ir  ·  Arrastra para mover  ·  Rueda para acercar  ·  O ordena  ·  Escape vuelve"
                    font.pixelSize: Theme.fontSmall
                    color: Theme.text
                    opacity: map.loaded && !map.leaving ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
                }
            }
        }
    }
}
