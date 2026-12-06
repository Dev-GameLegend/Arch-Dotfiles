// AudioPanel.qml - sound settings inside the island.
//   01 output : volume + pick the default output device
//   02 input  : microphone level / mute + pick the default input device
//   03 apps   : one slider per app that is playing sound right now
// Scrolls when it gets long. Esc closes, the back arrow returns to the control center.
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    width: 480
    height: col.implicitHeight + 2 * Theme.pad
    signal backRequested()
    signal closeRequested()

    function open() { flick.contentY = 0 }

    function iconFor(node) {
        const n = ((node.description || "") + " " + (node.name || "")).toLowerCase()
        if (n.indexOf("bluez") >= 0 || n.indexOf("headphone") >= 0 || n.indexOf("headset") >= 0 || n.indexOf("buds") >= 0) return "headphones"
        return "volume"
    }

    Column {
        id: col
        x: Theme.pad; y: Theme.pad
        width: root.width - 2 * Theme.pad
        spacing: 10

        PanelHead {
            width: parent.width
            title: "sound"
            meta: AudioService.streams.length + " playing"
            onBackRequested: root.backRequested()
            onCloseRequested: root.closeRequested()
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        Flickable {
            id: flick
            width: parent.width
            height: Math.min(inner.implicitHeight, 400)
            contentWidth: width
            contentHeight: inner.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: inner
                width: flick.width
                spacing: 8

                // ---------------------------------------------------------- 01 output
                Cap { width: parent.width; index: "01"; text: "output" }
                DeskSlider {
                    width: parent.width
                    icon: AudioService.muted ? "mute" : "volume"
                    value: AudioService.volume
                    valueText: AudioService.muted ? "mute" : Math.round(AudioService.volume * 100) + "%"
                    fill: AudioService.muted ? Theme.muted : Theme.accent
                    onMoved: v => AudioService.setVolume(v)
                    onIconClicked: AudioService.toggleMute()
                }
                Repeater {
                    model: AudioService.outputs
                    delegate: DeviceRow {
                        required property var modelData
                        width: inner.width
                        label: AudioService.nameOf(modelData)
                        icon: root.iconFor(modelData)
                        current: AudioService.sink !== null && AudioService.sink !== undefined && modelData.id === AudioService.sink.id
                        onClicked: AudioService.setDefaultSink(modelData)
                    }
                }

                // ---------------------------------------------------------- 02 input
                Item { width: 1; height: 2 }
                Cap { width: parent.width; index: "02"; text: "input" }
                DeskSlider {
                    visible: AudioService.hasMic
                    width: parent.width
                    icon: AudioService.micMuted ? "micmute" : "mic"
                    value: AudioService.micVolume
                    valueText: AudioService.micMuted ? "mute" : Math.round(AudioService.micVolume * 100) + "%"
                    fill: AudioService.micMuted ? Theme.muted : Theme.accent
                    onMoved: v => AudioService.setMicVolume(v)
                    onIconClicked: AudioService.toggleMicMute()
                }
                Repeater {
                    model: AudioService.inputs
                    delegate: DeviceRow {
                        required property var modelData
                        width: inner.width
                        label: AudioService.nameOf(modelData)
                        icon: "mic"
                        current: AudioService.source !== null && AudioService.source !== undefined && modelData.id === AudioService.source.id
                        onClicked: AudioService.setDefaultSource(modelData)
                    }
                }
                Txt {
                    visible: AudioService.inputs.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    mono: true; font.pixelSize: 11; color: Theme.subtext
                    text: "no input devices"
                }

                // ---------------------------------------------------------- 03 apps
                Item { width: 1; height: 2 }
                Cap { width: parent.width; index: "03"; text: "apps" }
                Repeater {
                    model: AudioService.streams
                    delegate: Item {
                        id: app
                        required property var modelData
                        readonly property var au: modelData.audio
                        width: inner.width
                        height: 50
                        Txt {
                            id: appName
                            anchors { left: parent.left; top: parent.top }
                            text: AudioService.appName(app.modelData)
                            font.pixelSize: 12; font.weight: Font.DemiBold
                            width: Math.min(implicitWidth, parent.width * 0.4)
                        }
                        Txt {
                            anchors { left: appName.right; leftMargin: 8; right: parent.right; verticalCenter: appName.verticalCenter }
                            text: AudioService.appTitle(app.modelData)
                            mono: true; font.pixelSize: 10; color: Theme.subtext
                        }
                        DeskSlider {
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                            icon: (app.au && app.au.muted) ? "mute" : "volume"
                            value: app.au ? app.au.volume : 0
                            valueText: (app.au && app.au.muted) ? "mute" : Math.round((app.au ? app.au.volume : 0) * 100) + "%"
                            fill: (app.au && app.au.muted) ? Theme.muted : Theme.accent
                            onMoved: v => { if (app.au) { app.au.muted = false; app.au.volume = v } }
                            onIconClicked: { if (app.au) app.au.muted = !app.au.muted }
                        }
                    }
                }
                Txt {
                    visible: AudioService.streams.length === 0
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    mono: true; font.pixelSize: 11; color: Theme.subtext
                    text: "nothing is playing"
                }
            }
        }
    }
}
