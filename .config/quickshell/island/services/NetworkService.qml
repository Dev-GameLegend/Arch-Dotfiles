// NetworkService.qml - Wi-Fi state through nmcli (polled only while a panel that shows it is open).
pragma Singleton
import QtQuick
import Quickshell
import qs

Singleton {
    id: root
    property bool active: false
    property bool wifiEnabled: true
    property bool online: false
    property string ssid: ""
    property int strength: 0

    function init() {
        poll()
        if (Config.wifiOnAtStart) startupOn()
    }

    // Once per session (the marker lives in the runtime dir, which is wiped on reboot / logout):
    // wait for NetworkManager, then make sure the Wi-Fi radio is on.
    readonly property string startupScript: [
        'f="${XDG_RUNTIME_DIR:-/tmp}/island-wifi-start-$(id -u)"',
        '[ -e "$f" ] && exit 0',
        'touch "$f"',
        'i=0',
        'while [ $i -lt 20 ]; do',
        '  if nmcli -t general status >/dev/null 2>&1; then',
        '    rfkill unblock wifi 2>/dev/null',
        '    nmcli radio wifi on >/dev/null 2>&1',
        '    exit 0',
        '  fi',
        '  sleep 1; i=$((i+1))',
        'done'
    ].join("\n")
    function startupOn() {
        Quickshell.execDetached(["sh", "-c", startupScript])
        bootPoll.restart()
    }
    function poll() {
        statusRun.run(["sh", "-c",
            "w=$(nmcli radio wifi 2>/dev/null); c=$(nmcli -t -f STATE general 2>/dev/null); " +
            "a=$(nmcli -t -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null | grep '^yes' | head -n1); echo \"$w|$c|$a\""])
    }
    function toggleWifi() {
        wifiEnabled = !wifiEnabled
        toggler.run(["nmcli", "radio", "wifi", wifiEnabled ? "on" : "off"])
    }

    Run {
        id: statusRun
        onDone: text => {
            const p = text.split("|")
            root.wifiEnabled = (p[0] || "").trim() === "enabled"
            root.online = (p[1] || "").indexOf("connected") === 0
            const a = (p[2] || "").split(":")           // yes:SSID:SIGNAL
            if (a.length >= 3) {
                root.ssid = a.slice(1, -1).join(":").replace(/\\:/g, ":")
                root.strength = parseInt(a[a.length - 1]) || 0
            } else { root.ssid = ""; root.strength = 0 }
        }
    }
    Run { id: toggler; onDone: delay.restart() }
    Timer { id: delay; interval: 1200; onTriggered: root.poll() }
    Timer { id: bootPoll; interval: 3500; onTriggered: root.poll() }
    Timer { interval: 6000; repeat: true; running: root.active; onTriggered: root.poll() }
    onActiveChanged: if (active) poll()
}
