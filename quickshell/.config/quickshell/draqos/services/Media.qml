pragma Singleton

// Reproductor de musica o video activo (MPRIS): el que suena, o el primero.

import Quickshell
import Quickshell.Services.Mpris

Singleton {
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property bool active: player !== null && title !== ""
    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""
}
