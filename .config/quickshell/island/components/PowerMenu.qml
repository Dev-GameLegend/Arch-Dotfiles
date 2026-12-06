// PowerMenu.qml - session menu. Left/Right + Enter, or press l / o / s / r / p.
import QtQuick
import Quickshell
import qs

FadeItem {
    id: root
    width: 548
    height: 118
    signal closeRequested()
    signal backRequested()
    property int sel: 0

    readonly property var items: [
        { key: "l", label: "Lock",     icon: "lock",     cmd: Config.lockCmd,     danger: false },
        { key: "o", label: "Logout",   icon: "logout",   cmd: Config.logoutCmd,   danger: false },
        { key: "s", label: "Suspend",  icon: "suspend",  cmd: Config.suspendCmd,  danger: false },
        { key: "r", label: "Reboot",   icon: "reboot",   cmd: Config.rebootCmd,   danger: true },
        { key: "p", label: "Shutdown", icon: "shutdown", cmd: Config.shutdownCmd, danger: true }
    ]

    function open() { sel = 0; Qt.callLater(() => keys.forceActiveFocus()) }
    function run(i) {
        Quickshell.execDetached(["sh", "-c", items[i].cmd])
        closeRequested()
    }

    Item {
        id: keys
        anchors.fill: parent
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left) { root.sel = (root.sel + 4) % 5; event.accepted = true }
            else if (event.key === Qt.Key_Right) { root.sel = (root.sel + 1) % 5; event.accepted = true }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.run(root.sel); event.accepted = true }
            else if (event.key === Qt.Key_Backspace) { root.backRequested(); event.accepted = true }
            else {
                const k = event.text.toLowerCase()
                for (let i = 0; i < root.items.length; i++)
                    if (root.items[i].key === k && k !== "") { root.run(i); event.accepted = true; break }
            }
        }
    }

    Row {
        x: 16; y: 16
        spacing: 8
        Repeater {
            model: root.items
            delegate: Rectangle {
                id: cell
                required property var modelData
                required property int index
                readonly property bool isSel: index === root.sel
                readonly property color tone: modelData.danger ? Theme.danger : Theme.accent
                width: 96; height: 86
                radius: Theme.tileR
                color: isSel ? Theme.alpha(tone, 0.14) : Theme.panel
                border.width: 1
                border.color: isSel ? tone : Theme.border
                Behavior on color { ColorAnimation { duration: 100 } }
                Behavior on border.color { ColorAnimation { duration: 100 } }

                Column {
                    anchors.centerIn: parent
                    spacing: 7
                    Glyph {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 26; height: 26
                        kind: modelData.icon
                        tint: cell.isSel ? cell.tone : Theme.text
                    }
                    Txt {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.label
                        mono: true
                        font.pixelSize: 11
                        elide: Text.ElideNone
                        color: cell.isSel ? Theme.text : Theme.subtext
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.sel = index
                    onClicked: root.run(index)
                }
            }
        }
    }
}
