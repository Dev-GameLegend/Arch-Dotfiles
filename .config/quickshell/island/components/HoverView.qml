// HoverView.qml - shown while the pointer rests on the island: big time + a 5-day week strip.
// Today is highlighted with its full weekday; weekends are tinted.
import QtQuick
import Quickshell
import qs

FadeItem {
    id: root
    implicitWidth: 230
    implicitHeight: 82

    SystemClock { id: clock; precision: SystemClock.Minutes }

    readonly property var days: {
        const d = clock.date
        const out = []
        for (let i = -2; i <= 2; i++) {
            const x = new Date(d.getFullYear(), d.getMonth(), d.getDate() + i)
            const name = Qt.formatDate(x, "ddd")
            out.push({ n: x.getDate(), today: i === 0, weekend: x.getDay() === 0 || x.getDay() === 6, name: name })
        }
        return out
    }

    Column {
        anchors.centerIn: parent
        spacing: 10

        Txt {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            font.pixelSize: 26
            font.weight: Font.DemiBold
            font.letterSpacing: 1.5
            elide: Text.ElideNone
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            Repeater {
                model: root.days
                delegate: Item {
                    id: cell
                    required property var modelData
                    readonly property color tone: modelData.today ? Theme.accent
                        : (modelData.weekend ? Theme.alpha(Theme.danger, 0.85) : Theme.subtext)
                    width: 46; height: 40

                    Txt {
                        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top }
                        text: cell.modelData.today ? cell.modelData.name.toUpperCase() : cell.modelData.name.charAt(0).toUpperCase()
                        mono: true
                        font.pixelSize: 10
                        font.weight: cell.modelData.today ? Font.Bold : Font.Normal
                        color: cell.tone
                        elide: Text.ElideNone
                    }
                    Rectangle {
                        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
                        width: 32; height: 22; radius: Theme.tileR
                        color: cell.modelData.today ? Theme.alpha(Theme.accent, 0.16) : "transparent"
                        border.width: cell.modelData.today ? 1 : 0
                        border.color: Theme.alpha(Theme.accent, 0.5)
                        Txt {
                            anchors.centerIn: parent
                            text: cell.modelData.n
                            mono: true
                            font.pixelSize: cell.modelData.today ? 14 : 12
                            font.weight: cell.modelData.today ? Font.Bold : Font.Normal
                            color: cell.modelData.today ? Theme.accent : (cell.modelData.weekend ? cell.tone : Theme.text)
                            elide: Text.ElideNone
                        }
                    }
                }
            }
        }
    }
}
