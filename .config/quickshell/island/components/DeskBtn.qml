// DeskBtn.qml - small square text button (media controls).
import QtQuick
import qs

Rectangle {
    id: b
    property string label: ""
    property bool filled: false
    signal clicked()
    implicitWidth: 28; implicitHeight: 28
    radius: Theme.tileR
    color: filled ? Theme.accent : (bma.containsMouse ? Theme.border : "transparent")
    border.width: 1
    border.color: filled ? "transparent" : (bma.containsMouse ? Theme.muted : Theme.border)
    Text { anchors.centerIn: parent; text: b.label; color: b.filled ? Theme.bg : Theme.text; font.family: Theme.fontMono; font.pixelSize: 12 }
    MouseArea { id: bma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: b.clicked() }
}
