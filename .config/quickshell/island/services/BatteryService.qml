// BatteryService.qml - UPower display device + plugged / low events.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs

Singleton {
    id: root
    readonly property var dev: UPower.displayDevice
    readonly property bool present: dev ? dev.isPresent : false
    readonly property int percent: dev ? Math.round(dev.percentage * 100) : 0
    readonly property bool plugged: present
        && dev.state !== UPowerDeviceState.Discharging
        && dev.state !== UPowerDeviceState.PendingDischarge
        && dev.state !== UPowerDeviceState.Unknown

    property bool ready: false          // ignore the initial UPower settling
    property bool _lowFired: false

    signal pluggedIn()
    signal low(int level)

    function init() {}

    Timer { interval: 4000; running: true; onTriggered: root.ready = true }

    onPluggedChanged: {
        if (!ready) return
        if (plugged) { _lowFired = false; pluggedIn() }
    }
    onPercentChanged: {
        if (!ready || !present) return
        if (!plugged && percent <= Config.lowBatteryPercent) {
            if (!_lowFired) { _lowFired = true; low(percent) }
        } else if (percent > Config.lowBatteryPercent) {
            _lowFired = false
        }
    }
}
