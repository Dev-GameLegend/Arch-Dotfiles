// LaunchStats.qml - remembers how many times you launched each app (persisted to disk).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root
    property var counts: ({})
    readonly property string file: Quickshell.env("HOME") + "/.local/state/quickshell-island/launch-counts.json"

    function count(id) { return counts[id] || 0 }
    function record(id) {
        if (!id) return
        const c = Object.assign({}, counts)
        c[id] = (c[id] || 0) + 1
        counts = c
        Quickshell.execDetached(["sh", "-c",
            "mkdir -p \"$(dirname \"$1\")\" && printf %s \"$2\" > \"$1\"", "sh", file, JSON.stringify(c)])
    }

    FileView {
        path: root.file
        printErrors: false
        onLoaded: { try { root.counts = JSON.parse(text()) } catch (e) {} }
    }
}
