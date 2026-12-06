// MediaService.qml - MPRIS: prefers a playing player, else the first one. Cover art, progress / seek,
// player switching and a trackChanged() signal for the island pop.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root
    property bool active: false         // true while the control center is open (position ticks only then)
    property var forced: null           // player picked by hand (right-click on the media card)
    property bool ready: false          // ignore the first seconds after startup
    property real position: 0           // seconds

    signal trackChanged()

    function init() {}

    function pick() {
        const ps = Mpris.players.values
        if (forced) for (let i = 0; i < ps.length; i++) if (ps[i] === forced) return forced
        let first = null
        for (let i = 0; i < ps.length; i++) {
            if (ps[i].isPlaying) return ps[i]
            if (!first) first = ps[i]
        }
        return first
    }
    readonly property var player: pick()
    readonly property bool hasPlayer: player !== null && player !== undefined
    readonly property string title: hasPlayer ? (player.trackTitle || "") : ""
    readonly property string artist: hasPlayer ? (player.trackArtist || "") : ""
    readonly property string album: hasPlayer ? (player.trackAlbum || "") : ""
    readonly property string artUrl: hasPlayer ? (player.trackArtUrl || "") : ""
    readonly property string identity: hasPlayer ? (player.identity || "") : ""
    readonly property bool playing: hasPlayer ? player.isPlaying : false
    readonly property real length: (hasPlayer && player.lengthSupported) ? player.length : 0
    readonly property bool canSeek: hasPlayer && player.canSeek && player.positionSupported && length > 0
    readonly property int playerCount: Mpris.players.values.length

    function toggle() { if (hasPlayer) player.togglePlaying() }
    function next() { if (hasPlayer) player.next() }
    function prev() { if (hasPlayer) player.previous() }

    // frac 0..1 of the track
    function seek(frac) {
        if (!canSeek) return
        const t = Math.max(0, Math.min(1, frac)) * length
        player.position = t
        position = t
    }
    function cycle() {                  // switch to the next running player
        const ps = Mpris.players.values
        if (ps.length < 2) return
        let at = 0
        for (let i = 0; i < ps.length; i++) if (ps[i] === player) at = i
        forced = ps[(at + 1) % ps.length]
    }
    function syncPosition() {
        if (hasPlayer && player.positionSupported) { player.positionChanged(); position = player.position }
        else position = 0
    }
    function fmt(sec) {
        const s = Math.max(0, Math.floor(sec))
        const m = Math.floor(s / 60)
        const r = s % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }

    // progress only needs to tick while someone can see it
    Timer {
        interval: 1000; repeat: true
        running: root.active && root.hasPlayer && root.playing
        onTriggered: root.syncPosition()
    }
    onActiveChanged: if (active) syncPosition()

    // new track -> short debounce (players update title and artist separately) -> trackChanged()
    readonly property string trackKey: hasPlayer ? (title + "|" + artist) : ""
    onTrackKeyChanged: { debounce.restart(); syncPosition() }
    Timer {
        id: debounce
        interval: 400
        onTriggered: if (root.ready && root.playing && root.title !== "") root.trackChanged()
    }
    Timer { interval: 3000; running: true; onTriggered: root.ready = true }
}
