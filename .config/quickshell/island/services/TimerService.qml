// TimerService.qml - countdown timer. Start with: qs -c island ipc call island startTimer 25
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool running: false
    property int remaining: 0           // seconds
    property int total: 0
    property double endAt: 0

    signal started()
    signal finished()

    function start(minutes) {
        total = Math.max(1, Math.round(minutes * 60))
        endAt = Date.now() + total * 1000
        remaining = total
        running = true
        started()
    }
    function cancel() { running = false; remaining = 0 }

    Timer {
        interval: 500; repeat: true; running: root.running
        onTriggered: {
            const r = Math.ceil((root.endAt - Date.now()) / 1000)
            if (r <= 0) { root.running = false; root.remaining = 0; root.finished() }
            else root.remaining = r
        }
    }
}
