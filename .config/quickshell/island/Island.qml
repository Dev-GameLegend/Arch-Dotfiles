// Island.qml - the one layer-shell window + the pill that morphs between every state.
//
// Mode resolution (priority, high -> low):
//   user modes : launcher(5) > power(4) > control center / theme / wallpaper / notifications / calendar(3)   (explicit, stay until closed)
//   pops       : notification > workspace > window title > timer > low battery > charging > volume > brightness > now playing
//                (transient; lower ones QUEUE and show after the current one ends)
//   ambient    : hover (time + week strip) > idle
//
// Shape: width/height use SpringAnimation, radius uses NumberAnimation, and each view cross-fades
// its own opacity, so the pill and the panel are literally the same rectangle morphing.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win

    // ------------------------------------------------------------------ window
    // The window always spans the whole screen (it never resizes, so opening a panel can't flash a stale
    // frame). It stays click-through via `mask`: only the pill is clickable, or everything while a panel is
    // open so a click on empty space can close it. The pill is centred inside it.
    readonly property bool panelOpen: userMode !== ""
    anchors { top: true; left: !Config.compactWindow; right: !Config.compactWindow }
    exclusionMode: ExclusionMode.Normal
    // reserve the strip the idle pill sits in (margin + pill height + 4px) so windows/terminals start below it.
    // Panels that open (launcher, control center...) still float OVER windows. Set to 0 to float over everything.
    exclusiveZone: Theme.topMargin + Theme.idleH + 4
    color: "transparent"                        // only the pill is drawn
    // compact: a small centred window (layer-shell centres a surface that is not anchored left+right).
    // Qt re-renders and re-damages the *whole* surface each frame, so a full-screen window makes every
    // pill animation as expensive as redrawing the entire monitor.
    implicitWidth: Config.compactWindow
        ? ((screen && screen.width > 0) ? Math.min(Theme.windowW, screen.width) : Theme.windowW)
        : Theme.windowW
    implicitHeight: Config.compactWindow
        ? ((screen && screen.height > 0) ? Math.min(Theme.windowH, screen.height) : Theme.windowH)
        : ((screen && screen.height > 0) ? screen.height : Theme.windowH)
    WlrLayershell.namespace: "quickshell-island"
    WlrLayershell.layer: WlrLayer.Top
    // keyboard focus whenever a panel opened by a keybind/click is showing, so Esc always works
    WlrLayershell.keyboardFocus: userMode !== "" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // click-through: input region == the pill's current rectangle
    mask: Region {
        item: pill
        regions: [
            Region {
                x: wsIsland.x; y: wsIsland.y
                width: wsIsland.shown ? wsIsland.width : 0
                height: wsIsland.shown ? wsIsland.height : 0
            },
            Region {                                // whole window while a panel is open (outside-click catcher)
                x: 0; y: 0
                width: win.panelOpen ? win.width : 0
                height: win.panelOpen ? win.height : 0
            },
            Region {
                x: batIsland.x; y: batIsland.y
                width: batIsland.shown ? batIsland.width : 0
                height: batIsland.shown ? batIsland.height : 0
            }
        ]
    }

    IdleInhibitor { window: win; enabled: ShellState.caffeine && Config.enableCaffeine }

    // compact window can't catch clicks on the rest of the screen, so let Hyprland tell us about them
    HyprlandFocusGrab {
        active: Config.compactWindow && win.panelOpen
        windows: [win]
        onCleared: win.closeUser()
    }

    // ------------------------------------------------------------------ state
    property string userMode: ""                // "", launcher, power, cc, theme, wallpaper, notifications, calendar
    property string currentPop: ""              // pop being displayed
    property var popQueue: []
    property var popDur: ({})
    property bool hovered: false
    readonly property bool hoverRaw: ma.containsMouse

    readonly property var popOrder: ["notification", "workspace", "window", "timer", "low", "charging", "volume", "brightness", "media"]

    readonly property string mode: userMode !== "" ? userMode
        : (currentPop !== "" ? currentPop
        : ((hovered && Config.enableHover) ? "hover" : "idle"))

    // target geometry per mode: [width, height, radius]
    function geometry(m) {
        switch (m) {
        case "idle":         return [Theme.idleW + ((Config.enableTimer && TimerService.running) ? 20 : 0), Theme.idleH, Theme.idleR]
        case "hover":        return [Theme.hoverW, Theme.hoverH, Theme.hoverR]
        case "cc":           return [Theme.ccW, Math.min(cc.itemH, Theme.maxPanelH), Theme.ccR]
        case "theme":        return [themePicker.itemW, Math.min(themePicker.itemH, Theme.maxPanelH), Theme.panelR]
        case "wallpaper":    return [wallpaperPanel.itemW, Math.min(wallpaperPanel.itemH, Theme.maxPanelH), Theme.panelR]
        case "notifications": return [notifPanel.itemW, Math.min(notifPanel.itemH, Theme.maxPanelH), Theme.panelR]
        case "wifi":         return [wifiPanel.itemW, Math.min(wifiPanel.itemH, Theme.maxPanelH), Theme.panelR]
        case "bluetooth":    return [btPanel.itemW, Math.min(btPanel.itemH, Theme.maxPanelH), Theme.panelR]
        case "audio":        return [audioPanel.itemW, Math.min(audioPanel.itemH, Theme.maxPanelH), Theme.panelR]
        case "tray":         return [trayPanel.itemW, Math.min(trayPanel.itemH, Theme.maxPanelH), Theme.panelR]
        case "launcher":     return [Theme.launcherW, launcher.itemH, Theme.panelR]
        case "power":        return [power.itemW, power.itemH, Theme.panelR]
        case "calendar":     return [calendar.itemW, calendar.itemH, Theme.panelR]
        case "workspace":    return [Math.max(1, HyprService.workspaces.length) * 30 + 30, 30, 8]
        case "window":       return [380, 32, 8]
        case "notification": return [404, 68, 10]
        case "timer":        return [240, 38, 8]
        case "low":
        case "charging":     return [296, 38, 8]
        case "volume":
        case "brightness":   return [304, 42, 8]
        case "media":        return [324, 46, 10]
        }
        return [Theme.idleW, Theme.idleH, Theme.idleR]
    }
    readonly property var geo: geometry(mode)

    // ------------------------------------------------------------------ pop queue
    function enqueue(kind, dur) {
        if (userMode !== "" && kind !== "timer" && kind !== "low") return   // don't interrupt panels with minor pops
        popDur[kind] = dur
        if (kind === currentPop) { popTimer.interval = dur; popTimer.restart(); return }
        if (popQueue.indexOf(kind) < 0) popQueue.push(kind)
        advance()
    }
    function advance() {
        if (userMode !== "") return
        let best = ""
        for (const k of popOrder) if (popQueue.indexOf(k) >= 0) { best = k; break }
        if (best === "") return
        if (currentPop !== "") {
            if (popOrder.indexOf(currentPop) <= popOrder.indexOf(best)) return   // current outranks (or equals) -> wait
            if (["timer", "low", "charging"].indexOf(currentPop) >= 0) popQueue.push(currentPop)   // keep important ones
        }
        popQueue.splice(popQueue.indexOf(best), 1)
        currentPop = best
        popTimer.interval = popDur[best] || 1500
        popTimer.restart()
    }
    function dismissPop() { popTimer.stop(); currentPop = ""; advance() }
    Timer {
        id: popTimer
        onTriggered: {
            // keep slider pops alive while the pointer is on them
            if (win.hovered && (win.currentPop === "volume" || win.currentPop === "brightness")) { restart(); return }
            win.dismissPop()
        }
    }

    // ------------------------------------------------------------------ user modes
    function openUser(m) {
        // a keybind, click or key always switches straight to the panel asked for (no panel blocks another)
        popTimer.stop(); currentPop = ""
        userMode = m
    }
    function closeUser() { userMode = ""; advance() }
    function toggleUser(m, enabled) {
        if (!enabled) return
        if (userMode === m) closeUser(); else openUser(m)
    }
    onUserModeChanged: {
        if (userMode === "launcher") launcher.call("open")
        else if (userMode === "power") power.call("open")
        else if (userMode === "calendar") calendar.call("reset")
        else if (userMode === "theme") themePicker.call("open")
        else if (userMode === "tray") trayPanel.call("open")
        else if (userMode === "wifi") wifiPanel.call("open")
        else if (userMode === "bluetooth") btPanel.call("open")
        else if (userMode === "audio") audioPanel.call("open")
        else if (userMode === "wallpaper") wallpaperPanel.call("open")
        else if (userMode === "notifications") notifPanel.call("open")
        if (userMode !== "" && userMode !== "launcher" && userMode !== "power" && userMode !== "theme" && userMode !== "tray" && userMode !== "wallpaper")
            Qt.callLater(() => escKeys.forceActiveFocus())
    }

    // ------------------------------------------------------------------ hover (debounced)
    Timer { id: leaveTimer; interval: 350; onTriggered: win.hovered = false }
    onHoverRawChanged: {
        if (hoverRaw) { leaveTimer.stop(); hovered = true }
        else leaveTimer.restart()
    }

    // NotifService reads ShellState.notifOpen: no pill pop and no unread bump while the inbox is showing
    Binding { target: ShellState; property: "notifOpen"; value: win.userMode === "notifications" }

    // ------------------------------------------------------------------ polling only when needed
    Binding { target: SystemStats;      property: "active"; value: win.mode === "cc" }
    Binding { target: NetworkService;   property: "active"; value: win.mode === "cc" }
    Binding { target: BluetoothService; property: "active"; value: win.mode === "cc" || win.mode === "bluetooth" }
    Binding { target: AudioService;     property: "active"; value: win.mode === "audio" }
    Binding { target: MediaService;     property: "active"; value: win.mode === "cc" }

    // ------------------------------------------------------------------ event wiring
    Connections {
        target: HyprService
        function onWorkspaceSwitched() { if (Config.enableWorkspace) win.enqueue("workspace", 1200) }
        function onWindowFocused() { if (Config.enableWindowTitle) win.enqueue("window", 1500) }
    }
    Connections {
        target: NotifService
        function onArrived() { win.enqueue("notification", 4500) }
    }
    Connections {
        target: BatteryService
        function onPluggedIn() { if (Config.enableBattery) win.enqueue("charging", 2800) }
        function onLow(level) { if (Config.enableBattery) win.enqueue("low", 3500) }
    }
    Connections {
        target: MediaService
        function onTrackChanged() { if (Config.enableMediaPop && win.mode !== "cc") win.enqueue("media", 3200) }
    }
    Connections {
        target: TimerService
        function onStarted() { if (Config.enableTimer) win.enqueue("timer", 1400) }
        function onFinished() { if (Config.enableTimer) win.enqueue("timer", 6000) }
    }

    // `qs ipc call island <fn>` - bound from Hyprland keybinds (qs -c island ipc call island <fn>)
    IpcHandler {
        target: "island"
        function toggleLauncher(): void { win.toggleUser("launcher", Config.enableLauncher) }
        function togglePower(): void { win.toggleUser("power", Config.enablePower) }
        function toggleControlCenter(): void { win.toggleUser("cc", Config.enableControlCenter) }
        function toggleThemePicker(): void { win.toggleUser("theme", Config.enableThemePicker) }
        function toggleNotifications(): void { win.toggleUser("notifications", true) }
        function clearNotifications(): void { NotifService.clear() }
        function toggleWallpaper(): void { win.toggleUser("wallpaper", true) }
        function randomWallpaper(): void { Quickshell.execDetached([WallpaperService.script, "--random"]) }
        function toggleWifi(): void { win.toggleUser("wifi", true) }
        function toggleBluetooth(): void { win.toggleUser("bluetooth", true) }
        function toggleAudio(): void { win.toggleUser("audio", true) }
        function toggleMute(): void { AudioService.toggleMute() }
        function toggleMicMute(): void { AudioService.toggleMicMute() }
        function mediaPlayPause(): void { MediaService.toggle() }
        function mediaNext(): void { MediaService.next() }
        function mediaPrev(): void { MediaService.prev() }
        function mediaPop(): void { if (MediaService.hasPlayer) win.enqueue("media", 3200) }
        function toggleTray(): void { win.toggleUser("tray", true) }
        function toggleCalendar(): void { win.toggleUser("calendar", Config.enableCalendar) }
        function startTimer(minutes: int): void { if (Config.enableTimer) TimerService.start(minutes) }
        function volumePop(): void { if (Config.enableVolumePop) win.enqueue("volume", 1600) }
        function brightnessPop(): void { if (Config.enableVolumePop) { BrightnessService.refresh(); win.enqueue("brightness", 1600) } }
        function closeAll(): void { win.closeUser() }
        function toggleCaffeine(): void { ShellState.caffeine = !ShellState.caffeine }
        function toggleDnd(): void { ShellState.dnd = !ShellState.dnd }
        function toggleNightLight(): void { NightLightService.toggle() }
        function cancelTimer(): void { TimerService.cancel() }
    }

    // singletons are lazy: touch the ones that must run from startup
    Component.onCompleted: {
        ThemeStore.init()
        HyprService.init()
        NetworkService.init()
        BrightnessService.init()
        NightLightService.init()
        NotifService.init()
        BatteryService.init()
        AudioService.init()
        BluetoothService.init()
        MediaService.init()
    }

    // ------------------------------------------------------------------ the pill
    Loader {                                     // soft shadow, isolated so a missing QtQuick.Effects can't break the island
        active: Config.shadows
        anchors.fill: pill
        source: "components/Shadow.qml"
        onLoaded: item.radius = Qt.binding(() => pill.radius)
    }

    // ---- side islands: visible only while the main pill is small (idle / hover / small pops)
    WorkspaceIsland {
        id: wsIsland
        y: Theme.topMargin
        x: pill.x - 8 - width
        active: Config.enableWorkspaceIsland && win.geo[0] <= 250
    }
    BatteryIsland {
        id: batIsland
        y: Theme.topMargin
        x: pill.x + pill.width + 8
        active: Config.enableBatteryIsland && win.geo[0] <= 250
    }

    // click on empty space (outside the pill) closes the open panel
    MouseArea {
        anchors.fill: parent
        enabled: win.panelOpen
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: win.closeUser()
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.topMargin
        width: win.geo[0]
        height: win.geo[1]
        radius: win.geo[2]
        color: Theme.bg
        border.width: 1                          // hairline frame: the island reads as a docked hardware panel
        border.color: Theme.border
        clip: true                               // clip content while the shape morphs

        Behavior on width  { enabled: Theme.animationsEnabled; SpringAnimation { spring: Theme.spring; damping: Theme.damping; epsilon: 0.3 } }
        Behavior on height { enabled: Theme.animationsEnabled; SpringAnimation { spring: Theme.spring; damping: Theme.damping; epsilon: 0.3 } }
        Behavior on radius { enabled: Theme.animationsEnabled; NumberAnimation { duration: Theme.durRadius; easing.type: Easing.OutCubic } }

        // Esc closes whatever panel is open (launcher, power, control center, theme, calendar)
        Shortcut {
            sequences: ["Escape"]
            enabled: win.userMode !== ""
            onActivated: win.closeUser()
        }
        Item {
            id: escKeys
            focus: true
            Keys.onEscapePressed: win.closeUser()
            // control deck shortcuts (t / w / a / n / p / m) while it is open
            Keys.onPressed: event => { if (win.userMode === "cc") cc.call("handleKey", event) }
        }

        // background click catcher: only active when no panel is open (panels have their own controls)
        MouseArea {
            id: ma
            anchors.fill: parent
            enabled: win.userMode === ""
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: mouse => {
                if (win.currentPop !== "") { win.dismissPop(); return }          // click dismisses a pop
                if (mouse.button === Qt.MiddleButton) { win.toggleUser("tray", true); return }   // middle click = tray
                if (mouse.button === Qt.RightButton) win.toggleUser("calendar", Config.enableCalendar)
                else win.toggleUser("cc", Config.enableControlCenter)
            }
        }

        // while a panel is open, clicks on bare panel areas stop here instead of reaching the backdrop
        MouseArea {
            anchors.fill: parent
            enabled: win.panelOpen
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        }

        // ---- ambient (centered)
        ClockView {
            anchors.centerIn: parent
            shown: win.mode === "idle"
        }
        HoverView {
            anchors.centerIn: parent
            shown: win.mode === "hover"
        }

        // ---- pops (centered)
        WorkspaceView {
            anchors.centerIn: parent
            shown: win.mode === "workspace"
        }
        FadeItem {
            anchors.centerIn: parent
            width: 352; height: 22
            shown: win.mode === "window"
            Text {
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: HyprService.focusedTitle
                elide: Text.ElideRight
                font.family: Theme.fontMono; font.pixelSize: 11
                color: Theme.text
            }
        }
        NotificationView {
            anchors.centerIn: parent
            shown: win.mode === "notification"
        }
        TimerView {
            anchors.centerIn: parent
            shown: win.mode === "timer"
        }
        ChargingView {
            anchors.centerIn: parent
            shown: win.mode === "charging" || win.mode === "low"
            kind: win.mode === "low" ? "low" : "charging"
        }
        VolumePop {
            anchors.centerIn: parent
            shown: win.mode === "volume" || win.mode === "brightness"
            kind: win.mode === "brightness" ? "brightness" : "volume"
        }
        MediaView {
            anchors.centerIn: parent
            shown: win.mode === "media"
        }

        // ---- panels (top-anchored so they don't slide while the pill grows)
        // Each panel is built by LazyView only while it is open, and freed shortly after it closes.
        LazyView {
            id: cc
            want: win.mode === "cc"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: ControlCenter {
                onCloseRequested: win.closeUser()
                onThemeRequested: win.openUser("theme")
                onWifiRequested: win.openUser("wifi")
                onWallpaperRequested: win.openUser("wallpaper")
                onTrayRequested: win.openUser("tray")
                onNotificationsRequested: win.openUser("notifications")
                onPowerRequested: win.openUser("power")
                onBluetoothRequested: win.openUser("bluetooth")
                onAudioRequested: win.openUser("audio")
                onLauncherRequested: win.openUser("launcher")
            }
        }
        LazyView {
            id: themePicker
            want: win.mode === "theme"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: ThemePicker {
                onBackRequested: win.openUser("cc")
                onCloseRequested: win.closeUser()
            }
        }
        LazyView {
            id: wallpaperPanel
            want: win.mode === "wallpaper"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: WallpaperPanel {
                onBackRequested: win.openUser("cc")
                onCloseRequested: win.closeUser()
            }
        }
        LazyView {
            id: notifPanel
            want: win.mode === "notifications"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: NotificationPanel {
                onBackRequested: win.openUser("cc")
                onCloseRequested: win.closeUser()
            }
        }
        LazyView {
            id: wifiPanel
            want: win.mode === "wifi"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: WifiPanel {
                onBackRequested: win.openUser("cc")
                onCloseRequested: win.closeUser()
            }
        }
        LazyView {
            id: btPanel
            want: win.mode === "bluetooth"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: BluetoothPanel {
                onBackRequested: win.openUser("cc")
                onCloseRequested: win.closeUser()
            }
        }
        LazyView {
            id: audioPanel
            want: win.mode === "audio"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: AudioPanel {
                onBackRequested: win.openUser("cc")
                onCloseRequested: win.closeUser()
            }
        }
        LazyView {
            id: trayPanel
            want: win.mode === "tray"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: TrayPanel {
                onBackRequested: win.openUser("cc")
                onCloseRequested: win.closeUser()
            }
        }
        LazyView {
            id: calendar
            want: win.mode === "calendar"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: CalendarView {}
        }
        LazyView {
            id: launcher
            want: win.mode === "launcher"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: Launcher {
                onCloseRequested: win.closeUser()
                onSwitchRequested: target => win.openUser(target)   // keyboard hop out of the launcher
            }
        }
        LazyView {
            id: power
            want: win.mode === "power"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            sourceComponent: PowerMenu {
                onCloseRequested: win.closeUser()
                onBackRequested: win.openUser("cc")
            }
        }
    }
}
