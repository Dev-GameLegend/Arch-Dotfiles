// WallpaperPanel.qml - wallpaper browser: big preview on the left, thumbnail grid on the right.
//   arrows choose | Enter apply | R random | Backspace back | Esc close | hover selects, click applies
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    width: 800
    height: col.implicitHeight + 2 * Theme.pad
    signal backRequested()
    signal closeRequested()

    readonly property int columns: 3
    property int sel: 0
    property bool followCurrent: true     // until the user moves, the selection tracks the active wallpaper
    readonly property string selFile: (WallpaperService.files.length > 0 && sel < WallpaperService.files.length) ? WallpaperService.files[sel] : ""

    function open() {
        followCurrent = true
        WallpaperService.refresh()
        Qt.callLater(() => keys.forceActiveFocus())
    }
    function move(delta) {
        const n = WallpaperService.files.length
        if (n === 0) return
        followCurrent = false
        sel = Math.max(0, Math.min(n - 1, sel + delta))
    }
    function applySel() {
        const f = WallpaperService.files[sel]
        if (f) WallpaperService.apply(f)
    }

    Connections {
        target: WallpaperService
        function onCurrentIndexChanged() { if (root.followCurrent && WallpaperService.currentIndex >= 0) root.sel = WallpaperService.currentIndex }
        function onFilesChanged() { if (root.followCurrent && WallpaperService.currentIndex >= 0) root.sel = WallpaperService.currentIndex }
    }

    Item {
        id: keys
        anchors.fill: parent
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Left) { root.move(-1); event.accepted = true }
            else if (event.key === Qt.Key_Right) { root.move(1); event.accepted = true }
            else if (event.key === Qt.Key_Up) { root.move(-root.columns); event.accepted = true }
            else if (event.key === Qt.Key_Down) { root.move(root.columns); event.accepted = true }
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.applySel(); event.accepted = true }
            else if (event.key === Qt.Key_R) { WallpaperService.random(); event.accepted = true }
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
            title: "wallpaper"
            meta: WallpaperService.files.length + " images"
            onBackRequested: root.backRequested()
            onCloseRequested: root.closeRequested()
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        Row {
            id: body
            width: parent.width
            spacing: 16
            visible: WallpaperService.files.length > 0
            readonly property real leftW: 372

            // ---------------- big preview
            Column {
                width: body.leftW
                spacing: 10

                Rectangle {
                    width: parent.width
                    height: Math.round(width * 9 / 16)
                    radius: 8
                    color: Theme.panel
                    border.width: 1; border.color: Theme.border
                    clip: true
                    Image {
                        anchors.fill: parent; anchors.margins: 1
                        source: root.selFile !== "" ? "file://" + root.selFile : ""
                        sourceSize: Qt.size(744, 420)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }
                    Rectangle {                              // caption strip
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                        height: 26
                        color: "#b3000000"
                        Txt { anchors { left: parent.left; leftMargin: 10; right: idx.left; rightMargin: 8; verticalCenter: parent.verticalCenter } text: WallpaperService.nameOf(root.selFile); mono: true; font.pixelSize: 11; color: "white" }
                        Txt {
                            id: idx
                            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                            text: (root.sel + 1) + " / " + WallpaperService.files.length
                            mono: true; font.pixelSize: 10; color: "#cccccc"; elide: Text.ElideNone
                        }
                    }
                    Rectangle {                              // "active" badge
                        visible: root.selFile === WallpaperService.current
                        anchors { left: parent.left; top: parent.top; margins: 8 }
                        width: badge.implicitWidth + 14; height: 20; radius: 4
                        color: Theme.accent
                        Txt { id: badge; anchors.centerIn: parent; text: "● active"; mono: true; font.pixelSize: 10; color: Theme.bg; elide: Text.ElideNone }
                    }
                }
                Row {
                    spacing: 6
                    FootBtn { filled: true; label: "Apply"; hint: "⏎"; onClicked: root.applySel() }
                    FootBtn { icon: "reboot"; label: "Random"; hint: "r"; onClicked: WallpaperService.random() }
                }
            }

            // ---------------- thumbnail grid
            GridView {
                id: grid
                width: body.width - body.leftW - body.spacing
                cellWidth: width / root.columns
                cellHeight: 76
                height: Math.min(4, Math.ceil(Math.max(1, WallpaperService.files.length) / root.columns)) * cellHeight
                clip: true
                model: WallpaperService.files
                currentIndex: root.sel
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, GridView.Contain)

                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    width: grid.cellWidth; height: grid.cellHeight
                    readonly property bool isSel: index === root.sel
                    readonly property bool isCurrent: modelData === WallpaperService.current

                    Rectangle {
                        anchors.fill: parent; anchors.margins: 3
                        color: Theme.panel
                        radius: 5
                        clip: true
                        Image {
                            anchors.fill: parent; anchors.margins: 1
                            source: "file://" + cell.modelData
                            sourceSize: Qt.size(260, 160)         // decode small: keeps big wallpapers fast
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            opacity: cell.isSel ? 1 : 0.72
                            Behavior on opacity { enabled: Theme.animationsEnabled; NumberAnimation { duration: 100 } }
                        }
                        Rectangle {                              // selection / active frame
                            anchors.fill: parent
                            radius: 5
                            color: "transparent"
                            border.width: cell.isSel ? 2 : (cell.isCurrent ? 1 : 1)
                            border.color: cell.isSel ? Theme.accent : (cell.isCurrent ? Theme.accent2 : Theme.border)
                        }
                        Rectangle {                              // marker = currently applied
                            visible: cell.isCurrent
                            anchors { right: parent.right; top: parent.top; margins: 5 }
                            width: 7; height: 7; radius: 1
                            color: Theme.accent
                            border.width: 1; border.color: Theme.bg
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: { root.followCurrent = false; root.sel = cell.index }
                            onClicked: { root.sel = cell.index; root.applySel() }
                        }
                    }
                }
            }
        }

        Txt {
            visible: WallpaperService.files.length === 0
            width: parent.width
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            horizontalAlignment: Text.AlignHCenter
            mono: true
            color: Theme.subtext
            font.pixelSize: 11
            text: "No images found in " + WallpaperService.dir
        }
    }
}
