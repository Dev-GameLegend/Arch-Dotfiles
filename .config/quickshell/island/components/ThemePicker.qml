// ThemePicker.qml - theme browser: palette list on the left, live mock-desktop preview on the right.
//   up/down choose | Enter apply | Backspace back | Esc close | hover selects, click applies
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    width: 760
    height: col.implicitHeight + 2 * Theme.pad
    signal backRequested()
    signal closeRequested()

    readonly property int rowH: 38
    readonly property int visibleRows: 8
    property int sel: 0
    property bool followCurrent: true     // until the user moves, the selection tracks the active theme
    readonly property var selTheme: ThemeList.themes.length > 0 ? ThemeList.themes[Math.min(sel, ThemeList.themes.length - 1)] : null

    function indexOfCurrent() {
        for (let i = 0; i < ThemeList.themes.length; i++)
            if (ThemeList.themes[i].name === ThemeList.current) return i
        return 0
    }
    function open() {
        followCurrent = true
        ThemeList.refresh()
        sel = indexOfCurrent()
        Qt.callLater(() => keys.forceActiveFocus())
    }
    function move(delta) {
        const n = ThemeList.themes.length
        if (n === 0) return
        followCurrent = false
        sel = Math.max(0, Math.min(n - 1, sel + delta))
    }
    function applySel() {
        const t = ThemeList.themes[sel]
        if (t) ThemeList.apply(t.name)
    }

    Connections {
        target: ThemeList
        function onThemesChanged() { if (root.followCurrent) root.sel = root.indexOfCurrent() }
        function onCurrentChanged() { if (root.followCurrent) root.sel = root.indexOfCurrent() }
    }

    Item {
        id: keys
        anchors.fill: parent
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Up || event.key === Qt.Key_Left) { root.move(-1); event.accepted = true }
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Right) { root.move(1); event.accepted = true }
            else if (event.key === Qt.Key_PageUp) { root.move(-root.visibleRows); event.accepted = true }
            else if (event.key === Qt.Key_PageDown) { root.move(root.visibleRows); event.accepted = true }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.applySel(); event.accepted = true }
            else if (event.key === Qt.Key_Backspace) { root.backRequested(); event.accepted = true }
        }
    }

    Column {
        id: col
        x: Theme.pad; y: Theme.pad
        width: root.width - 2 * Theme.pad
        spacing: 12

        PanelHead {
            width: parent.width
            title: "theme"
            meta: ThemeList.themes.length + " palettes"
            onBackRequested: root.backRequested()
            onCloseRequested: root.closeRequested()
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        Row {
            id: body
            width: parent.width
            spacing: 16
            visible: ThemeList.themes.length > 0
            readonly property real listW: 300
            readonly property real bodyH: Math.max(250, list.height)

            // ---------------- palette list
            ListView {
                id: list
                width: body.listW
                height: Math.min(root.visibleRows, Math.max(1, ThemeList.themes.length)) * root.rowH
                clip: true
                model: ThemeList.themes
                currentIndex: root.sel
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === root.sel
                    readonly property bool isCurrent: modelData.name === ThemeList.current
                    width: ListView.view.width
                    height: root.rowH - 2
                    radius: Theme.tileR
                    color: isSel ? Theme.alpha(Theme.accent, 0.13) : "transparent"
                    border.width: 1
                    border.color: isSel ? Theme.alpha(Theme.accent, 0.6) : "transparent"
                    Behavior on color { ColorAnimation { duration: 90 } }

                    Txt { x: 10; width: 20; anchors.verticalCenter: parent.verticalCenter; text: (row.index + 1 < 10 ? "0" : "") + (row.index + 1); mono: true; font.pixelSize: 10; color: Theme.muted; elide: Text.ElideNone }
                    Row {
                        x: 34
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Repeater {
                            model: [row.modelData.bg0, row.modelData.blue, row.modelData.cyan, row.modelData.red]
                            delegate: Rectangle {
                                required property var modelData
                                width: 12; height: 12; radius: 2
                                color: modelData
                                border.width: 1; border.color: Theme.muted
                            }
                        }
                    }
                    Txt {
                        x: 100
                        width: parent.width - 100 - 64
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.name
                        font.pixelSize: 12
                        font.weight: row.isSel ? Font.DemiBold : Font.Normal
                    }
                    Txt {
                        visible: row.isCurrent
                        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                        text: "● active"
                        mono: true; font.pixelSize: 9
                        color: Theme.accent
                        elide: Text.ElideNone
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: { root.followCurrent = false; root.sel = row.index }
                        onClicked: { root.sel = row.index; root.applySel() }
                    }
                }
            }

            // ---------------- live preview: a tiny mock desktop painted with the selected palette
            Rectangle {
                id: preview
                readonly property var t: root.selTheme
                readonly property color pbg: t ? t.bg0 : Theme.bg
                readonly property color pblue: t ? t.blue : Theme.accent
                readonly property color pcyan: t ? t.cyan : Theme.text
                readonly property color pred: t ? t.red : Theme.danger
                readonly property color pbar: Qt.tint(pbg, Qt.rgba(pcyan.r, pcyan.g, pcyan.b, 0.1))
                width: body.width - body.listW - body.spacing
                height: body.bodyH
                radius: 8
                color: pbg
                border.width: 1; border.color: Theme.border
                clip: true
                Behavior on color { ColorAnimation { duration: 140 } }

                // mock island
                Rectangle {
                    x: (parent.width - width) / 2; y: 10
                    width: 84; height: 16; radius: 5
                    color: preview.pbar
                    border.width: 1; border.color: Qt.rgba(preview.pcyan.r, preview.pcyan.g, preview.pcyan.b, 0.25)
                    Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 4; height: 4; radius: 1; color: preview.pblue }
                    Rectangle { x: 20; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 3; radius: 1; color: preview.pcyan; opacity: 0.8 }
                }

                // mock terminal window
                Rectangle {
                    x: 18; y: 40
                    width: parent.width - 36; height: 124
                    radius: 6
                    color: preview.pbar
                    border.width: 1; border.color: Qt.rgba(preview.pcyan.r, preview.pcyan.g, preview.pcyan.b, 0.2)
                    Row {
                        x: 10; y: 8; spacing: 5
                        Rectangle { width: 7; height: 7; radius: 3.5; color: preview.pred }
                        Rectangle { width: 7; height: 7; radius: 3.5; color: preview.pblue }
                        Rectangle { width: 7; height: 7; radius: 3.5; color: preview.pcyan }
                    }
                    Column {
                        x: 12; y: 28
                        spacing: 4
                        Row { spacing: 6
                            Txt { text: "❯"; mono: true; font.pixelSize: 11; color: preview.pblue; elide: Text.ElideNone }
                            Txt { text: "theme --apply"; mono: true; font.pixelSize: 11; color: preview.pcyan; elide: Text.ElideNone }
                        }
                        Row { spacing: 6
                            Txt { text: "name"; mono: true; font.pixelSize: 11; color: preview.pblue; width: 38; elide: Text.ElideNone }
                            Txt { text: preview.t ? preview.t.name : ""; mono: true; font.pixelSize: 11; color: preview.pcyan; elide: Text.ElideNone }
                        }
                        Row { spacing: 6
                            Txt { text: "bg"; mono: true; font.pixelSize: 11; color: preview.pblue; width: 38; elide: Text.ElideNone }
                            Txt { text: preview.t ? preview.t.bg0 : ""; mono: true; font.pixelSize: 11; color: preview.pcyan; elide: Text.ElideNone }
                        }
                        Row { spacing: 6
                            Txt { text: "error"; mono: true; font.pixelSize: 11; color: preview.pblue; width: 38; elide: Text.ElideNone }
                            Txt { text: "something broke"; mono: true; font.pixelSize: 11; color: preview.pred; elide: Text.ElideNone }
                        }
                        Row { spacing: 6
                            Txt { text: "❯"; mono: true; font.pixelSize: 11; color: preview.pblue; elide: Text.ElideNone }
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 12; color: preview.pcyan }
                        }
                    }
                }

                // swatch strip + apply
                Row {
                    x: 18
                    anchors { bottom: parent.bottom; bottomMargin: 14 }
                    spacing: 6
                    Repeater {
                        model: [preview.pblue, preview.pcyan, preview.pred]
                        delegate: Rectangle {
                            required property var modelData
                            width: 36; height: 14; radius: 3
                            color: modelData
                        }
                    }
                }
                FootBtn {
                    anchors { right: parent.right; rightMargin: 14; bottom: parent.bottom; bottomMargin: 10 }
                    filled: true
                    label: root.selTheme && root.selTheme.name === ThemeList.current ? "Applied" : "Apply"
                    hint: "⏎"
                    onClicked: root.applySel()
                }
            }
        }

        Txt {
            visible: ThemeList.themes.length === 0
            width: parent.width
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            horizontalAlignment: Text.AlignHCenter
            mono: true
            color: Theme.subtext
            font.pixelSize: 11
            text: "No palettes found in " + Config.themeDir + "/palettes. Run setup-theme-switcher.sh first."
        }
    }
}
