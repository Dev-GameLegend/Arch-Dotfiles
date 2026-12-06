// Meter.qml - one row: CAPTION  [segmented bar]  value. percent is 0..100; colour shifts to warn/danger when high.
import QtQuick
import qs

Item {
    id: root
    property string caption: ""
    property real percent: 0
    property string valueText: Math.round(percent) + "%"
    readonly property color tone: percent >= 90 ? Theme.danger : (percent >= 75 ? Theme.warn : Theme.accent)
    implicitHeight: 18

    Txt {
        id: cap
        width: 34
        anchors.verticalCenter: parent.verticalCenter
        mono: true; caps: true
        font.pixelSize: 10
        color: Theme.subtext
        text: root.caption
    }
    SegBar {
        anchors { left: cap.right; right: val.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        height: 8
        segments: 26
        value: root.percent / 100
        fill: root.tone
    }
    Txt {
        id: val
        width: 40
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        horizontalAlignment: Text.AlignRight
        mono: true
        font.pixelSize: 11
        text: root.valueText
    }
}
