// StatRow.qml - one line of the system readout:  LABEL ............ value
import QtQuick
import qs

Item {
    id: root
    property string label: ""
    property string value: ""
    property color tone: Theme.text
    implicitHeight: 16

    Txt {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: root.label
        mono: true; caps: true
        font.pixelSize: 10
        color: Theme.subtext
        elide: Text.ElideNone
    }
    Txt {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: root.value
        mono: true
        font.pixelSize: 11
        color: root.tone
        elide: Text.ElideNone
    }
}
