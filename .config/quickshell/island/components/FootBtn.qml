// FootBtn.qml - compact outlined button:  [icon] Label [key]
import QtQuick
import qs

Rectangle {
    id: root
    property string label: ""
    property string hint: ""
    property string icon: ""
    property bool danger: false
    property bool filled: false
    signal clicked()

    implicitHeight: 26
    implicitWidth: row.implicitWidth + 18
    radius: Theme.tileR
    readonly property color tone: danger ? Theme.danger : Theme.accent
    color: filled ? (ma.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent)
                  : (ma.containsMouse ? (danger ? Theme.alpha(Theme.danger, 0.16) : Theme.border) : "transparent")
    border.width: 1
    border.color: filled ? "transparent" : (ma.containsMouse ? (danger ? Theme.danger : Theme.muted) : Theme.border)
    Behavior on color { ColorAnimation { duration: 100 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Glyph {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            width: 14; height: 14
            kind: root.icon
            tint: root.filled ? Theme.bg : (root.danger && ma.containsMouse ? Theme.danger : Theme.text)
        }
        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            mono: true
            font.pixelSize: 11
            elide: Text.ElideNone
            color: root.filled ? Theme.bg : (root.danger && ma.containsMouse ? Theme.danger : Theme.text)
        }
        Key { visible: root.hint !== ""; anchors.verticalCenter: parent.verticalCenter; label: root.hint }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
