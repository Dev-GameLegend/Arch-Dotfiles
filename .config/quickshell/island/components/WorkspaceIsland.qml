// WorkspaceIsland.qml - left of the main pill. Shows the current workspace number;
// hover expands to list the apps open on every workspace (click a row to jump there).
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    property bool active: true
    shown: active

    property bool open: false
    readonly property var rows: {
        const m = HyprService.windowsByWs
        const ws = HyprService.workspaces
        const out = []
        for (let i = 0; i < ws.length; i++) {
            const list = m[ws[i].id] || []
            const counts = {}
            const order = []
            for (let j = 0; j < list.length; j++) {
                const k = list[j].cls
                if (counts[k] === undefined) { counts[k] = 0; order.push(k) }
                counts[k]++
            }
            out.push({ id: ws[i].id, apps: order.map(k => ({ cls: k, n: counts[k] })) })
        }
        return out
    }
    function prettyName(cls) {
        const last = cls.split(".").pop()
        return last.charAt(0).toUpperCase() + last.slice(1)
    }

    width: open ? 300 : 40
    height: open ? Math.max(1, rows.length) * 34 + 16 : Theme.idleH
    Behavior on width  { enabled: Theme.animationsEnabled; SpringAnimation { spring: Theme.spring; damping: Theme.damping; epsilon: 0.3 } }
    Behavior on height { enabled: Theme.animationsEnabled; SpringAnimation { spring: Theme.spring; damping: Theme.damping; epsilon: 0.3 } }

    onShownChanged: if (!shown) open = false
    Binding { target: HyprService; property: "watchClients"; value: root.open }

    HoverHandler {
        id: hh
        onHoveredChanged: {
            if (hovered) { leave.stop(); root.open = true; HyprService.refreshClients() }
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

        // collapsed: just the number
        FadeItem {
            anchors.fill: parent
            shown: !root.open
            Txt {
                anchors.centerIn: parent
                text: HyprService.focusedId
                mono: true
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
        }

        // expanded: one row per workspace
        FadeItem {
            anchors.fill: parent
            shown: root.open
            Column {
                x: 8; y: 8
                spacing: 4
                Repeater {
                    model: root.rows
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool cur: modelData.id === HyprService.focusedId
                        width: root.width - 16
                        height: 30
                        radius: Theme.tileR
                        color: rowMa.containsMouse ? Theme.border : (cur ? Theme.panel : "transparent")

                        Rectangle {
                            x: 4
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22; height: 22; radius: 4
                            color: parent.cur ? Theme.accent : Theme.muted
                            Txt {
                                anchors.centerIn: parent
                                text: modelData.id
                                mono: true
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: parent.parent.cur ? Theme.bg : Theme.text
                            }
                        }
                        Item {
                            x: 36
                            width: parent.width - 44
                            height: parent.height
                            clip: true
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 14
                                Repeater {
                                    model: modelData.apps
                                    delegate: Row {
                                        required property var modelData
                                        readonly property string iconSrc: Quickshell.iconPath(modelData.cls.toLowerCase(), true)
                                        spacing: 5
                                        Image {
                                            visible: parent.iconSrc !== ""
                                            width: visible ? 16 : 0; height: 16
                                            anchors.verticalCenter: parent.verticalCenter
                                            sourceSize: Qt.size(32, 32)
                                            source: parent.iconSrc
                                        }
                                        Txt {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: root.prettyName(modelData.cls) + (modelData.n > 1 ? " ×" + modelData.n : "")
                                            font.pixelSize: 12
                                            elide: Text.ElideNone
                                        }
                                    }
                                }
                                Txt {
                                    visible: modelData.apps.length === 0
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "empty"
                                    color: Theme.subtext
                                    font.pixelSize: 12
                                    elide: Text.ElideNone
                                }
                            }
                        }
                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["hyprctl", "dispatch",
                                "hl.dsp.focus({ workspace = " + modelData.id + " })"])
                        }
                    }
                }
            }
        }
    }
}
