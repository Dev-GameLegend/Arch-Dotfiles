// SwitchRow.qml - panel row with a small on/off switch. Clicking anywhere on the row toggles it.
//   checked  = current state (bind it to the real state)     toggled() = the user asked to flip it
import QtQuick
import qs

Rectangle {
    id: root
    property string icon: ""
    property string label: ""
    property string sub: ""
    property bool checked: false
    signal toggled()

    implicitHeight: 38
    radius: Theme.tileR
    color: ma.containsMouse ? Theme.border : Theme.panel
    border.width: 1
    border.color: checked ? Theme.alpha(Theme.accent, 0.6) : (ma.containsMouse ? Theme.muted : Theme.border)
    Behavior on color { ColorAnimation { duration: 100 } }
    Behavior on border.color { ColorAnimation { duration: 100 } }

    Glyph {
        id: gl
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: root.icon !== "" ? 16 : 0
        height: 16
        visible: root.icon !== ""
        kind: root.icon
        tint: root.checked ? Theme.accent : Theme.text
    }
    Column {
        anchors { left: gl.right; leftMargin: 10; right: sw.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 1
        Txt { width: parent.width; text: root.label; font.weight: Font.DemiBold; font.pixelSize: 12 }
        Txt { width: parent.width; visible: text !== ""; text: root.sub; mono: true; color: Theme.subtext; font.pixelSize: 10 }
    }

    Rectangle {                                   // the switch
        id: sw
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        width: 34; height: 18; radius: 9
        color: root.checked ? Theme.alpha(Theme.accent, 0.28) : Theme.bg
        border.width: 1
        border.color: root.checked ? Theme.accent : Theme.muted
        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }
        Rectangle {
            width: 12; height: 12; radius: 6
            y: 3
            x: root.checked ? sw.width - width - 3 : 3
            color: root.checked ? Theme.accent : Theme.subtext
            Behavior on x { enabled: Theme.animationsEnabled; NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 120 } }
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
