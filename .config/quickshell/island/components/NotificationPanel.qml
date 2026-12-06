// NotificationPanel.qml - notification inbox that lives INSIDE the island (same morphing pill as the
// wallpaper / theme panels). Toggle: control deck tile or `n`, launcher "n ", or
//   qs -c island ipc call island toggleNotifications
//   - NEW / EARLIER groups, unread dot, critical notifications in the danger colour
//   - hover a card: the time turns into an x.  Middle click also dismisses.
//   - Focus (do not disturb) and Clear pills | Backspace back | Esc close
import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

FadeItem {
    id: root
    width: 440
    height: col.implicitHeight + 2 * Theme.pad
    signal backRequested()
    signal closeRequested()

    // ---- list sizing: grows with the content, capped so the whole panel stays under Theme.maxPanelH
    readonly property int fixedH: 2 * Theme.pad + 26 + 1 + 28 + 3 * 12     // padding + head + divider + toolbar + gaps
    readonly property real maxListH: Theme.maxPanelH - fixedH
    readonly property real listH: NotifService.history.length > 0 ? Math.min(list.contentHeight, maxListH) : 150

    property double now: Date.now()

    // ---- what counts as "new": everything that arrived while the panel was closed, plus anything that arrives while it is open
    property int newAfter: 0                   // ids above this are new
    readonly property int newCount: {
        let n = 0
        const h = NotifService.history
        for (let i = 0; i < h.length; i++) if (h[i].id > newAfter) n++
        return n
    }
    function markSeen() {
        const h = NotifService.history
        const u = Math.min(NotifService.unread, h.length)
        newAfter = u > 0 ? h[u - 1].id - 1 : (h.length > 0 ? h[0].id : 0)
    }
    function open() {
        markSeen()
        NotifService.markRead()
        now = Date.now()
        list.positionViewAtBeginning()
    }
    function ago(ts) {
        const m = Math.floor((now - ts) / 60000)
        if (m < 1) return "now"
        if (m < 60) return m + "m"
        const h = Math.floor(m / 60)
        if (h < 24) return h + "h"
        return Qt.formatDateTime(new Date(ts), "d MMM")
    }

    Timer { interval: 30000; repeat: true; running: root.shown; onTriggered: root.now = Date.now() }

    Item {                                           // Backspace = back to the control deck
        anchors.fill: parent
        Keys.onPressed: event => { if (event.key === Qt.Key_Backspace) { root.backRequested(); event.accepted = true } }
    }

    Column {
        id: col
        x: Theme.pad; y: Theme.pad
        width: root.width - 2 * Theme.pad
        spacing: 12

        PanelHead {
            width: parent.width
            title: "notifications"
            meta: NotifService.history.length > 0 ? NotifService.history.length + " total" : ""
            onBackRequested: root.backRequested()
            onCloseRequested: root.closeRequested()
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        // ---- toolbar
        Item {
            width: parent.width; height: 28
            Txt {
                anchors { left: parent.left; leftMargin: 2; verticalCenter: parent.verticalCenter }
                visible: root.newCount > 0
                text: root.newCount + " new"
                mono: true; caps: true; font.pixelSize: 10; color: Theme.accent
                elide: Text.ElideNone
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                HeadPill {
                    icon: "dnd"; label: "Focus"
                    active: ShellState.dnd
                    onClicked: ShellState.dnd = !ShellState.dnd
                }
                HeadPill {
                    icon: "trash"; label: "Clear"
                    danger: true
                    enabled: NotifService.history.length > 0
                    onClicked: NotifService.clear()
                }
            }
        }

        // ---- list / empty state
        Item {
            width: parent.width
            height: root.listH
            Behavior on height {
                enabled: Theme.animationsEnabled && root.shown
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }

            ListView {
                id: list
                anchors.fill: parent
                visible: NotifService.history.length > 0
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: NotifService.history; objectProp: "id" }

                add: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; from: 0; to: 1; duration: Theme.animationsEnabled ? 180 : 0 }
                        NumberAnimation { property: "x"; from: 36; to: 0; duration: Theme.animationsEnabled ? 220 : 0; easing.type: Easing.OutCubic }
                    }
                }
                remove: Transition {
                    ParallelAnimation {
                        NumberAnimation { property: "opacity"; to: 0; duration: Theme.animationsEnabled ? 140 : 0 }
                        NumberAnimation { property: "x"; to: 48; duration: Theme.animationsEnabled ? 160 : 0; easing.type: Easing.InCubic }
                    }
                }
                displaced: Transition {
                    NumberAnimation { property: "y"; duration: Theme.animationsEnabled ? 180 : 0; easing.type: Easing.OutCubic }
                }

                delegate: Item {
                    id: item
                    required property var modelData
                    required property int index

                    readonly property string iconSrc: Quickshell.iconPath(modelData.icon || "", true)
                    readonly property bool critical: modelData.urgency === 2
                    readonly property bool isNew: modelData.id > root.newAfter
                    readonly property bool prevNew: index > 0 && NotifService.history[index - 1].id > root.newAfter
                    // group label above the first new item, and above the first older item that follows new ones
                    readonly property string group: isNew ? (index === 0 ? "new" : "") : ((index > 0 && prevNew) ? "earlier" : "")
                    readonly property real groupH: group !== "" ? 24 : 0

                    width: ListView.view.width
                    height: groupH + box.height

                    Item {                                   // group label: "NEW  3 ────"
                        visible: item.group !== ""
                        width: parent.width; height: 24
                        Rectangle {
                            visible: item.group === "new"
                            anchors.verticalCenter: parent.verticalCenter
                            x: 2; width: 6; height: 6; radius: 3; color: Theme.accent
                        }
                        Txt {
                            id: glabel
                            anchors.verticalCenter: parent.verticalCenter
                            x: item.group === "new" ? 14 : 2
                            text: item.group === "new" ? "new  " + root.newCount : "earlier"
                            mono: true; caps: true; font.pixelSize: 9
                            color: item.group === "new" ? Theme.accent : Theme.subtext
                            elide: Text.ElideNone
                        }
                        Rectangle {
                            anchors { left: glabel.right; leftMargin: 8; right: parent.right; verticalCenter: parent.verticalCenter }
                            height: 1; color: Theme.border
                        }
                    }

                    Rectangle {
                        id: box
                        y: item.groupH
                        width: parent.width
                        height: Math.max(62, textCol.implicitHeight + 24)
                        radius: Theme.tileR + 3
                        color: hover.hovered ? Theme.alpha(Theme.border, 0.9) : Theme.panel
                        border.width: 1
                        border.color: item.critical ? Theme.alpha(Theme.danger, 0.7)
                                    : (item.isNew ? Theme.alpha(Theme.accent, 0.4) : Theme.border)
                        Behavior on color { ColorAnimation { duration: 100 } }

                        Item {                               // app icon badge
                            x: 14; y: 14
                            width: 32; height: 32
                            Rectangle {
                                anchors.fill: parent; radius: 9
                                color: item.critical ? Theme.alpha(Theme.danger, 0.16) : Theme.border
                                border.width: item.critical ? 1 : 0
                                border.color: Theme.alpha(Theme.danger, 0.6)
                                Txt {
                                    anchors.centerIn: parent
                                    visible: item.iconSrc === ""
                                    text: (item.modelData.app || "?").charAt(0).toUpperCase()
                                    font.weight: Font.DemiBold; font.pixelSize: 13
                                    color: item.critical ? Theme.danger : Theme.text
                                    elide: Text.ElideNone
                                }
                                Image {
                                    anchors.centerIn: parent
                                    width: 22; height: 22
                                    visible: item.iconSrc !== ""
                                    source: item.iconSrc
                                    sourceSize: Qt.size(44, 44)
                                    smooth: true
                                }
                            }
                            Rectangle {                      // unread dot
                                visible: item.isNew
                                x: parent.width - 8; y: -2
                                width: 9; height: 9; radius: 4.5
                                color: item.critical ? Theme.danger : Theme.accent
                                border.width: 2; border.color: Theme.panel
                            }
                        }

                        Column {
                            id: textCol
                            x: 58; y: 12
                            width: parent.width - 58 - 14
                            spacing: 3
                            Item {                           // app name ........ time / x
                                width: parent.width; height: 16
                                Txt {
                                    anchors { left: parent.left; right: stampTxt.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
                                    text: item.modelData.app
                                    mono: true; caps: true; font.pixelSize: 9
                                    color: item.critical ? Theme.danger : Theme.subtext
                                }
                                Txt {
                                    id: stampTxt
                                    anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                    visible: !hover.hovered
                                    text: root.ago(item.modelData.time)
                                    mono: true; font.pixelSize: 9; color: Theme.subtext; elide: Text.ElideNone
                                }
                            }
                            Txt {
                                width: parent.width
                                text: item.modelData.summary
                                font.pixelSize: 12; font.weight: Font.DemiBold
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                verticalAlignment: Text.AlignTop
                            }
                            Txt {
                                width: parent.width
                                visible: text !== ""
                                text: item.modelData.body
                                color: Theme.subtext
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                verticalAlignment: Text.AlignTop
                            }
                        }

                        HoverHandler { id: hover }           // not blocked by the x button (a MouseArea would be)
                        TapHandler {                         // middle click dismisses
                            acceptedButtons: Qt.MiddleButton
                            onTapped: NotifService.remove(item.modelData.id)
                        }
                        IconBtn {                            // replaces the time while hovering
                            visible: hover.hovered
                            anchors { right: parent.right; top: parent.top; rightMargin: 10; topMargin: 8 }
                            width: 22; height: 22; label: "×"
                            onClicked: NotifService.remove(item.modelData.id)
                        }
                    }
                }
            }

            // ---- empty state
            Column {
                visible: NotifService.history.length === 0
                anchors.centerIn: parent
                spacing: 8
                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 30; height: 30
                    kind: "bell"
                    tint: Theme.muted
                }
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "All caught up"
                    font.pixelSize: 13; font.weight: Font.DemiBold
                    elide: Text.ElideNone
                }
                Txt {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: ShellState.dnd ? "Focus is on - pop-ups are muted" : "New notifications will show up here"
                    font.pixelSize: 11; color: Theme.subtext
                    elide: Text.ElideNone
                }
            }
        }
    }
}
