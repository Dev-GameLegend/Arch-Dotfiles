// ChargingView.qml - kind: "charging" | "low"
import QtQuick
import qs
import qs.services

FadeItem {
    id: root
    property string kind: "charging"
    readonly property color tone: kind === "low" ? Theme.danger : Theme.ok
    implicitWidth: 240
    implicitHeight: 22

    Row {
        anchors.centerIn: parent
        spacing: 10
        Glyph { anchors.verticalCenter: parent.verticalCenter; width: 16; height: 16; kind: "battery"; tint: root.tone }
        Txt { anchors.verticalCenter: parent.verticalCenter; text: root.kind === "low" ? "low battery" : "charging"; mono: true; caps: true; font.pixelSize: 10; color: root.tone; elide: Text.ElideNone }
        SegBar { anchors.verticalCenter: parent.verticalCenter; width: 56; height: 6; segments: 10; value: BatteryService.percent / 100; fill: root.tone }
        Txt { anchors.verticalCenter: parent.verticalCenter; text: BatteryService.percent + "%"; mono: true; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideNone }
    }
}
