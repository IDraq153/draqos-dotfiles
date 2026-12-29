pragma Singleton

// Volumen de la salida y del microfono predeterminados (PipeWire).

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool ready: sink?.ready ?? false
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property string sinkName: sink?.description || sink?.nickname || sink?.name || ""

    readonly property string icon: !ready || muted ? "volumeOff"
        : volume < 0.34 ? "volumeLow" : volume < 0.67 ? "volumeMedium" : "volumeHigh"

    function setVolume(v) { if (ready) sink.audio.volume = Math.max(0, Math.min(1, v)); }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }

    PwObjectTracker { objects: [root.sink, root.source].filter(n => n) }
}
