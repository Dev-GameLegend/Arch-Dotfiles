// VolumePop.qml - kind: "volume" | "brightness"; segmented slider, draggable, wheel works, icon click mutes.
import QtQuick
import qs
import qs.services

FadeItem {
    id: root
    property string kind: "volume"
    readonly property bool isVol: kind === "volume"
    readonly property real level: isVol ? AudioService.volume : BrightnessService.value
    implicitWidth: 276
    implicitHeight: 28

    DeskSlider {
        anchors.fill: parent
        icon: root.isVol ? (AudioService.muted ? "mute" : "volume") : "sun"
        value: root.level
        valueText: (root.isVol && AudioService.muted) ? "mute" : Math.round(root.level * 100) + "%"
        fill: (root.isVol && AudioService.muted) ? Theme.muted : Theme.accent
        onMoved: v => { if (root.isVol) AudioService.setVolume(v); else BrightnessService.set(v) }
        onIconClicked: { if (root.isVol) AudioService.toggleMute() }
    }
}
