// WorkspaceView.qml - row of bars, focused one stretched and lit.
import QtQuick
import qs
import qs.services

FadeItem {
    implicitWidth: Math.max(1, HyprService.workspaces.length) * 30
    implicitHeight: 14

    Row {
        anchors.centerIn: parent
        Repeater {
            model: HyprService.workspaces
            delegate: Item {
                required property var modelData
                readonly property bool focused: modelData.id === HyprService.focusedId
                width: 30; height: 14
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.focused ? 22 : 10
                    height: 4; radius: 1
                    color: parent.focused ? Theme.accent : Theme.muted
                    Behavior on width { enabled: Theme.animationsEnabled; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }
        }
    }
}
