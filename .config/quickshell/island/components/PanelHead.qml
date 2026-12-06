// PanelHead.qml - header for sub panels: [‹ BACK]   ■ TITLE   meta [ESC]
import QtQuick
import qs

Item {
    id: root
    property string title: ""
    property string meta: ""
    property bool showBack: true
    signal backRequested()
    signal closeRequested()
    implicitHeight: 26

    Rectangle {
        id: back
        visible: root.showBack
        anchors.verticalCenter: parent.verticalCenter
        width: 26; height: 24
        radius: Theme.tileR
        color: backMa.containsMouse ? Theme.border : "transparent"
        border.width: 1; border.color: backMa.containsMouse ? Theme.muted : Theme.border
        Txt { anchors.centerIn: parent; text: "‹"; font.pixelSize: 16; color: backMa.containsMouse ? Theme.text : Theme.subtext; elide: Text.ElideNone }
        MouseArea { id: backMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.backRequested() }
    }

    Row {
        anchors.centerIn: parent
        spacing: 8
        Txt { text: root.title; mono: true; caps: true; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideNone }
    }

    Row {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 10
        Txt { visible: root.meta !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.meta; mono: true; font.pixelSize: 10; color: Theme.subtext; elide: Text.ElideNone }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 26; height: 24; radius: Theme.tileR
            color: closeMa.containsMouse ? Theme.alpha(Theme.danger, 0.16) : "transparent"
            border.width: 1; border.color: closeMa.containsMouse ? Theme.danger : Theme.border
            Txt { anchors.centerIn: parent; text: "×"; font.pixelSize: 15; color: closeMa.containsMouse ? Theme.danger : Theme.subtext; elide: Text.ElideNone }
            MouseArea { id: closeMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.closeRequested() }
        }
    }
}
