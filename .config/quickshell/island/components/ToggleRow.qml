// ToggleRow.qml - control-deck toggle: status rail, icon, label + sub, state tag on the right.
// Left click = clicked(), right click = rightClicked(). `chevron` marks rows that open a sub-panel.
import QtQuick
import qs

Rectangle {
    id: root
    property string label: ""
    property string sub: ""
    property string icon: ""
    property string tag: ""
    property bool active: false
    property bool chevron: false
    signal clicked()
    signal rightClicked()

    implicitHeight: 46
    radius: Theme.tileR
    color: active ? Theme.alpha(Theme.accent, ma.containsMouse ? 0.2 : 0.13)
                  : (ma.containsMouse ? Theme.border : Theme.panel)
    border.width: 1
    border.color: active ? Theme.alpha(Theme.accent, 0.6) : (ma.containsMouse ? Theme.muted : Theme.border)
    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 100 } }

    Rectangle {                                   // status rail: tall + lit when on, short + dim when off
        anchors.verticalCenter: parent.verticalCenter
        x: 0
        width: 3; radius: 1.5
        height: root.active ? parent.height - 14 : 10
        color: root.active ? Theme.accent : Theme.muted
        Behavior on height { enabled: Theme.animationsEnabled; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 120 } }
    }
    Glyph {
        id: gl
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 18; height: 18
        kind: root.icon
        tint: root.active ? Theme.accent : Theme.text
    }
    Column {
        anchors { left: parent.left; leftMargin: 44; right: tagRow.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        spacing: 1
        Txt { width: parent.width; text: root.label; font.weight: Font.DemiBold; font.pixelSize: 12 }
        Txt { width: parent.width; visible: text !== ""; text: root.sub; mono: true; color: Theme.subtext; font.pixelSize: 10 }
    }
    Row {
        id: tagRow
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 6
        Txt { visible: root.tag !== ""; anchors.verticalCenter: parent.verticalCenter; text: root.tag; mono: true; caps: true; font.pixelSize: 10; elide: Text.ElideNone; color: root.active ? Theme.accent : Theme.subtext }
        Txt { visible: root.chevron; anchors.verticalCenter: parent.verticalCenter; text: "›"; font.pixelSize: 15; elide: Text.ElideNone; color: Theme.subtext }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => { if (mouse.button === Qt.RightButton) root.rightClicked(); else root.clicked() }
    }
}
