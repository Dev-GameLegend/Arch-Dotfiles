// IconBtn.qml - small square text button.
import QtQuick
import qs

Rectangle {
    id: root
    property string label: ""
    property bool filled: false
    signal clicked()
    implicitWidth: 26
    implicitHeight: 26
    radius: Theme.tileR
    color: filled ? Theme.accent : (ma.containsMouse ? Theme.border : "transparent")
    border.width: 1
    border.color: filled ? "transparent" : (ma.containsMouse ? Theme.muted : Theme.border)
    Behavior on color { ColorAnimation { duration: 100 } }
    Text {
        anchors.centerIn: parent
        text: root.label
        color: root.filled ? Theme.bg : Theme.text
        font.family: Theme.fontMono
        font.pixelSize: 13
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
