// CalendarView.qml - month grid with square cells, prev/next buttons. reset() jumps back to the current month.
import QtQuick
import qs

FadeItem {
    id: root
    width: 324
    height: 282

    property date viewDate: new Date()
    property var today: new Date()
    function reset() { today = new Date(); viewDate = new Date() }
    function shift(n) { viewDate = new Date(viewDate.getFullYear(), viewDate.getMonth() + n, 1) }

    readonly property var dow: Config.weekStartsMonday ? ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
                                                      : ["SU", "MO", "TU", "WE", "TH", "FR", "SA"]
    // weekend columns (dimmed)
    readonly property var weekend: Config.weekStartsMonday ? [5, 6] : [0, 6]
    readonly property var cells: {
        const y = viewDate.getFullYear(), m = viewDate.getMonth()
        const startDow = Config.weekStartsMonday ? 1 : 0
        const lead = (new Date(y, m, 1).getDay() - startDow + 7) % 7
        const days = new Date(y, m + 1, 0).getDate()
        const out = []
        for (let i = 0; i < 42; i++) {
            const d = i - lead + 1
            out.push(d >= 1 && d <= days ? d : 0)
        }
        return out
    }
    readonly property bool sameMonth: viewDate.getMonth() === today.getMonth() && viewDate.getFullYear() === today.getFullYear()
    readonly property real cellW: (width - 32) / 7

    Column {
        x: 16; y: 16
        width: root.width - 32
        spacing: 6

        Item {
            width: parent.width; height: 26
            IconBtn { anchors.left: parent.left; label: "‹"; onClicked: root.shift(-1) }
            Txt {
                anchors.centerIn: parent
                text: Qt.formatDateTime(root.viewDate, "MMMM yyyy")
                mono: true; caps: true
                font.pixelSize: 12; font.weight: Font.DemiBold
                elide: Text.ElideNone
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.reset() }
            }
            IconBtn { anchors.right: parent.right; label: "›"; onClicked: root.shift(1) }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.border }

        Row {
            Repeater {
                model: root.dow
                delegate: Txt {
                    required property var modelData
                    required property int index
                    width: root.cellW; height: 18
                    text: modelData; mono: true; font.pixelSize: 9
                    color: root.weekend.indexOf(index) >= 0 ? Theme.muted : Theme.subtext
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        Grid {
            columns: 7
            Repeater {
                model: root.cells
                delegate: Item {
                    required property var modelData
                    required property int index
                    readonly property bool isToday: modelData > 0 && root.sameMonth && modelData === root.today.getDate()
                    readonly property bool isWeekend: root.weekend.indexOf(index % 7) >= 0
                    width: root.cellW; height: 30
                    Rectangle {
                        anchors.centerIn: parent
                        width: 28; height: 24; radius: Theme.tileR
                        visible: parent.isToday
                        color: Theme.accent
                    }
                    Txt {
                        anchors.centerIn: parent
                        text: modelData > 0 ? modelData : ""
                        mono: true
                        font.pixelSize: 12
                        color: parent.isToday ? Theme.bg : (parent.isWeekend ? Theme.subtext : Theme.text)
                        font.weight: parent.isToday ? Font.Bold : Font.Normal
                        elide: Text.ElideNone
                    }
                }
            }
        }
    }
}
