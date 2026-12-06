// ControlCenter.qml - the "control deck": a wide two-column desktop panel.
//   left  : 01 toggles (2x3 grid)  + media
//   right : 02 levels (volume / brightness)  + 03 live system meters
//   footer: battery + launch buttons for Theme / Wallpaper / Tray / Power, all with keyboard shortcuts
// Keys while open:  t theme   w wallpaper   a tray   n notifications   p power   m mute   s sound   b bluetooth   esc close
// Height follows content; the island morphs to it.
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    width: Theme.ccW
    height: col.implicitHeight + 2 * Theme.pad
    signal closeRequested()
    signal themeRequested()
    signal wifiRequested()
    signal wallpaperRequested()
    signal trayRequested()
    signal notificationsRequested()
    signal powerRequested()
    signal bluetoothRequested()
    signal audioRequested()
    signal launcherRequested()

    SystemClock { id: clock; precision: SystemClock.Minutes }

    function gb(bytes) {
        const g = bytes / 1073741824
        return (g >= 100 ? Math.round(g) : g.toFixed(1)) + ""
    }

    // called by Island while the deck has keyboard focus
    function handleKey(event) {
        switch (event.key) {
        case Qt.Key_T: root.themeRequested(); break
        case Qt.Key_W: root.wallpaperRequested(); break
        case Qt.Key_A: root.trayRequested(); break
        case Qt.Key_N: root.notificationsRequested(); break
        case Qt.Key_P: root.powerRequested(); break
        case Qt.Key_M: AudioService.toggleMute(); break
        case Qt.Key_S: root.audioRequested(); break
        case Qt.Key_B: root.bluetoothRequested(); break
        case Qt.Key_L: case Qt.Key_Slash: root.launcherRequested(); break
        default: return false
        }
        event.accepted = true
        return true
    }

    Column {
        id: col
        x: Theme.pad; y: Theme.pad
        width: root.width - 2 * Theme.pad
        spacing: 12

        // ---- title bar
        Item {
            width: parent.width; height: 22
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Txt { text: "control center"; mono: true; caps: true; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideNone }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 10
                Txt { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatDateTime(clock.date, "ddd dd MMM  HH:mm"); mono: true; caps: true; font.pixelSize: 11; color: Theme.subtext; elide: Text.ElideNone }
            }
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        // ---- two columns
        Row {
            id: body
            width: parent.width
            spacing: 18
            readonly property real colW: (width - spacing) / 2

            // ============ left
            Column {
                width: body.colW
                spacing: 8
                Grid {
                    width: parent.width
                    columns: 2
                    spacing: 6
                    readonly property real cell: (width - spacing) / 2

                    ToggleRow {
                        width: parent.cell; icon: "wifi"; label: "Wi-Fi"; chevron: true
                        sub: NetworkService.wifiEnabled ? NetworkService.ssid : ""
                        active: NetworkService.wifiEnabled
                        onClicked: root.wifiRequested()    // left = open the panel (never switches Wi-Fi), right = on/off
                        onRightClicked: NetworkService.toggleWifi()
                    }
                    ToggleRow {
                        width: parent.cell; icon: "bluetooth"; label: "Bluetooth"; chevron: true
                        sub: BluetoothService.enabled ? BluetoothService.connectedName : ""
                        active: BluetoothService.enabled
                        onClicked: root.bluetoothRequested()   // left = open the panel (never switches Bluetooth), right = on/off
                        onRightClicked: BluetoothService.toggle()
                    }
                    ToggleRow {
                        width: parent.cell; icon: "sun"; label: "Night light"
                        sub: NightLightService.enabled ? NightLightService.temperature + "K" : ""
                        active: NightLightService.enabled
                        onClicked: NightLightService.toggle()
                    }
                    ToggleRow {
                        width: parent.cell; icon: "cup"; label: "Caffeine"
                        active: ShellState.caffeine
                        onClicked: ShellState.caffeine = !ShellState.caffeine
                    }
                    ToggleRow {
                        width: parent.cell; icon: "dnd"; label: "Focus"
                        active: ShellState.dnd
                        onClicked: ShellState.dnd = !ShellState.dnd
                    }
                    ToggleRow {
                        width: parent.cell; icon: "bell"; label: "Inbox"; chevron: true
                        sub: NotifService.unread > 0 ? NotifService.unread + " new" : ""
                        active: NotifService.unread > 0
                        onClicked: root.notificationsRequested()
                    }
                }

                // ---- media (only when a player exists)
                MediaCard { width: parent.width }
            }

            // ============ right
            Column {
                width: body.colW
                spacing: 8
                DeskSlider {
                    width: parent.width
                    icon: AudioService.muted ? "mute" : "volume"
                    value: AudioService.volume
                    valueText: AudioService.muted ? "mute" : Math.round(AudioService.volume * 100) + "%"
                    fill: AudioService.muted ? Theme.muted : Theme.accent
                    onMoved: v => AudioService.setVolume(v)
                    onIconClicked: AudioService.toggleMute()
                }
                DeskSlider {
                    visible: AudioService.hasMic
                    width: parent.width
                    icon: AudioService.micMuted ? "micmute" : "mic"
                    value: AudioService.micVolume
                    valueText: AudioService.micMuted ? "mute" : Math.round(AudioService.micVolume * 100) + "%"
                    fill: AudioService.micMuted ? Theme.muted : Theme.accent
                    onMoved: v => AudioService.setMicVolume(v)
                    onIconClicked: AudioService.toggleMicMute()
                }
                DeskSlider {
                    visible: BrightnessService.available
                    width: parent.width
                    icon: "sun"
                    value: BrightnessService.value
                    onMoved: v => BrightnessService.set(v)
                }

                Item { width: 1; height: 6 }
                Item {                                    // three gauges, evenly spread
                    width: parent.width; height: dialCpu.implicitHeight
                    Dial { id: dialCpu; anchors.left: parent.left; caption: "cpu"; percent: SystemStats.cpu; detail: SystemStats.cpu.toFixed(1) + "%" }
                    Dial { anchors.horizontalCenter: parent.horizontalCenter; caption: "mem"; percent: SystemStats.mem; detail: root.gb(SystemStats.memUsed) + " / " + root.gb(SystemStats.memTotal) + " GB" }
                    Dial { anchors.right: parent.right; caption: "dsk"; percent: SystemStats.disk; detail: root.gb(SystemStats.diskUsed) + " / " + root.gb(SystemStats.diskTotal) + " GB" }
                }
            }
        }

        // ---- footer: battery | launch buttons
        Rectangle { width: parent.width; height: 1; color: Theme.border }
        Item {
            width: parent.width; height: 26
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                visible: BatteryService.present
                Glyph { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; kind: "battery"; tint: BatteryService.plugged ? Theme.ok : Theme.subtext }
                SegBar {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 70; height: 6; segments: 10
                    value: BatteryService.percent / 100
                    fill: BatteryService.plugged ? Theme.ok : (BatteryService.percent <= Config.lowBatteryPercent ? Theme.danger : Theme.accent)
                }
                Txt {
                    anchors.verticalCenter: parent.verticalCenter
                    text: BatteryService.percent + "%"
                    mono: true; font.pixelSize: 11; color: Theme.subtext; elide: Text.ElideNone
                }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                FootBtn { icon: "volume"; label: "Sound"; onClicked: root.audioRequested() }
                FootBtn { icon: "theme"; label: "Theme"; onClicked: root.themeRequested() }
                FootBtn { icon: "image"; label: "Wallpaper"; onClicked: root.wallpaperRequested() }
                FootBtn { icon: "apps"; label: "Tray"; onClicked: root.trayRequested() }
                FootBtn { icon: "shutdown"; label: "Power"; danger: true; onClicked: root.powerRequested() }
            }
        }
    }
}
