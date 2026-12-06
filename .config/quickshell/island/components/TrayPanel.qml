// TrayPanel.qml - all tray ("background") apps inside the main island.
//   click an app = open it (menu-only apps like nm-applet show their menu)   right-click = its menu
// Menus are drawn here (QsMenuOpener) instead of as system popups, so every entry is clickable.
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs

FadeItem {
    id: root
    width: 540
    height: col.implicitHeight + 2 * Theme.pad
    signal backRequested()
    signal closeRequested()

    property var menuItem: null          // tray item whose menu is showing (null = app grid)
    property var menuStack: []           // menu handles: item.menu, then entered submenus
    readonly property var curMenu: menuStack.length > 0 ? menuStack[menuStack.length - 1] : null
    readonly property bool inMenu: menuItem !== null

    function open() {
        menuItem = null; menuStack = []
        Qt.callLater(() => keys.forceActiveFocus())
    }
    function openMenu(it) { menuItem = it; menuStack = [it.menu]; keys.forceActiveFocus() }
    function enter(entry) { menuStack = menuStack.concat([entry]) }
    function back() {
        if (menuStack.length > 1) menuStack = menuStack.slice(0, menuStack.length - 1)
        else { menuItem = null; menuStack = [] }
    }
    function cleanText(t) { return (t || "").replace(/(^|\s)_(?=\w)/g, "$1") }   // drop menu mnemonics
    function titleOf(it) { return it ? (it.title || it.tooltipTitle || it.id || "") : "" }

    QsMenuOpener { id: opener; menu: root.curMenu }

    Item {
        id: keys
        anchors.fill: parent
        Keys.onPressed: event => {
            if ((event.key === Qt.Key_Backspace || event.key === Qt.Key_Left) && root.inMenu) {
                root.back(); event.accepted = true
            } else if (event.key === Qt.Key_Backspace && !root.inMenu) {
                root.backRequested(); event.accepted = true      // app grid -> back to control center
            }
        }
    }

    Column {
        id: col
        x: Theme.pad; y: Theme.pad
        width: root.width - 2 * Theme.pad
        spacing: 12

        PanelHead {
            width: parent.width
            title: root.inMenu ? root.titleOf(root.menuItem) : "background apps"
            meta: root.inMenu ? "menu" : SystemTray.items.values.length + " running"
            onBackRequested: root.inMenu ? root.back() : root.backRequested()
            onCloseRequested: root.closeRequested()
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        // ---- app grid
        Flow {
            id: apps
            visible: !root.inMenu
            width: parent.width
            spacing: 8
            readonly property real cell: (width - 4 * spacing) / 5

            Repeater {
                model: SystemTray.items
                delegate: Rectangle {
                    id: tile
                    required property var modelData
                    width: apps.cell; height: 76; radius: Theme.tileR
                    color: ma.containsMouse ? Theme.border : Theme.panel
                    border.width: 1
                    border.color: ma.containsMouse ? Theme.accent : Theme.border
                    Behavior on color { ColorAnimation { duration: 120 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 30; height: 30
                            Image {
                                id: ico
                                anchors.fill: parent
                                source: tile.modelData.icon
                                sourceSize: Qt.size(60, 60)
                                smooth: true
                                visible: status === Image.Ready
                            }
                            Rectangle {                      // letter tile when the icon can't be loaded
                                anchors.fill: parent; radius: 5
                                visible: ico.status !== Image.Ready
                                color: Theme.border
                                Txt {
                                    anchors.centerIn: parent
                                    text: root.titleOf(tile.modelData).charAt(0).toUpperCase()
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                        Txt {
                            width: tile.width - 10
                            horizontalAlignment: Text.AlignHCenter
                            text: root.titleOf(tile.modelData)
                            color: Theme.subtext
                            mono: true
                            font.pixelSize: 10
                        }
                    }
                    MouseArea {
                        id: ma
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: mouse => {
                            const it = tile.modelData
                            if (mouse.button === Qt.LeftButton) {
                                if (it.onlyMenu && it.hasMenu) root.openMenu(it)
                                else { it.activate(); root.closeRequested() }
                            } else if (mouse.button === Qt.RightButton) {
                                if (it.hasMenu) root.openMenu(it); else it.secondaryActivate()
                            } else {
                                it.secondaryActivate()
                            }
                        }
                    }
                }
            }
        }

        Txt {
            visible: !root.inMenu && SystemTray.items.values.length === 0
            width: parent.width
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            horizontalAlignment: Text.AlignHCenter
            color: Theme.subtext
            mono: true
            font.pixelSize: 11
            text: "No tray apps are running. Apps only show here if they create a tray icon."
        }
        // ---- menu of the chosen app (all rows are 36px; scrolls when long, e.g. Wi-Fi networks)
        ListView {
            id: menuList
            visible: root.inMenu
            width: parent.width
            height: Math.min(count, 9) * 36
            clip: true
            model: opener.children
            delegate: Item {
                id: row
                required property var modelData
                width: ListView.view.width
                height: 36

                Rectangle {
                    visible: row.modelData.isSeparator
                    anchors.centerIn: parent
                    width: parent.width - 16; height: 1
                    color: Theme.border
                }
                Rectangle {
                    visible: !row.modelData.isSeparator
                    anchors.fill: parent; anchors.margins: 1
                    radius: Theme.tileR
                    color: (mma.containsMouse && row.modelData.enabled) ? Theme.border : "transparent"

                    Rectangle {                              // check / radio indicator
                        visible: row.modelData.buttonType !== 0
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 14; height: 14
                        radius: row.modelData.buttonType === 2 ? 7 : 2
                        color: row.modelData.checkState === Qt.Checked ? Theme.accent : "transparent"
                        border.width: 1.5; border.color: Theme.muted
                    }
                    Txt {
                        x: 36
                        width: parent.width - 36 - 28
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.cleanText(row.modelData.text)
                        color: row.modelData.enabled ? Theme.text : Theme.subtext
                    }
                    Txt {
                        visible: row.modelData.hasChildren
                        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        text: "›"
                        color: Theme.subtext
                    }
                    MouseArea {
                        id: mma
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: row.modelData.enabled
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (row.modelData.hasChildren) root.enter(row.modelData)
                            else { row.modelData.triggered(); root.closeRequested() }
                        }
                    }
                }
            }
        }
    }
}
