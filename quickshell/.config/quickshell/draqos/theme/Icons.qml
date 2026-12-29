pragma Singleton

// Iconos por nombre. Son los "md-" de Nerd Fonts (nerdfonts.com/cheat-sheet).

import QtQuick
import Quickshell

Singleton {
    readonly property var codes: ({
        tune: 0xf062e, search: 0xf0349, cat: 0xf011b,
        bell: 0xf009c, bellBadge: 0xf0178, bellOff: 0xf0a91,
        power: 0xf0425, lock: 0xf0341, logout: 0xf0343, restart: 0xf0709, sleep: 0xf0594,
        wifi4: 0xf0928, wifi3: 0xf0925, wifi2: 0xf0922, wifi1: 0xf091f, wifi0: 0xf092f,
        wifiOff: 0xf05aa, ethernet: 0xf0200, disconnected: 0xf0319,
        volumeHigh: 0xf057e, volumeMedium: 0xf0580, volumeLow: 0xf057f, volumeOff: 0xf0581,
        battery10: 0xf007a, battery20: 0xf007b, battery30: 0xf007c, battery40: 0xf007d, battery50: 0xf007e,
        battery60: 0xf007f, battery70: 0xf0080, battery80: 0xf0081, battery90: 0xf0082, battery100: 0xf0079,
        batteryCharging: 0xf0084, batteryAlert: 0xf0083,
        cpu: 0xf0ee0, memory: 0xf035b, temperature: 0xf050f, disk: 0xf02ca, brightness: 0xf00df,
        music: 0xf0387, play: 0xf040a, pause: 0xf03e4, next: 0xf04ad, previous: 0xf04ae,
        console: 0xf018d, emoji: 0xf01f5, file: 0xf0224, folder: 0xf024b, camera: 0xf0100, image: 0xf02e9,
        updates: 0xf03d5, apps: 0xf003b, computer: 0xf0aab,
        right: 0xf0142, left: 0xf0141, check: 0xf012c, close: 0xf0156,
        sunny: 0xf0599, clearNight: 0xf0594, partlyCloudy: 0xf0595, partlyCloudyNight: 0xf0f31,
        cloudy: 0xf0590, fog: 0xf0591, rainy: 0xf0597, pouring: 0xf0596, snowy: 0xf0598, storm: 0xf0593,
        humidity: 0xf058e, wind: 0xf059d,
        // Mi equipo
        refresh: 0xf0450, broom: 0xf00e2, news: 0xf0395, alert: 0xf0026, openLink: 0xf03cc,
        gpu: 0xf08ae, package: 0xf03d6, arch: 0xf303

        // Centro de control y notificaciones
        bluetooth: 0xf00af, bluetoothOff: 0xf00b2, bluetoothOn: 0xf00b1,
        microphone: 0xf036c, microphoneOff: 0xf036d, coffee: 0xf0176, coffeeOff: 0xf0faa,
        screenshot: 0xf0e51, gpu: 0xf08ae, alert: 0xf0028, trash: 0xf0a7a, key: 0xf0306, eye: 0xf0208, eyeOff: 0xf0209,
        headphones: 0xf02cb, mouse: 0xf037d, keyboard: 0xf030c, phone: 0xf011c, gamepad: 0xf0297
    })
    function get(name) {
        const c = codes[name];
        return c ? String.fromCodePoint(c) : "?";
    }
}
