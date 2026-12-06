// AudioService.qml - PipeWire: default output + input (volume / mute), device lists and per-app streams.
// The lists (outputs / inputs / streams) are only built while `active` is true (the audio panel is open),
// because reading node properties requires binding every node with a PwObjectTracker.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root
    property bool active: false

    // ---- default output
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: (sink && sink.audio) ? sink.audio.volume : 0
    readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false

    // ---- default input (microphone)
    readonly property var source: Pipewire.defaultAudioSource
    readonly property bool hasMic: source !== null && source !== undefined && source.audio !== null && source.audio !== undefined
    readonly property real micVolume: hasMic ? source.audio.volume : 0
    readonly property bool micMuted: hasMic ? source.audio.muted : false

    // ---- lists for the audio panel (arrays of PwNode)
    property var outputs: []        // sound cards / bluetooth headphones ...
    property var inputs: []         // microphones
    property var streams: []        // apps that are playing sound right now
    property string _sig: ""

    function init() {}

    function setVolume(v) {
        if (!sink || !sink.audio) return
        sink.audio.muted = false
        sink.audio.volume = Math.max(0, Math.min(1, v))
    }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted }

    function setMicVolume(v) {
        if (!hasMic) return
        source.audio.muted = false
        source.audio.volume = Math.max(0, Math.min(1, v))
    }
    function toggleMicMute() { if (hasMic) source.audio.muted = !source.audio.muted }

    function setDefaultSink(node) { Pipewire.preferredDefaultAudioSink = node }
    function setDefaultSource(node) { Pipewire.preferredDefaultAudioSource = node }

    function prop(n, key) {
        const p = n.properties
        return (p && p[key] !== undefined && p[key] !== null) ? String(p[key]) : ""
    }
    function nameOf(n) { return n.description || n.nickname || n.name || "unknown" }
    function appName(n) {
        return prop(n, "application.name") || prop(n, "application.process.binary") || n.description || n.nickname || n.name || "app"
    }
    function appTitle(n) { return prop(n, "media.name") }

    function rebuild() {
        const all = Pipewire.nodes.values
        const o = [], i = [], s = []
        for (let k = 0; k < all.length; k++) {
            const n = all[k]
            if (!n.audio) continue                        // not an audio node (or not bound yet)
            if (n.isStream) {
                if (prop(n, "media.class") === "Stream/Output/Audio") s.push(n)   // app playback only
            } else if (n.isSink) o.push(n)
            else i.push(n)
        }
        const sig = o.map(n => n.id).join(",") + "|" + i.map(n => n.id).join(",") + "|" + s.map(n => n.id).join(",")
        if (sig === _sig) return                          // unchanged: keep the arrays so the panel does not rebuild
        _sig = sig
        outputs = o; inputs = i; streams = s
    }

    Timer {
        interval: 700; repeat: true; running: root.active; triggeredOnStart: true
        onTriggered: root.rebuild()
    }
    Connections {
        target: Pipewire.nodes
        function onValuesChanged() { if (root.active) root.rebuild() }
    }
    onActiveChanged: if (!active) { _sig = ""; outputs = []; inputs = []; streams = [] }

    PwObjectTracker { objects: root.sink ? [root.sink] : [] }
    PwObjectTracker { objects: root.source ? [root.source] : [] }
    PwObjectTracker { objects: root.active ? Pipewire.nodes.values : [] }     // every node while the panel is open
}
