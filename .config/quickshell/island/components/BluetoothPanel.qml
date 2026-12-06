// BluetoothPanel.qml - bluetooth devices inside the island.
//   switch at the top = Bluetooth on / off     (opening the panel never changes it)
//   click a device  = connect / disconnect   (unknown device: trust + pair, then connect)
//   right-click     = forget a paired device
//   scanning runs only while this panel is open
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs
import qs.services

FadeItem {
    id: root
    width: 460
    height: col.implicitHeight + 2 * Theme.pad
    signal backRequested()
    signal closeRequested()

    function open() { BluetoothService.startScan() }
    onShownChanged: if (!shown) BluetoothService.stopScan()

    Connections {                                    // adapter switched on while the panel is showing: start looking
        target: BluetoothService
        function onEnabledChanged() { if (root.shown && BluetoothService.enabled) scanLater.restart() }
    }
    Timer { id: scanLater; interval: 800; onTriggered: BluetoothService.startScan() }

    function glyphFor(d) {
        const i = (d.icon || "").toLowerCase()
        if (i.indexOf("headphone") >= 0 || i.indexOf("headset") >= 0 || i.indexOf("audio") >= 0 || i.indexOf("speaker") >= 0) return "headphones"
        if (i.indexOf("keyboard") >= 0) return "keyboard"
        if (i.indexOf("mouse") >= 0) return "mouse"
        if (i.indexOf("phone") >= 0) return "phone"
        return "bluetooth"
    }

    ScriptModel { id: devModel; values: BluetoothService.devices }

    Column {
        id: col
        x: Theme.pad; y: Theme.pad
        width: root.width - 2 * Theme.pad
        spacing: 10

        PanelHead {
            width: parent.width
            title: "bluetooth"
            meta: !BluetoothService.enabled ? "off"
                : (BluetoothService.scanning ? "scanning…" : (BluetoothService.connectedCount + " connected"))
            onBackRequested: root.backRequested()
            onCloseRequested: root.closeRequested()
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        SwitchRow {
            width: parent.width
            icon: "bluetooth"; label: "Bluetooth"
            sub: BluetoothService.enabled ? "on" : "off"
            checked: BluetoothService.enabled
            onToggled: BluetoothService.toggle()
        }

        Txt {
            visible: !BluetoothService.enabled && BluetoothService.available
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            mono: true; font.pixelSize: 11
            color: Theme.subtext
            text: "turn the switch on to see your devices"
        }

        ListView {
            id: list
            visible: BluetoothService.enabled && count > 0
            width: parent.width
            height: Math.min(count, 7) * 40
            clip: true
            model: devModel
            delegate: Rectangle {
                id: item
                required property var modelData
                readonly property bool connected: modelData.connected
                readonly property bool paired: modelData.paired || modelData.bonded
                readonly property bool connecting: modelData.state === BluetoothDeviceState.Connecting
                readonly property bool hasBattery: modelData.batteryAvailable === true
                readonly property int pct: hasBattery ? Math.round(modelData.battery <= 1 ? modelData.battery * 100 : modelData.battery) : 0
                width: ListView.view.width
                height: 36
                radius: Theme.tileR
                color: connected ? Theme.alpha(Theme.accent, 0.13) : (ma.containsMouse ? Theme.border : Theme.panel)
                border.width: 1
                border.color: connected ? Theme.alpha(Theme.accent, 0.6) : (ma.containsMouse ? Theme.muted : Theme.border)
                Behavior on color { ColorAnimation { duration: 100 } }

                Rectangle {                              // status rail
                    anchors.verticalCenter: parent.verticalCenter
                    x: 0; width: 3; radius: 1.5
                    height: item.connected ? parent.height - 12 : 0
                    color: Theme.accent
                }
                Glyph {
                    id: dg
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16; height: 16
                    kind: root.glyphFor(item.modelData)
                    tint: item.connected ? Theme.accent : Theme.text
                }
                Txt {
                    anchors { left: dg.right; leftMargin: 12; right: status.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: item.modelData.name
                    font.pixelSize: 12
                    font.weight: item.connected ? Font.DemiBold : Font.Normal
                }
                Row {
                    id: status
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 10
                    Txt {
                        visible: item.hasBattery
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.pct + "%"
                        mono: true; font.pixelSize: 10
                        color: item.pct <= 15 ? Theme.danger : Theme.subtext
                        elide: Text.ElideNone
                    }
                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        text: item.connecting ? "connecting…"
                            : (item.connected ? "● connected"
                            : (item.paired ? "paired" : (ma.containsMouse ? "pair" : "")))
                        mono: true; font.pixelSize: 10
                        color: item.connected ? Theme.accent : Theme.subtext
                        elide: Text.ElideNone
                    }
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) BluetoothService.forget(item.modelData)
                        else BluetoothService.toggleDevice(item.modelData)
                    }
                }
            }
        }

        Txt {
            visible: BluetoothService.enabled && list.count === 0
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            mono: true; font.pixelSize: 11
            color: Theme.subtext
            text: BluetoothService.scanning ? "scanning… put your device in pairing mode" : "no devices yet - press Scan"
        }
        Txt {
            visible: !BluetoothService.available
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            mono: true; font.pixelSize: 10
            color: Theme.warn
            text: "No bluetooth adapter seen by Quickshell (is bluetoothd running?)"
        }

        Row {
            spacing: 6
            FootBtn {
                visible: BluetoothService.enabled
                icon: "reboot"; label: BluetoothService.scanning ? "Stop scan" : "Scan"
                onClicked: BluetoothService.toggleScan()
            }
        }
    }
}
