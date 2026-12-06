// NightLightService.qml - hyprsunset on/off.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property bool enabled: false
    property int temperature: 4000

    function init() { check.run(["pgrep", "-x", "hyprsunset"]) }
    function toggle() {
        if (enabled) Quickshell.execDetached(["pkill", "-x", "hyprsunset"])
        else Quickshell.execDetached(["hyprsunset", "-t", String(temperature)])
        enabled = !enabled
    }
    Run { id: check; onDone: text => root.enabled = text !== "" }
}
