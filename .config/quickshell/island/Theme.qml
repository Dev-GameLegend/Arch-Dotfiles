// Theme.qml - geometry, motion and colours. Colours come from ThemeStore, which reads
// ~/.config/hypr/colors/colors.lua, so your apply-theme.sh recolours the island live.
//
// Design language ("command deck"): hairline borders, small radii, mono captions,
// segmented meters and keycap hints. Everything is derived from the constants below.
pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    // ---- window / bar geometry
    readonly property int windowW: 900
    readonly property int windowH: 680
    readonly property int topMargin: 6
    readonly property int idleW: 124
    readonly property int idleH: 28
    readonly property int idleR: 8
    readonly property int hoverW: 250
    readonly property int hoverH: 106
    readonly property int hoverR: 14
    readonly property int ccW: 720            // control deck is wide: it is a desktop panel, not a phone sheet
    readonly property int maxPanelH: 600
    readonly property int launcherW: 640
    readonly property int panelR: 10
    readonly property int ccR: 12
    readonly property int tileR: 5
    readonly property int pad: 16

    // ---- motion
    readonly property bool animationsEnabled: Config.animations
    readonly property real spring: 3.2
    readonly property real damping: 0.28
    readonly property int durRadius: 260
    readonly property int durFade: 180

    // ---- colours
    readonly property color bg: ThemeStore.bg0
    readonly property color panel: ThemeStore.bg1
    readonly property color border: ThemeStore.bg2
    readonly property color muted: ThemeStore.bg3
    readonly property color text: ThemeStore.fg
    readonly property color subtext: ThemeStore.gray
    readonly property color accent: ThemeStore.blue
    readonly property color accent2: ThemeStore.cyan
    readonly property color ok: ThemeStore.green
    readonly property color warn: ThemeStore.orange
    readonly property color danger: ThemeStore.red

    readonly property string fontUi: Config.fontUi
    readonly property string fontMono: Config.fontMono

    // c with its alpha replaced: Theme.alpha(Theme.accent, 0.15)
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
}
