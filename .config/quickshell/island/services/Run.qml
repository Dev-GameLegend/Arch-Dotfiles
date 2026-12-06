// Run.qml - tiny helper: run a command, get trimmed stdout via done(text).
import QtQuick
import Quickshell.Io

Process {
    id: p
    property string output: ""
    signal done(string text)

    stdout: StdioCollector {
        onStreamFinished: { p.output = text.trim(); p.done(p.output) }
    }

    function run(cmd) {
        if (running) return
        if (cmd !== undefined) command = cmd
        running = true
    }
}
