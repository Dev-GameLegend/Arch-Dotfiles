// HeadPill.qml - small rounded pill button (icon + label) used in the notification panel toolbar.
import QtQuick
import qs

Rectangle {
    id: pill
    property string icon: ""
    property string label: ""
    property bool active: false
    property bool danger: false
    signal clicked()
    height: 28
    width: prow.implicitWidth + 22
    radius: 14
    opacity: enabled ? 1 : 0.4
    color: active ? Theme.alpha(Theme.accent, 0.18)
         : (pma.containsMouse ? (danger ? Theme.alpha(Theme.danger, 0.14) : Theme.border) : Theme.panel)
    border.width: 1
    border.color: active ? Theme.alpha(Theme.accent, 0.6) : (pma.containsMouse && danger ? Theme.danger : Theme.border)
    Behavior on color { ColorAnimation { duration: 100 } }
    Row {
        id: prow
        anchors.centerIn: parent
        spacing: 6
        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            width: 13; height: 13
            kind: pill.icon
            tint: pill.active ? Theme.accent : (pill.danger && pma.containsMouse ? Theme.danger : Theme.subtext)
        }
        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: pill.label
            font.pixelSize: 11
            elide: Text.ElideNone
            color: pill.active ? Theme.accent : Theme.text
        }
    }
    MouseArea {
        id: pma
        anchors.fill: parent
        hoverEnabled: true
        enabled: pill.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: pill.clicked()
    }
}
