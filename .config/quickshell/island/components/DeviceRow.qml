// DeviceRow.qml - selectable device line for the audio panel: [icon] name ........ ● default
import QtQuick
import qs

Rectangle {
    id: root
    property string label: ""
    property string icon: ""
    property bool current: false
    signal clicked()

    implicitHeight: 32
    radius: Theme.tileR
    color: current ? Theme.alpha(Theme.accent, 0.13) : (ma.containsMouse ? Theme.border : Theme.panel)
    border.width: 1
    border.color: current ? Theme.alpha(Theme.accent, 0.6) : (ma.containsMouse ? Theme.muted : Theme.border)
    Behavior on color { ColorAnimation { duration: 100 } }

    Rectangle {                                   // status rail
        anchors.verticalCenter: parent.verticalCenter
        x: 0; width: 3; radius: 1.5
        height: root.current ? parent.height - 12 : 0
        color: Theme.accent
    }
    Glyph {
        id: gl
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        width: 14; height: 14
        kind: root.icon
        tint: root.current ? Theme.accent : Theme.subtext
    }
    Txt {
        anchors { left: gl.right; leftMargin: 10; right: tag.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        text: root.label
        font.pixelSize: 12
        font.weight: root.current ? Font.DemiBold : Font.Normal
    }
    Txt {
        id: tag
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        text: root.current ? "● default" : (ma.containsMouse ? "use" : "")
        mono: true; font.pixelSize: 10
        color: root.current ? Theme.accent : Theme.subtext
        elide: Text.ElideNone
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
