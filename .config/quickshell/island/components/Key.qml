// Key.qml - little keycap used for shortcut hints.
import QtQuick
import qs

Rectangle {
    id: root
    property string label: ""
    property bool lit: false
    implicitWidth: Math.max(16, t.implicitWidth + 10)
    implicitHeight: 16
    radius: 3
    color: "transparent"
    border.width: 1
    border.color: lit ? Theme.accent : Theme.muted

    Txt {
        id: t
        anchors.centerIn: parent
        mono: true
        font.pixelSize: 9
        elide: Text.ElideNone
        text: root.label
        color: root.lit ? Theme.accent : Theme.subtext
    }
}
