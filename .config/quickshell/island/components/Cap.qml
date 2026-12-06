// Cap.qml - section caption: "01  TOGGLES ────────────"
import QtQuick
import qs

Item {
    id: root
    property string text: ""
    property string index: ""
    implicitHeight: 14

    Txt {
        id: t
        anchors.verticalCenter: parent.verticalCenter
        mono: true; caps: true
        font.pixelSize: 10
        color: Theme.subtext
        elide: Text.ElideNone
        text: (root.index !== "" ? root.index + "  " : "") + root.text
    }
    Rectangle {
        anchors { left: t.right; leftMargin: 10; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 1
        color: Theme.border
    }
}
