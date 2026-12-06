// BrightnessService.qml - backlight via brightnessctl (same tool your keybinds use).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property real value: 0.5            // 0..1
    property bool available: false
    property real _pending: 0.5

    function init() { refresh() }
    function refresh() { getter.run(["brightnessctl", "-m"]) }
    function set(v) {
        value = Math.max(0.01, Math.min(1, v))
        _pending = value
        debounce.restart()
    }

    Run {
        id: getter
        onDone: text => {
            const f = text.split("\n")[0].split(",")
            const p = parseInt(f[3])
            if (!isNaN(p)) { root.available = true; root.value = p / 100 }
        }
    }
    Run { id: setter }
    Timer {
        id: debounce
        interval: 70
        onTriggered: {
            if (setter.running) { restart(); return }
            setter.run(["brightnessctl", "set", Math.round(root._pending * 100) + "%"])
        }
    }
}
