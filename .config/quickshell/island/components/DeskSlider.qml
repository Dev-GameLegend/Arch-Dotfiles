// DeskSlider.qml - segmented level slider: icon button (click = onIconClicked), LED bar you can click/drag,
// mouse-wheel support and a mono value label. Emits moved(v); the owner updates `value`.
import QtQuick
import qs

Item {
    id: root
    property real value: 0
    property string icon: ""
    property string valueText: Math.round(value * 100) + "%"
    property color fill: Theme.accent
    property real wheelStep: 0.05
    signal moved(real v)
    signal iconClicked()
    implicitHeight: 30

    Rectangle {                                   // icon button
        id: iconBox
        anchors.verticalCenter: parent.verticalCenter
        width: 28; height: 28
        radius: Theme.tileR
        color: iconMa.containsMouse ? Theme.border : "transparent"
        border.width: 1
        border.color: iconMa.containsMouse ? Theme.muted : Theme.border
        Glyph { anchors.centerIn: parent; width: 16; height: 16; kind: root.icon; tint: Theme.text }
        MouseArea { id: iconMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.iconClicked() }
    }
    Item {
        id: area
        anchors { left: iconBox.right; leftMargin: 10; right: label.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        height: 24
        SegBar {
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
            height: (sma.containsMouse || sma.pressed) ? 14 : 10
            segments: Math.max(8, Math.floor(width / 9))
            value: Math.max(0, Math.min(1, root.value))
            fill: root.fill
            Behavior on height { enabled: Theme.animationsEnabled; NumberAnimation { duration: 90 } }
        }
        MouseArea {
            id: sma
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.PointingHandCursor
            function emitAt(mx) { root.moved(Math.max(0, Math.min(1, mx / width))) }
            onPressed: mouse => emitAt(mouse.x)
            onPositionChanged: mouse => { if (pressed) emitAt(mouse.x) }
            onWheel: wheel => root.moved(Math.max(0, Math.min(1, root.value + (wheel.angleDelta.y > 0 ? root.wheelStep : -root.wheelStep))))
        }
    }
    Txt {
        id: label
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 40
        horizontalAlignment: Text.AlignRight
        text: root.valueText
        mono: true
        color: Theme.subtext
        font.pixelSize: 11
    }
}
