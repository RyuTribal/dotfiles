pragma ComponentBehavior: Bound

import "../../../services/calendar.js" as CalendarText
import "../../calendar/days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.calendar
import QtQuick

// The Calendar tab's month (layout.md "cal-b"): six weeks from the Monday on or before the 1st, each
// cell its number, its first event as a chip and "{n} more". The whole cell is the target: a click,
// or Enter on the active cell, asks to open that day. When the number and a chip do not both fit the
// cell's height, as at large text in the fixed frame, each cell counts its events instead.
Item {
    id: root

    property var gridDays: []
    property var byDay: []
    property var feeds: ({}) // feed id -> FeedRow
    property string nextId: ""
    property string today: ""
    property string shownMonth: ""
    property int activeIndex: 0
    readonly property alias grid: grid
    readonly property alias cells: cells
    readonly property real cellWidth: width / 7
    readonly property real cellHeight: weeks.height / 6
    readonly property real numberHeight: Math.max(18, Math.ceil(numberMetrics.height) + 3)
    readonly property real chipHeight: Math.ceil(chipMetrics.height) + 3
    readonly property bool chips: cellHeight >= 1 + numberHeight + 1 + chipHeight + 1

    signal opened(int index)
    signal pageRequested(int step)

    function countText(count) {
        return count === 1 ? Translation.tr("1 event") : Translation.tr("%1 events").arg(count);
    }

    function cellLabel(index) {
        const count = (byDay[index] ?? []).length;
        const date = CalendarText.dateText(gridDays[index] ?? "", Translation.tr);
        return count === 0 ? CalendarText.fill(Translation.tr("%1, free"), [date]) : CalendarText.fill(Translation.tr("%1 on %2"), [countText(count), date]);
    }

    FontMetrics {
        id: numberMetrics
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.smaller
    }

    FontMetrics {
        id: chipMetrics
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.weight: Font.Medium
    }

    Row {
        id: weekdays
        Repeater {
            model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            delegate: StyledText {
                required property string modelData
                width: root.cellWidth
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr(modelData)
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
            }
        }
    }

    Item {
        id: weeks
        anchors.top: weekdays.bottom
        anchors.topMargin: 4
        anchors.bottom: parent.bottom
        width: parent.width

        Repeater {
            id: cells

            model: root.gridDays
            delegate: Item {
                id: cell

                required property string modelData
                required property int index
                readonly property var rows: root.byDay[index] ?? []
                readonly property bool isToday: modelData === root.today
                readonly property alias chip: chip
                readonly property alias corner: corner

                x: (index % 7) * root.cellWidth
                y: Math.floor(index / 7) * root.cellHeight
                width: root.cellWidth
                height: root.cellHeight

                Rectangle {
                    anchors.fill: parent
                    color: cell.isToday ? Appearance.colors.colLayer2 : "transparent"
                    border.width: 1
                    border.color: Appearance.colors.colOutlineVariant
                }

                Rectangle {
                    id: number
                    x: 4
                    y: 1
                    width: Math.max(root.numberHeight, dayNumber.implicitWidth + 8)
                    height: root.numberHeight
                    radius: height / 2
                    color: cell.isToday ? Appearance.colors.colPrimary : "transparent"

                    StyledText {
                        id: dayNumber
                        anchors.centerIn: parent
                        text: String(Days.dayNumber(cell.modelData))
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: cell.isToday ? Font.DemiBold : Font.Normal
                        color: cell.isToday ? Appearance.colors.colOnPrimary : Days.sameMonth(cell.modelData, root.shownMonth) ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
                    }
                }

                StyledText {
                    id: corner
                    anchors.left: number.right
                    anchors.leftMargin: 4
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: number.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    visible: text !== ""
                    text: root.chips ? (cell.rows.length > 1 ? Translation.tr("%1 more").arg(cell.rows.length - 1) : "") : cell.rows.length > 0 ? root.countText(cell.rows.length) : ""
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.Medium
                    color: Appearance.colors.colPrimary
                }

                Loader {
                    id: chip
                    x: 3
                    y: number.y + number.height + 1
                    width: parent.width - 6
                    height: root.chipHeight
                    active: root.chips && cell.rows.length > 0
                    sourceComponent: EventChip {
                        row: cell.rows[0]
                        variant: "month"
                        showStart: false
                        feed: cell.rows[0].feed === null ? null : root.feeds[cell.rows[0].feed] ?? null
                        next: cell.rows[0].id === root.nextId
                        button.focusPolicy: Qt.NoFocus
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        grid.pointed(cell.index % 7, Math.floor(cell.index / 7));
                        root.opened(cell.index);
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: grid.outlined && root.activeIndex === cell.index
                    color: "transparent"
                    border.width: 2
                    border.color: Appearance.colors.colPrimary
                }
            }
        }
    }

    WheelHandler {
        property int pending: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            pending += event.angleDelta.y;
            if (Math.abs(pending) < 120)
                return;
            root.pageRequested(pending < 0 ? 1 : -1);
            pending = 0;
        }
    }

    GridFocus {
        id: grid
        columns: 7
        firstRow: 0
        lastRow: 5
        column: root.activeIndex % 7
        row: Math.floor(root.activeIndex / 7)
        Accessible.name: root.cellLabel(root.activeIndex)
        onMoved: (column, row) => root.activeIndex = row * 7 + column
        onEntered: root.opened(root.activeIndex)
    }
}
