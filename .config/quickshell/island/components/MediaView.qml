// MediaView.qml - the "now playing" pop inside the island: cover + title + artist. Shown when the track changes.
import QtQuick
import qs
import qs.services

FadeItem {
    implicitWidth: 296
    implicitHeight: 32

    Item {
        id: cover
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        width: 32; height: 32
        Image {
            id: art
            anchors.fill: parent
            source: MediaService.artUrl
            sourceSize: Qt.size(64, 64)
            fillMode: Image.PreserveAspectCrop
            smooth: true
            visible: status === Image.Ready
        }
        Rectangle {
            anchors.fill: parent; radius: 4
            visible: art.status !== Image.Ready
            color: Theme.alpha(Theme.accent, 0.15)
            Glyph { anchors.centerIn: parent; width: 16; height: 16; kind: "music"; tint: Theme.accent }
        }
    }
    Column {
        anchors { left: cover.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 1
        Txt { width: parent.width; text: MediaService.title; font.pixelSize: 12; font.weight: Font.DemiBold }
        Txt { width: parent.width; text: MediaService.artist !== "" ? MediaService.artist : MediaService.identity; mono: true; color: Theme.subtext; font.pixelSize: 10 }
    }
}
