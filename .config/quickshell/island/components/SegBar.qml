// SegBar.qml - LED-style segmented meter. value 0..1. Segments light up left to right.
import QtQuick
import qs

Item {
    id: root
    property real value: 0
    property int segments: 24
    property color fill: Theme.accent
    property color track: Theme.border
    property int gap: 2
    implicitHeight: 10
    readonly property real segW: Math.max(1, (width - (segments - 1) * gap) / segments)

    Row {
        spacing: root.gap
        Repeater {
            model: root.segments
            delegate: Rectangle {
                required property int index
                readonly property bool lit: (index + 0.5) / root.segments <= root.value + 0.0001
                width: root.segW
                height: root.height
                radius: 1
                color: lit ? root.fill : root.track
                Behavior on color { enabled: Theme.animationsEnabled; ColorAnimation { duration: 90 } }
            }
        }
    }
}
