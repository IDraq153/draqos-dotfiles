// La camara del lienzo. Tapa las ventanas de verdad con sus miniaturas en vivo y
// mueve una sola vista sobre ellas, asi que nada se cruza. Tiene dos usos:
//
//   overview  verlo todo de lejos (Super + Tab, o la rueda hacia abajo en el fondo)
//   travel    viajar de una ventana a otra (Alt + Tab, el dock)
//
// En la vista alejada:
//   clic en una ventana   ir a ella          arrastrarla   moverla
//   clic en el fondo      ir a ese punto     arrastrarlo   mover la vista
//   rueda                 acercar y alejar (hasta el fondo, entra ahi)
//   flechas y Enter       elegir ventana     O  ordenar    Escape  volver
//
// Quien la abre y quien coloca las ventanas es hypr/.config/hypr/lienzo.lua. Habla
// con eventos de Hyprland ("lienzo ...") y aqui se le contesta con lua().
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.theme
import qs.components
import qs.services
import "camera.js" as Camera

Scope {
    id: root
    readonly property string name: "lienzo"
    readonly property bool open: Panels.current === name

    property string mode: "overview"
    property string target: ""      // a donde se viaja
    property var windows: []        // { address, x, y, w, h, full, recent }
    property rect area              // zona entre la barra y el dock
    signal message(string what, string address)

    Component.onCompleted: Panels.register(name)
    Component.onDestruction: Panels.unregister(name)
    onOpenChanged: if (!open) { windows = []; lua("landed()"); }

    function lua(call) { Hyprland.dispatch("function() require(\"lienzo\")." + call + " end"); }
    function plain(address) { return address.replace(/^0x/, ""); }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("lienzo ")) return;
            const [, what, address, ...n] = event.data.split(" ");
            if (what === "clear") { root.windows = []; return; }
            if (what === "area") { root.area = Qt.rect(Number(address), Number(n[0]), Number(n[1]), Number(n[2])); return; }
            if (what === "win") {
                const [x, y, w, h, full, recent] = n.map(Number);
                root.windows.push({ address: address, x: x, y: y, w: w, h: h, full: full === 1, recent: recent });
                return;
            }
            if (root.open) { root.message(what, address ?? ""); return; }
            if (what === "fly") { root.lua("landed()"); root.lua("choose(\"" + address + "\")"); return; }
            if (what !== "overview" && what !== "travel") return;
            root.mode = what;
            root.target = address ?? "";
            Panels.show(root.name);
        }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            id: window
            Component.onCompleted: { screen = Panels.focusedScreen; map.begin(); }
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            // En el viaje, la barra y el dock siguen a la vista
            WlrLayershell.layer: root.mode === "travel" ? WlrLayer.Top : WlrLayer.Overlay
            WlrLayershell.namespace: "draqos-lienzo"
            WlrLayershell.keyboardFocus: root.mode === "travel" ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive

            readonly property var monitor: screen ? Hyprland.monitorFor(screen) : null
            readonly property int originX: monitor?.x ?? 0
            readonly property int originY: monitor?.y ?? 0

            FocusScope {
                id: map
                anchors.fill: parent
                focus: true

                property var items: []           // como root.windows, con toplevel y en coordenadas de esta pantalla
                property string selected: ""
                property string opening: ""     // la elegida, que acaba maximizada
                property bool leaving: false
                property bool shown: false

                readonly property real areaW: root.area.width
                readonly property real areaH: root.area.height
                readonly property real middleX: root.area.x - window.originX + areaW / 2
                readonly property real middleY: root.area.y - window.originY + areaH / 2

                // Aparece y se va fundida con lo mismo que hay debajo
                opacity: shown ? 1 : 0
                layer.enabled: opacity < 1       // que se funda entero, no cada pieza por su lado
                Behavior on opacity { NumberAnimation { duration: map.leaving ? 140 : 70 } }

                ////////////
                // Camara //
                ////////////

                // Punto del lienzo que cae en el centro de la pantalla, y la escala
                property real camX: width / 2
                property real camY: height / 2
                property real zoom: 1
                property var route: null
                property var arrived: null      // que hacer al llegar
                property real progress: 0
                property int flightTime: 400

                onProgressChanged: {
                    if (!route) return;
                    const [x, y, w] = route.at(progress);
                    camX = x; camY = y; zoom = width / w;
                }
                NumberAnimation {
                    id: flight
                    target: map; property: "progress"
                    to: 1
                    duration: map.flightTime
                    onFinished: { map.route = null; const f = map.arrived; map.arrived = null; if (f) f(); }
                }
                // view: { x, y, zoom }
                function fly(view, then) {
                    const again = flight.running;
                    flight.stop();
                    route = null;
                    const path = Camera.path([camX, camY, width / zoom], [view.x, view.y, width / view.zoom], 1.15);
                    flightTime = Math.max(360, Math.min(850, 260 + path.length * 260));
                    // Si ya iba en marcha no vuelve a arrancar desde parado
                    flight.easing.type = again ? Easing.OutCubic : Easing.InOutCubic;
                    progress = 0;
                    route = path;
                    arrived = then ?? null;
                    flight.start();
                }
                function hold() { flight.stop(); route = null; arrived = null; }

                function toMapX(px) { return camX + (px - width / 2) / zoom; }
                function toMapY(py) { return camY + (py - height / 2) / zoom; }

                // La ventana llena la zona util. Las demas se alejan con la misma escala
                function fillZoom(i) { return Math.max(areaW / i.w, areaH / i.h); }
                function viewOf(i) {
                    const z = fillZoom(i);
                    return { x: i.x + i.w / 2 + (width / 2 - middleX) / z, y: i.y + i.h / 2 + (height / 2 - middleY) / z, zoom: z };
                }
                function find(address) { return items.find(i => i.address === address) ?? null; }

                /////////////////
                // Abrir e ir  //
                /////////////////

                function load() {
                    const list = root.windows.map(w => {
                        const t = Hyprland.toplevels.values.find(t => root.plain(t.address) === root.plain(w.address));
                        return Object.assign({}, w, { x: w.x - window.originX, y: w.y - window.originY,
                                                      title: t?.title ?? "", toplevel: t?.wayland ?? null });
                    });
                    // La usada hace menos, encima
                    list.sort((a, b) => b.recent - a.recent);
                    items = list;
                    if (!find(selected)) selected = list[list.length - 1]?.address ?? "";
                }

                function begin() {
                    load();
                    opening = items.find(i => i.full)?.address ?? "";
                    waiting.start();
                }
                // Se muestra cuando estan las miniaturas, o al poco si alguna no llega
                property int ready: 0
                Timer {
                    id: waiting
                    interval: 15; repeat: true
                    property int turns: 0
                    onTriggered: {
                        if (map.width < 1 || (map.ready < map.items.length && ++turns < 12)) return;
                        stop();
                        // Hasta aqui la superficie no tenia tamano
                        const full = map.find(map.opening);
                        if (full) {
                            const v = map.viewOf(full);
                            map.camX = v.x; map.camY = v.y; map.zoom = v.zoom;
                        }
                        map.shown = true;
                        depart.start();
                    }
                }
                Timer {
                    id: depart
                    interval: 75
                    onTriggered: {
                        if (root.mode === "travel") { map.go(root.target); return; }
                        const full = map.find(map.opening);
                        map.fit();
                        if (full) { map.renew([full.address]); restoring.start(); }
                    }
                }
                Timer { id: restoring; interval: 40; onTriggered: root.lua("restore()") }

                Connections {
                    target: root
                    function onMessage(what, address) {
                        if (what === "back") { if (root.mode === "overview") map.back(); }
                        else if (what === "overview") { root.mode = what; map.load(); map.fit(); }
                        else if (what === "fly" || what === "travel") {
                            root.target = address;
                            // Si ya se iba, vuelve y sigue el viaje desde ahi
                            if (map.closing) { bye.stop(); map.closing = false; map.shown = true; }
                            // Aun sin salir: saldra ya hacia la nueva
                            if (map.shown && !depart.running) map.go(address);
                        }
                    }
                }

                // Que quepa todo, tambien lo que se estaba viendo
                function fit() {
                    let x1 = camX - width / 2, y1 = camY - height / 2, x2 = x1 + width, y2 = y1 + height;
                    for (const i of items) {
                        x1 = Math.min(x1, i.x); y1 = Math.min(y1, i.y);
                        x2 = Math.max(x2, i.x + i.w); y2 = Math.max(y2, i.y + i.h);
                    }
                    opening = "";
                    fly({ x: (x1 + x2) / 2, y: (y1 + y2) / 2,
                          zoom: Math.max(0.08, Math.min(0.6, (width - 140) / (x2 - x1), (height - 200) / (y2 - y1))) });
                }

                // Copia las miniaturas de ventanas que van a cambiar de tamano: su
                // captura se corta. Luego se vuelve a pedir
                signal renew(var addresses)

                function go(address) {
                    const i = find(address);
                    if (!i || closing) return;
                    const before = opening;
                    leaving = true;
                    opening = address;
                    selected = address;
                    fly(viewOf(i), finish);
                    renew([address, before]);
                    // Las de verdad se colocan debajo a mitad de camino, sin que se vea
                    commit.interval = Math.max(60, flightTime * 0.4);
                    commit.restart();
                }
                Timer { id: commit; onTriggered: root.lua("go(\"" + map.opening + "\")") }

                function goTo(x, y) {
                    if (leaving) return;
                    leaving = true;
                    fly({ x: x + width / 2 - middleX, y: y + height / 2 - middleY, zoom: 1 }, finish);
                    root.lua("view(" + (x + window.originX) + ", " + (y + window.originY) + ")");
                }
                // De vuelta a lo que se veia al abrir
                readonly property var origin: root.windows.find(w => w.full) ?? null
                function back() {
                    if (leaving) return;
                    if (origin && find(origin.address)) { go(origin.address); return; }
                    leaving = true;
                    fly({ x: width / 2, y: height / 2, zoom: 1 }, finish);
                }

                property bool closing: false
                function finish() { closing = true; shown = false; bye.start(); }
                Timer {
                    id: bye
                    interval: 150
                    onTriggered: {
                        // Hyprland no da el foco mientras la vista alejada tiene el teclado
                        const address = map.opening;
                        Panels.close();
                        if (address !== "") root.lua("focusOn(\"" + address + "\")");
                    }
                }

                function zoomAt(px, py, factor) {
                    if (leaving) return;
                    const next = zoom * factor;
                    if (next > 0.85 && factor > 1) { goTo(toMapX(px), toMapY(py)); return; }
                    const z = Math.max(0.06, next);
                    const x = toMapX(px), y = toMapY(py);
                    hold();
                    zoom = z;
                    camX = x - (px - width / 2) / z;
                    camY = y - (py - height / 2) / z;
                }

                function select(dirX, dirY) {
                    const from = find(selected);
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

                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_Escape: back(); break;
                    case Qt.Key_Left: select(-1, 0); break;
                    case Qt.Key_Right: select(1, 0); break;
                    case Qt.Key_Up: select(0, -1); break;
                    case Qt.Key_Down: select(0, 1); break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                    case Qt.Key_Space: if (!leaving) go(selected); break;
                    case Qt.Key_O: if (!leaving) root.lua("arrange()"); break;
                    default: return;
                    }
                    event.accepted = true;
                }

                ////////////
                // Dibujo //
                ////////////

                // Tapa las ventanas de verdad, que siguen debajo
                Rectangle {
                    anchors.fill: parent
                    color: Theme.background
                    Image {
                        anchors.fill: parent
                        // Enlace que mantiene draqos-fondo; sin cache, porque la ruta no cambia
                        source: "file://" + (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/draqos/fondo"
                        cache: false
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(window.width, window.height)
                        // Solo se oscurece al ver todo de lejos
                        opacity: root.mode === "overview" && map.shown && !map.leaving ? 0.45 : 1
                        Behavior on opacity { NumberAnimation { duration: map.flightTime } }
                    }
                }

                // Fondo: arrastrar, clic y rueda
                MouseArea {
                    anchors.fill: parent
                    enabled: root.mode === "overview"
                    property real lastX
                    property real lastY
                    property bool moved: false
                    cursorShape: pressed && moved ? Qt.ClosedHandCursor : Qt.ArrowCursor
                    onPressed: mouse => { lastX = mouse.x; lastY = mouse.y; moved = false; }
                    onPositionChanged: mouse => {
                        if (map.leaving || !moved && Math.hypot(mouse.x - lastX, mouse.y - lastY) < 5) return;
                        moved = true;
                        map.hold();
                        map.camX -= (mouse.x - lastX) / map.zoom;
                        map.camY -= (mouse.y - lastY) / map.zoom;
                        lastX = mouse.x; lastY = mouse.y;
                    }
                    onClicked: mouse => { if (!moved) map.goTo(map.toMapX(mouse.x), map.toMapY(mouse.y)); }
                }
                WheelHandler {
                    enabled: root.mode === "overview"
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => map.zoomAt(event.x, event.y, Math.pow(1.0014, event.angleDelta.y))
                }

                Repeater {
                    model: map.items
                    Item {
                        id: thumb
                        required property var modelData
                        property real mapX: modelData.x
                        property real mapY: modelData.y
                        readonly property bool chosen: map.opening === modelData.address
                        readonly property bool selected: root.mode === "overview" && map.selected === modelData.address

                        // De 0 a 1 toma la proporcion de la pantalla, siempre dentro de su
                        // sitio en el lienzo: nunca llega a tocar a las de al lado
                        property real shaped: chosen ? 1 : 0
                        Behavior on shaped { enabled: map.shown; NumberAnimation { duration: map.flightTime; easing.type: Easing.InOutCubic } }
                        readonly property real fill: Math.max(map.areaW / modelData.w, map.areaH / modelData.h)
                        readonly property real mapW: modelData.w + (map.areaW / fill - modelData.w) * shaped
                        readonly property real mapH: modelData.h + (map.areaH / fill - modelData.h) * shaped

                        x: (mapX + (modelData.w - mapW) / 2 - map.camX) * map.zoom + map.width / 2
                        y: (mapY + (modelData.h - mapH) / 2 - map.camY) * map.zoom + map.height / 2
                        width: mapW * map.zoom
                        height: mapH * map.zoom
                        z: chosen ? 2 : mouse.moved ? 1 : 0

                        // Miniatura copiada mientras la ventana cambia de tamano
                        property bool held: false
                        Connections {
                            target: map
                            function onRenew(addresses) {
                                if (!addresses.includes(thumb.modelData.address)) return;
                                if (!thumb.held) { frozen.scheduleUpdate(); thumb.held = true; }
                                again.interval = Math.max(180, map.flightTime * 0.4 + 90);
                                again.restart();
                            }
                        }
                        Timer {
                            id: again
                            onTriggered: { preview.captureSource = null; preview.captureSource = thumb.modelData.toplevel; }
                        }

                        ClippingRectangle {
                            anchors.fill: parent
                            radius: Theme.radius * Math.min(1, Math.max(0.5, map.zoom)) * (1 - thumb.shaped)
                            color: Theme.alpha(Theme.surface, preview.hasContent || thumb.held ? 0 : 0.9)
                            ScreencopyView {
                                id: preview
                                anchors.fill: parent
                                captureSource: thumb.modelData.toplevel
                                live: true
                                opacity: thumb.held ? 0 : 1
                                property bool counted: false
                                onHasContentChanged: {
                                    if (!hasContent) return;
                                    if (!counted) { counted = true; map.ready++; }
                                    if (!again.running) thumb.held = false;
                                }
                            }
                            ShaderEffectSource {
                                id: frozen
                                anchors.fill: parent
                                sourceItem: preview
                                live: false
                                visible: thumb.held
                            }
                        }
                        Rectangle {
                            anchors { fill: parent; margins: -3 }
                            radius: Theme.radius * Math.max(0.5, map.zoom) + 3
                            color: "transparent"
                            border { width: 3; color: Theme.primary }
                            opacity: thumb.selected && map.shown && !map.leaving && !thumb.chosen ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
                        }
                        Rectangle {
                            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 10 }
                            width: Math.min(caption.implicitWidth + 24, parent.width - 16)
                            height: 26
                            radius: 13
                            color: Theme.alpha(thumb.selected ? Theme.primary : Theme.background, thumb.selected ? 1 : 0.85)
                            opacity: root.mode === "overview" && map.shown && !map.leaving && !thumb.chosen && parent.width > 60 ? 1 : 0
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
                            enabled: root.mode === "overview" && !map.leaving
                            hoverEnabled: true
                            cursorShape: moved ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            property real grabX
                            property real grabY
                            property bool moved: false
                            onEntered: map.selected = thumb.modelData.address
                            onPressed: e => { grabX = e.x; grabY = e.y; moved = false; }
                            onPositionChanged: e => {
                                if (!pressed || !moved && Math.hypot(e.x - grabX, e.y - grabY) < 5) return;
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
                    visible: root.mode === "overview"
                    text: map.items.length === 0 ? "No hay ventanas en este espacio"
                        : "Clic para ir  ·  Arrastra para mover  ·  Rueda para acercar  ·  O ordena  ·  Escape vuelve"
                    font.pixelSize: Theme.fontSmall
                    color: Theme.text
                    opacity: map.shown && !map.leaving ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
                }
            }
        }
    }
}
