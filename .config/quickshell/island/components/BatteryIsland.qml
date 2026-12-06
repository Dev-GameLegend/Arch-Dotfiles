// BatteryIsland.qml - right of the main pill. Same shape/behaviour as WorkspaceIsland:
// collapsed = small round pill showing only the battery bar; hover = springs open to reveal the percentage.
// Hidden on machines without a battery.
import QtQuick
import qs
import qs.services

FadeItem {
    id: root
    property bool active: true
    shown: active && BatteryService.present

    property bool open: false

    readonly property color tint: BatteryService.plugged ? Theme.ok
        : (BatteryService.percent <= Config.lowBatteryPercent ? Theme.danger : Theme.text)

    // geometry: collapsed width matches the workspace island (40)
    readonly property real collapsedW: 40
    readonly property real glyphW: 25
    readonly property real gap: 8
    readonly property real expandedW: 28 + glyphW + gap + pctText.implicitWidth
    // 0 = collapsed, 1 = fully open (follows the spring so content tracks the shape)
    readonly property real t: Math.max(0, Math.min(1, (width - collapsedW) / Math.max(1, expandedW - collapsedW)))

    width: open ? expandedW : collapsedW
    height: Theme.idleH
    Behavior on width { enabled: Theme.animationsEnabled; SpringAnimation { spring: Theme.spring; damping: Theme.damping; epsilon: 0.3 } }

    onShownChanged: if (!shown) open = false

    HoverHandler {
        onHoveredChanged: {
            if (hovered) { leave.stop(); root.open = true }
            else leave.restart()
        }
    }
    Timer { id: leave; interval: 250; onTriggered: root.open = false }

    Loader {
        active: Config.shadows
        anchors.fill: bg
        source: "Shadow.qml"
        onLoaded: item.radius = Qt.binding(() => bg.radius)
    }

    Rectangle {
        id: bg
        anchors.fill: parent
        color: Theme.bg
        radius: root.open ? 10 : Theme.idleR
        border.width: 1
        border.color: Theme.border
        clip: true
        Behavior on radius { enabled: Theme.animationsEnabled; NumberAnimation { duration: Theme.durRadius; easing.type: Easing.OutCubic } }

        Item {                                   // content block, kept centred while the island grows
            id: content
            width: root.glyphW + root.t * (root.gap + pctText.implicitWidth)
            height: parent.height
            x: (parent.width - width) / 2

            Item {                               // battery glyph
                x: 0
                width: root.glyphW; height: 12
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    width: 22; height: 12; radius: 3
                    color: "transparent"
                    border.width: 1.5
                    border.color: root.tint
                    Rectangle {
                        x: 2.5; y: 2.5
                        height: parent.height - 5
                        width: Math.max(2, (parent.width - 5) * Math.min(100, BatteryService.percent) / 100)
                        radius: 1.5
                        color: root.tint
                    }
                }
                Rectangle { x: 22.5; y: 4; width: 2.5; height: 4; radius: 1; color: root.tint }
            }

            Txt {                                // percentage, fades in on hover
                id: pctText
                x: root.glyphW + root.gap
                anchors.verticalCenter: parent.verticalCenter
                opacity: root.t
                text: BatteryService.percent + "%"
                color: root.tint
                mono: true
                font.pixelSize: 12
                font.weight: Font.Medium
                elide: Text.ElideNone
            }
        }
    }
}

