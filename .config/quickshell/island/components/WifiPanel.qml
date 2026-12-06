// WifiPanel.qml - pick a Wi-Fi network inside the island. Secured + unsaved networks ask for a password.
//   switch at the top = Wi-Fi on / off     (opening the panel never changes it)
import QtQuick
import Quickshell
import qs
import qs.services

FadeItem {
    id: root
    width: 460
    height: col.implicitHeight + 2 * Theme.pad
    signal backRequested()
    signal closeRequested()

    property string pwFor: ""

    function open() {
        pwFor = ""
        WifiService.message = ""
        WifiService.scan()
        NetworkService.poll()
    }
    function submitPassword() {
        const s = pwFor
        const pw = pwInput.text
        pwFor = ""
        pwInput.text = ""
        WifiService.connect(s, pw)
    }

    Connections {                                    // Wi-Fi switched on/off from the toggle: rescan shortly after
        target: NetworkService
        function onWifiEnabledChanged() { if (root.shown) rescan.restart() }
    }
    Timer { id: rescan; interval: 1800; onTriggered: WifiService.scan() }

    Column {
        id: col
        x: Theme.pad; y: Theme.pad
        width: root.width - 2 * Theme.pad
        spacing: 10

        PanelHead {
            width: parent.width
            title: "wi-fi"
            meta: WifiService.scanning ? "scanning…" : (WifiService.networks.length + " networks")
            onBackRequested: root.backRequested()
            onCloseRequested: root.closeRequested()
        }
        Rectangle { width: parent.width; height: 1; color: Theme.border }

        SwitchRow {
            width: parent.width
            icon: "wifi"; label: "Wi-Fi"
            sub: NetworkService.wifiEnabled ? (NetworkService.ssid !== "" ? NetworkService.ssid : "on") : "off"
            checked: NetworkService.wifiEnabled
            onToggled: NetworkService.toggleWifi()
        }

        Txt {
            visible: !NetworkService.wifiEnabled
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            mono: true; font.pixelSize: 11
            color: Theme.subtext
            text: "turn the switch on to see networks"
        }

        ListView {
            id: list
            visible: NetworkService.wifiEnabled && WifiService.networks.length > 0
            width: parent.width
            height: Math.min(count, 7) * 40
            clip: true
            model: WifiService.networks
            delegate: Rectangle {
                id: item
                required property var modelData
                width: ListView.view.width
                height: 36
                radius: Theme.tileR
                color: modelData.active ? Theme.alpha(Theme.accent, 0.13) : (ma.containsMouse ? Theme.border : Theme.panel)
                border.width: 1
                border.color: modelData.active ? Theme.alpha(Theme.accent, 0.6) : (ma.containsMouse ? Theme.muted : Theme.border)
                Behavior on color { ColorAnimation { duration: 100 } }

                Rectangle {                              // status rail
                    anchors.verticalCenter: parent.verticalCenter
                    x: 0; width: 3; radius: 1.5
                    height: item.modelData.active ? parent.height - 12 : 0
                    color: Theme.accent
                }
                Row {                                    // 4-step signal bars
                    id: bars
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Repeater {
                        model: 4
                        delegate: Rectangle {
                            required property int index
                            anchors.bottom: parent.bottom
                            width: 3; height: 4 + index * 3; radius: 1
                            color: item.modelData.signal >= (index + 1) * 25 - 12 ? Theme.text : Theme.muted
                        }
                    }
                }
                Txt {
                    x: 40
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40 - 100
                    text: item.modelData.ssid
                    font.pixelSize: 12
                    font.weight: item.modelData.active ? Font.DemiBold : Font.Normal
                }
                Txt {
                    anchors { right: lockGlyph.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    text: item.modelData.signal + "%"
                    mono: true; font.pixelSize: 10; color: Theme.subtext; elide: Text.ElideNone
                    visible: !item.modelData.active
                }
                Glyph {
                    id: lockGlyph
                    visible: item.modelData.secure && !item.modelData.active
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    width: 13; height: 13
                    kind: "lock"
                    tint: Theme.subtext
                }
                Txt {
                    visible: item.modelData.active
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "● connected"
                    mono: true; font.pixelSize: 10
                    color: Theme.accent
                    elide: Text.ElideNone
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const n = item.modelData
                        if (n.active || WifiService.busy) return
                        if (n.secure && !n.saved) {
                            root.pwFor = n.ssid
                            pwInput.text = ""
                            Qt.callLater(() => pwInput.forceActiveFocus())
                        } else {
                            root.pwFor = ""
                            WifiService.connect(n.ssid, "")
                        }
                    }
                }
            }
        }

        Txt {
            visible: NetworkService.wifiEnabled && WifiService.networks.length === 0
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            mono: true; font.pixelSize: 11
            color: Theme.subtext
            text: WifiService.scanning ? "scanning…" : "no networks found"
        }

        // password row (only for secured networks that have no saved profile)
        Rectangle {
            visible: root.pwFor !== ""
            width: parent.width; height: 38; radius: Theme.tileR
            color: Theme.panel
            border.width: 1; border.color: Theme.accent
            TextInput {
                id: pwInput
                anchors { left: parent.left; right: goBtn.left; verticalCenter: parent.verticalCenter; leftMargin: 14; rightMargin: 8 }
                color: Theme.text
                echoMode: TextInput.Password
                passwordCharacter: "•"
                font.family: Theme.fontMono
                font.pixelSize: 13
                clip: true
                onAccepted: root.submitPassword()
            }
            Txt {
                anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                visible: pwInput.text === ""
                text: "password for " + root.pwFor
                mono: true
                color: Theme.subtext
                font.pixelSize: 12
                width: parent.width - 80
            }
            IconBtn {
                id: goBtn
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                width: 28; height: 26; label: "⏎"; filled: true
                onClicked: root.submitPassword()
            }
        }

        Txt {
            visible: text !== ""
            width: parent.width
            wrapMode: Text.WordWrap
            elide: Text.ElideNone
            horizontalAlignment: Text.AlignHCenter
            mono: true
            color: WifiService.busy ? Theme.subtext : (WifiService.message === "Done" ? Theme.ok : Theme.warn)
            font.pixelSize: 11
            text: WifiService.message
        }

        Row {
            spacing: 6
            FootBtn { icon: "reboot"; label: WifiService.scanning ? "Scanning…" : "Rescan"; onClicked: WifiService.scan() }
            FootBtn {
                visible: WifiService.activeSsid !== ""
                danger: true
                icon: "logout"; label: "Disconnect " + WifiService.activeSsid
                onClicked: WifiService.disconnect()
            }
        }
    }
}
