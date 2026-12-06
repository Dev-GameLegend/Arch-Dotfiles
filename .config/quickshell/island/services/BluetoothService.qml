// BluetoothService.qml - adapter power, device list and actions.
// Works two ways: through Quickshell's BlueZ binding, and (fallback) through rfkill/bluetoothctl,
// so the tile still works if the binding can't see an adapter.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs

Singleton {
    id: root
    property bool active: false

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null && adapter !== undefined
    property bool polled: false
    readonly property bool enabled: available ? adapter.enabled : polled
    readonly property bool scanning: available && adapter.discovering
    readonly property string connectedName: {
        const ds = Bluetooth.devices.values
        for (let i = 0; i < ds.length; i++)
            if (ds[i].connected) return ds[i].name
        return ""
    }
    readonly property int connectedCount: {
        const ds = Bluetooth.devices.values
        let n = 0
        for (let i = 0; i < ds.length; i++) if (ds[i].connected) n++
        return n
    }

    // devices for the panel: connected first, then paired, then the rest by name.
    // Unnamed strangers (name == MAC address) are hidden. Reactive: re-sorts when a device connects / pairs.
    function isAddr(n) { return /^([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}$/.test(n || "") }
    function rank(d) { return d.connected ? 0 : ((d.paired || d.bonded) ? 1 : 2) }
    readonly property var devices: {
        const ds = Bluetooth.devices.values
        const out = []
        for (let i = 0; i < ds.length; i++) {
            const d = ds[i]
            if (d.connected || d.paired || d.bonded || !isAddr(d.name)) out.push(d)
        }
        out.sort((a, b) => (rank(a) - rank(b)) || String(a.name).localeCompare(String(b.name)))
        return out
    }

    function init() {
        poll()
        if (Config.bluetoothOffAtStart) startupOff()
    }

    // Once per session (the marker lives in the runtime dir, which is wiped on reboot / logout):
    // wait for bluetoothd to answer, then power the adapter off if it came up on.
    readonly property string startupScript: [
        'f="${XDG_RUNTIME_DIR:-/tmp}/island-bt-start-$(id -u)"',
        '[ -e "$f" ] && exit 0',
        '# 1) wait until bluetoothd exposes the adapter (up to 60 s)',
        'i=0; found=0',
        'while [ $i -lt 60 ]; do',
        '  bluetoothctl show 2>/dev/null | grep -q "Powered:" && { found=1; break; }',
        '  sleep 1; i=$((i+1))',
        'done',
        '[ "$found" = 1 ] || exit 0',
        '# 2) bluez powers the adapter on a moment AFTER it appears (AutoEnable), so keep',
        '#    checking for ~20 s and switch it off whenever it is on',
        'j=0',
        'while [ $j -lt 10 ]; do',
        '  if bluetoothctl show 2>/dev/null | grep -q "Powered: yes"; then',
        '    bluetoothctl power off >/dev/null 2>&1',
        '  fi',
        '  sleep 2; j=$((j+1))',
        'done',
        'touch "$f"'
    ].join("\n")
    function startupOff() {
        Quickshell.execDetached(["sh", "-c", startupScript])
        recheck.restart()
    }

    function poll() {
        check.run(["sh", "-c", "bluetoothctl show 2>/dev/null | grep -q 'Powered: yes' && echo on || echo off"])
    }
    function setPower(on) {
        if (available) adapter.enabled = on
        Quickshell.execDetached(["sh", "-c",
            on ? "rfkill unblock bluetooth; bluetoothctl power on" : "bluetoothctl power off"])
        polled = on
        recheck.restart()
    }
    function toggle() { setPower(!enabled) }

    function startScan() { if (available && adapter.enabled && !adapter.discovering) adapter.discovering = true }
    function stopScan() { if (available && adapter.discovering) adapter.discovering = false }
    function toggleScan() { if (scanning) stopScan(); else startScan() }

    // click on a device: connected -> disconnect, paired -> connect, unknown -> trust + pair, then connect
    property var _pending: null
    property int _tries: 0
    function toggleDevice(d) {
        if (!d) return
        if (d.connected) { d.disconnect(); return }
        if (d.paired || d.bonded) { d.connect(); return }
        d.trusted = true
        d.pair()
        _pending = d
        _tries = 0
        pairWatch.restart()
    }
    function forget(d) { if (d && (d.paired || d.bonded)) d.forget() }

    // follows a pairing request until the device reports paired, then connects
    Timer {
        id: pairWatch
        interval: 800; repeat: true
        onTriggered: {
            const d = root._pending
            if (!d || ++root._tries > 25) { stop(); root._pending = null; return }
            if (d.paired || d.bonded) { stop(); root._pending = null; d.connect() }
        }
    }

    Run { id: check; onDone: text => root.polled = (text === "on") }
    Timer { id: recheck; interval: 1200; onTriggered: root.poll() }
}
