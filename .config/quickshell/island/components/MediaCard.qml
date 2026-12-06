// MediaCard.qml - control-center media player: cover, title / artist, prev / play / next, progress + seek.
//   click the bar to seek | right-click the card to switch player (when more than one is running)
import QtQuick
import qs
import qs.services

Rectangle {
    id: root
    visible: MediaService.hasPlayer
    height: 84
    radius: Theme.tileR
    color: Theme.panel
    border.width: 1
    border.color: Theme.border

    readonly property real frac: MediaService.length > 0 ? Math.max(0, Math.min(1, MediaService.position / MediaService.length)) : 0

    Rectangle {                                   // playing rail
        anchors.verticalCenter: parent.verticalCenter
        x: 0; width: 3; radius: 1.5
        height: MediaService.playing ? parent.height - 14 : 10
        color: MediaService.playing ? Theme.accent : Theme.muted
        Behavior on height { enabled: Theme.animationsEnabled; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    MouseArea {                                   // right click anywhere = next player
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: MediaService.cycle()
    }

    Item {
        id: cover
        x: 14; y: 10
        width: 46; height: 46
        Image {
            id: art
            anchors.fill: parent
            source: MediaService.artUrl
            sourceSize: Qt.size(92, 92)
            fillMode: Image.PreserveAspectCrop
            smooth: true
            visible: status === Image.Ready
        }
        Rectangle {
            anchors.fill: parent; radius: 4
            visible: art.status !== Image.Ready
            color: Theme.alpha(Theme.accent, 0.12)
            border.width: 1; border.color: Theme.border
            Glyph { anchors.centerIn: parent; width: 20; height: 20; kind: "music"; tint: Theme.subtext }
        }
    }

    Column {
        anchors { left: cover.right; leftMargin: 12; right: controls.left; rightMargin: 8; top: parent.top; topMargin: 11 }
        spacing: 2
        Txt { width: parent.width; text: MediaService.title !== "" ? MediaService.title : "Nothing playing"; font.weight: Font.DemiBold; font.pixelSize: 12 }
        Txt { width: parent.width; text: MediaService.artist; mono: true; color: Theme.subtext; font.pixelSize: 10; visible: text !== "" }
        Txt {
            width: parent.width
            text: MediaService.identity + (MediaService.playerCount > 1 ? "  ·  right-click: switch" : "")
            mono: true; caps: true; color: Theme.muted; font.pixelSize: 9
        }
    }
    Row {
        id: controls
        anchors { right: parent.right; rightMargin: 10; top: parent.top; topMargin: 12 }
        spacing: 4
        DeskBtn { label: "«"; onClicked: MediaService.prev() }
        DeskBtn { label: MediaService.playing ? "II" : "▶"; filled: true; onClicked: MediaService.toggle() }
        DeskBtn { label: "»"; onClicked: MediaService.next() }
    }

    // ---- progress
    Txt {
        id: tNow
        anchors { left: parent.left; leftMargin: 14; bottom: parent.bottom; bottomMargin: 8 }
        text: MediaService.fmt(MediaService.position)
        mono: true; font.pixelSize: 9; color: Theme.subtext; elide: Text.ElideNone
    }
    Txt {
        id: tEnd
        anchors { right: parent.right; rightMargin: 14; bottom: parent.bottom; bottomMargin: 8 }
        text: MediaService.length > 0 ? MediaService.fmt(MediaService.length) : "--:--"
        mono: true; font.pixelSize: 9; color: Theme.subtext; elide: Text.ElideNone
    }
    Item {
        id: bar
        anchors { left: tNow.right; leftMargin: 8; right: tEnd.left; rightMargin: 8; verticalCenter: tNow.verticalCenter }
        height: 14
        Rectangle {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: barMa.containsMouse ? 5 : 3
            radius: 1.5
            color: Theme.border
            Behavior on height { enabled: Theme.animationsEnabled; NumberAnimation { duration: 90 } }
            Rectangle {
                width: parent.width * root.frac
                height: parent.height
                radius: parent.radius
                color: MediaService.playing ? Theme.accent : Theme.muted
            }
        }
        MouseArea {
            id: barMa
            anchors.fill: parent
            hoverEnabled: true
            enabled: MediaService.canSeek
            cursorShape: MediaService.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => MediaService.seek(mouse.x / width)
        }
    }
}
