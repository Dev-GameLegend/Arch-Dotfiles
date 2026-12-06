// ClockView.qml - idle content: heartbeat square + time.
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 9
        Rectangle {                      // a dot while a timer is running
            visible: Config.enableTimer && TimerService.running
            anchors.verticalCenter: parent.verticalCenter
            width: 5; height: 5; radius: 2.5
            color: Theme.accent
        }
        Txt {
            text: Qt.formatDateTime(clock.date, "HH:mm")
            mono: true
            font.pixelSize: 12
            font.weight: Font.Medium
            elide: Text.ElideNone
        }
    }
}
