// ThemeStore.qml - reads colour names from your hypr colors.lua (rgba(RRGGBBAA) strings).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    // defaults = your current colors.lua
    property color bg0: "#0b0b0b"
    property color bg1: "#151818"
    property color bg2: "#40474b"
    property color bg3: "#565f64"
    property color fg: "#e0e0e0"
    property color gray: "#8a9494"
    property color red: "#e10600"
    property color orange: "#ff8700"
    property color yellow: "#f5c542"
    property color green: "#00d2be"
    property color cyan: "#c8ccce"
    property color blue: "#00a19c"
    property color purple: "#9d7cd8"

    readonly property var names: ["bg0", "bg1", "bg2", "bg3", "fg", "gray", "red", "orange", "yellow", "green", "cyan", "blue", "purple"]

    property string _last: ""
    function init() {}
    function reload() { file.reload() }

    function parse(text) {
        const re = /(\w+)\s*=\s*"rgba?\(([0-9a-fA-F]{6,8})\)"/g
        let m
        while ((m = re.exec(text)) !== null) {
            if (names.indexOf(m[1]) < 0) continue
            const h = m[2]
            const r = parseInt(h.slice(0, 2), 16) / 255
            const g = parseInt(h.slice(2, 4), 16) / 255
            const b = parseInt(h.slice(4, 6), 16) / 255
            const a = h.length >= 8 ? parseInt(h.slice(6, 8), 16) / 255 : 1
            root[m[1]] = Qt.rgba(r, g, b, a)
        }
    }

    FileView {
        id: file
        path: Config.colorsFile
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { const t = text(); if (t === root._last) return; root._last = t; root.parse(t) }
    }
    // safety net: scripts that replace the file atomically can drop the inotify watch
    Timer { interval: 10000; running: true; repeat: true; onTriggered: file.reload() }
}
