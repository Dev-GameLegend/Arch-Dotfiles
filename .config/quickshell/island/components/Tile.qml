// Tile.qml - flat action button (icon + label + optional sub). Left click = clicked(), right click = rightClicked().
import QtQuick
import qs

Rectangle {
    id: root
    property string label: ""
    property string sub: ""
    property string icon: ""
    property bool active: false
    property bool danger: false
    signal clicked()
    signal rightClicked()
    implicitHeight: 40
    radius: Theme.tileR
    readonly property color tone: danger ? Theme.danger : Theme.accent
    color: active ? Theme.alpha(tone, ma.containsMouse ? 0.2 : 0.13)
                  : (ma.containsMouse ? (danger ? Theme.alpha(Theme.danger, 0.12) : Theme.border) : Theme.panel)
    border.width: 1
    border.color: active ? Theme.alpha(tone, 0.6) : (ma.containsMouse ? (danger ? Theme.danger : Theme.muted) : Theme.border)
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
        tint: root.active ? root.tone : (root.danger && ma.containsMouse ? Theme.danger : Theme.text)
    }
    Column {
        anchors { left: gl.right; leftMargin: 10; right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 1
        Txt { width: parent.width; text: root.label; font.weight: Font.DemiBold; font.pixelSize: 12 }
        Txt { width: parent.width; visible: text !== ""; text: root.sub; mono: true; color: Theme.subtext; font.pixelSize: 10 }
    }
    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => { if (mouse.button === Qt.RightButton) root.rightClicked(); else root.clicked() }
    }
}
