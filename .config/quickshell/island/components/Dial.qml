// Dial.qml - circular gauge: 270-degree ring (gap at the bottom), value in the middle, caption under it.
// percent is 0..100; the ring shifts to warn/danger colours when high, same thresholds as Meter.
import QtQuick
import QtQuick.Shapes
import qs

Item {
    id: root
    property string caption: ""
    property real percent: 0
    property string valueText: Math.round(percent) + "%"
    property string detail: ""               // exact figure shown under the caption
    readonly property color tone: percent >= 90 ? Theme.danger : (percent >= 75 ? Theme.warn : Theme.accent)

    readonly property real ring: 54          // ring diameter
    readonly property real stroke: 5
    property real shown: Math.max(0, Math.min(100, percent))
    Behavior on shown { enabled: Theme.animationsEnabled; NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }

    implicitWidth: 84
    implicitHeight: ring + 18 + 14

    Shape {
        id: shape
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        width: root.ring; height: root.ring
        layer.enabled: true
        layer.samples: 4

        ShapePath {                                   // track
            strokeColor: Theme.border
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.ring / 2; centerY: root.ring / 2
                radiusX: (root.ring - root.stroke) / 2; radiusY: (root.ring - root.stroke) / 2
                startAngle: 135; sweepAngle: 270
            }
        }
        ShapePath {                                   // value
            strokeColor: root.tone
            strokeWidth: root.stroke
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.ring / 2; centerY: root.ring / 2
                radiusX: (root.ring - root.stroke) / 2; radiusY: (root.ring - root.stroke) / 2
                startAngle: 135; sweepAngle: Math.max(0.1, 270 * root.shown / 100)
            }
        }
    }

    Txt {
        anchors.centerIn: shape
        text: root.valueText
        mono: true
        font.pixelSize: 12
        font.weight: Font.Medium
        elide: Text.ElideNone
    }
    Txt {
        anchors { horizontalCenter: parent.horizontalCenter; top: shape.bottom; topMargin: 2 }
        text: root.caption
        mono: true; caps: true
        font.pixelSize: 10
        color: Theme.subtext
        elide: Text.ElideNone
    }
    Txt {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
        text: root.detail
        visible: text !== ""
        mono: true
        font.pixelSize: 10
        color: Theme.text
        elide: Text.ElideNone
    }
}
