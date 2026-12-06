// TimerView.qml
import QtQuick
import qs
import qs.services

FadeItem {
    implicitWidth: 190
    implicitHeight: 24

    function fmt(s) {
        const m = Math.floor(s / 60), r = s % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }

    Row {
        anchors.centerIn: parent
        spacing: 10
        Txt { anchors.verticalCenter: parent.verticalCenter; text: "timer"; mono: true; caps: true; font.pixelSize: 10; color: Theme.subtext; elide: Text.ElideNone }
        Txt {
            anchors.verticalCenter: parent.verticalCenter
            text: TimerService.running ? fmt(TimerService.remaining) : "time's up"
            mono: true
            color: TimerService.running ? Theme.text : Theme.warn
            font.pixelSize: 15
            font.weight: Font.DemiBold
            elide: Text.ElideNone
        }
    }
}
