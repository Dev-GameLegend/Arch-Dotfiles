// Config.qml - every user-facing switch lives here.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // ---- feature switches (false = that feature never shows / never reacts)
    property bool enableLauncher: true
    property bool enablePower: true
    property bool enableControlCenter: true
    property bool enableThemePicker: true
    property bool enableCalendar: true
    property bool enableTimer: true
    property bool enableVolumePop: true      // volume + brightness pops
    property bool enableWorkspace: true      // workspace-switch pop
    property bool enableWindowTitle: true    // focused-window pop
    property bool enableBattery: true        // charging / low-battery pops
    property bool enableHover: true          // hover the island: time + week strip card
    property bool enableCaffeine: true
    property bool enableWorkspaceIsland: true
    property bool enableBatteryIsland: true

    // false = the island does NOT take over notifications (no pop, no D-Bus claim), so swaync/mako can run alongside it
    property bool enableNotifications: true

    // ---- radios at the start of each session (login / reboot)
    // Applied once per session, so restarting the shell never undoes what you switched on or off by hand.
    property bool bluetoothOffAtStart: true   // Bluetooth is turned off at login; switch it on when you need it
    property bool wifiOnAtStart: true         // Wi-Fi is turned on at login, even if it was left off last time

    // ---- look
    property bool shadows: true
    property bool animations: true
    // true  = the layer-shell window is only as big as the island needs (900x680, centred at the top).
    //         Every pill animation then redraws/recomposites a small surface instead of the whole screen.
    // false = old behaviour: window spans the full screen.
    property bool compactWindow: false
    property string fontUi: "sans-serif"     // e.g. "Inter", "JetBrainsMono Nerd Font"
    property string fontMono: "monospace"    // labels, numbers, key hints. e.g. "JetBrainsMono Nerd Font", "Iosevka"
    property bool weekStartsMonday: false

    // ---- launcher modes:  =calc   ?web search
    property string clipboardCmd: "wl-copy"            // reads text on stdin (on X11: xclip -selection clipboard)
    property string opener: "xdg-open"
    property string searchUrl: "https://duckduckgo.com/?q="
    // "?yt lofi" style shortcuts: first word picks the site
    property var searchEngines: ({
        yt:  { name: "YouTube",       url: "https://www.youtube.com/results?search_query=" },
        gh:  { name: "GitHub",        url: "https://github.com/search?q=" },
        w:   { name: "Wikipedia",     url: "https://en.wikipedia.org/w/index.php?search=" },
        so:  { name: "StackOverflow", url: "https://stackoverflow.com/search?q=" },
        aur: { name: "AUR",           url: "https://aur.archlinux.org/packages?K=" },
        aw:  { name: "Arch Wiki",     url: "https://wiki.archlinux.org/index.php?search=" },
        maps:{ name: "Maps",          url: "https://www.google.com/maps/search/" }
    })

    // ---- extra pops / stats
    property bool enableMediaPop: true         // small pop with cover + title when the track changes
    // NVIDIA GPU stats need `nvidia-smi`, which WAKES a sleeping dGPU on hybrid laptops (battery!). Leave off unless you want it.
    property bool statsNvidia: false

    // ---- placement: "" = first screen, or an output name like "eDP-1"
    property string monitor: ""

    // ---- integration with your existing hyprland setup
    readonly property string home: Quickshell.env("HOME")
    property string colorsFile: home + "/.config/hypr/colors/colors.lua"
    property string themeDir: home + "/.config/color-schemes"   // your palette-driven theme switcher
    property string terminal: "alacritty"

    // ---- power menu commands (run through `sh -c`)
    property string lockCmd: "hyprlock"
    property string logoutCmd: "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"
    property string suspendCmd: "systemctl suspend"
    property string rebootCmd:   "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot' || systemctl reboot"
    property string shutdownCmd: "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff' || systemctl poweroff"
    property int lowBatteryPercent: 15
}
