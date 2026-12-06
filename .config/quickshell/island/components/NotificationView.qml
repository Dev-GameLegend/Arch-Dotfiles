// NotificationView.qml - the notification pop inside the island.
import QtQuick
import qs
import qs.services

FadeItem {
    implicitWidth: 372
    implicitHeight: 46

    Rectangle {
        id: rail
        anchors.verticalCenter: parent.verticalCenter
        x: 0; width: 3; height: parent.height; radius: 1.5
        color: Theme.accent
    }
    Column {
        anchors { left: rail.right; leftMargin: 12; right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 2
        Txt { width: parent.width; text: NotifService.appName; mono: true; caps: true; color: Theme.accent; font.pixelSize: 9 }
        Txt { width: parent.width; text: NotifService.summary; font.pixelSize: 13; font.weight: Font.DemiBold }
        Txt { width: parent.width; text: NotifService.body.replace(/\n/g, " "); color: Theme.subtext; font.pixelSize: 11 }
    }
}
