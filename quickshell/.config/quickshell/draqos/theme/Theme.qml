pragma Singleton

// Colores, letra y medidas de todo el escritorio.
// Los colores salen de ~/.local/state/draqos/colors.json si existe (lo escribira
// matugen); el que falte usa la paleta DraqOS de themes/palette.md.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var generated: ({})
    // Al cambiar el fondo los colores pasan de unos a otros, a la par que la imagen
    property var previous: ({})
    property real blend: 1                  // 0: colores de antes, 1: los nuevos
    readonly property var keys: ["background", "surface", "surfaceHigh", "outline", "text", "textStrong",
        "textMuted", "primary", "onPrimary", "red", "yellow", "green", "blue", "pink"]
    function valid(c, fallback) {
        return /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(c ?? "") ? c : fallback;
    }
    function pick(key, fallback) {
        const to = Qt.color(valid(root.generated[key], fallback));
        const t = root.blend;
        if (t >= 1) return to;
        const from = Qt.color(valid(root.previous[key], fallback));
        return Qt.rgba(from.r + (to.r - from.r) * t, from.g + (to.g - from.g) * t,
                       from.b + (to.b - from.b) * t, from.a + (to.a - from.a) * t);
    }
    property bool ready: false              // la primera carga no se anima
    function apply(colors) {
        const shown = {};
        for (const key of keys) shown[key] = String(root[key]);
        fade.stop();
        previous = shown;
        blend = ready ? 0 : 1;
        generated = colors;
        if (ready) fade.start();
        ready = true;
    }
    readonly property NumberAnimation fade: NumberAnimation {
        target: root; property: "blend"; from: 0; to: 1
        duration: root.animSlow; easing.type: Easing.InOutQuad
    }

    // Fondos, del mas oscuro al mas claro
    readonly property color background: pick("background", "#1E2124")
    readonly property color surface: pick("surface", "#2B3034")
    readonly property color surfaceHigh: pick("surfaceHigh", "#3A3F44")
    readonly property color outline: pick("outline", "#4A5056")

    // Texto
    readonly property color text: pick("text", "#D4D4D4")
    readonly property color textStrong: pick("textStrong", "#E6E6E6")
    readonly property color textMuted: pick("textMuted", "#8B939C")

    // Acento y el texto que va encima
    readonly property color primary: pick("primary", "#E67E80")
    readonly property color onPrimary: pick("onPrimary", "#1E2124")

    // Colores con significado
    readonly property color red: pick("red", "#E67E80")
    readonly property color yellow: pick("yellow", "#DBBC7F")
    readonly property color green: pick("green", "#A7C080")
    readonly property color blue: pick("blue", "#7FBBB3")
    readonly property color pink: pick("pink", "#D699B6")

    // Opacidad de barra, dock y paneles
    readonly property real barOpacity: 0.94
    readonly property real panelOpacity: 0.96

    function alpha(color, a) { return Qt.rgba(color.r, color.g, color.b, a); }

    // Letra: Iosevka si esta instalada, si no la JetBrains Mono de siempre
    readonly property string fontFamily: {
        const installed = Qt.fontFamilies();
        const wanted = ["Iosevka Nerd Font Propo", "Iosevka Nerd Font", "JetBrainsMono Nerd Font Propo", "JetBrainsMono Nerd Font"];
        return wanted.find(f => installed.includes(f)) ?? "monospace";
    }
    readonly property int fontSmall: 12
    readonly property int fontNormal: 14
    readonly property int fontLarge: 18
    readonly property int fontHuge: 34
    readonly property int iconSize: 18

    // Medidas
    readonly property int barHeight: 40
    readonly property int radiusSmall: 10
    readonly property int radius: 16
    readonly property int radiusLarge: 24
    readonly property int spacing: 8
    readonly property int padding: 16

    // Duracion de las animaciones, en ms
    readonly property int animFast: 120
    readonly property int animNormal: 220
    readonly property int animSlow: 600     // fondo y colores

    function reload() { file.reload(); }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/draqos/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.apply(JSON.parse(text()) ?? {});
            } catch (e) {
                console.warn("colors.json no es JSON valido, se mantienen los colores actuales:", e);
            }
        }
        onLoadFailed: root.apply({})
    }
}
