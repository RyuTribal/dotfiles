import "../../services/calendar.js" as CalendarText
import "days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls as Controls

Item {
    id: root

    property string day: ""
    property var rows: []
    property bool known: true // the rows are the range's answer (CalendarBody.rowsKnown)
    property var feeds: ({})
    property string nextId: ""
    property string today: ""
    property double now: Backend.now
    property int activeIndex: 0
    property int activeHour: 8
    readonly property string monday: Days.mondayOf(day)
    readonly property var weekDays: Days.daysFrom(monday, 7)
    readonly property var range: CalendarText.rangeOf("week", day)
    readonly property int todayIndex: weekDays.indexOf(today)
    readonly property var parts: Days.overlap(Days.timedParts(rows, range.from, range.to))
    readonly property var allDayByDay: weekDays.map(each => rows.filter(row => row.all_day && Days.daysOfRow(row, range.from, range.to).includes(each)))
    readonly property bool empty: known && rows.length === 0
    readonly property alias grid: grid
    readonly property alias hours: hours
    readonly property alias timeGrid: timeGrid
    readonly property alias allDay: allDay
    readonly property string activeDay: weekDays[activeIndex]

    signal slotRequested(var slot, Item opener)
    signal chipActed(string kind, var row, Item opener)

    function show(day, hour) {
        activeIndex = Math.max(0, weekDays.indexOf(day));
        activeHour = hour;
        Qt.callLater(reveal);
    }

    function reveal() {
        if (activeHour < 0)
            return;
        const top = activeHour * timeGrid.hourHeight;
        if (top < hours.contentY)
            hours.contentY = top;
        else if (top + timeGrid.hourHeight > hours.contentY + hours.height)
            hours.contentY = top + timeGrid.hourHeight - hours.height;
    }

    function slot(index, hour) {
        const cell = hour < 0 ? allDay.mapToItem(root, allDay.gutter + index * allDay.dayWidth, 0, allDay.dayWidth, allDay.height) : timeGrid.mapToItem(root, index * timeGrid.dayWidth, hour * timeGrid.hourHeight, timeGrid.dayWidth, timeGrid.hourHeight);
        return {
            day: weekDays[index],
            hour: hour,
            allDay: hour < 0,
            rect: Qt.rect(cell.x, cell.y, cell.width, cell.height)
        };
    }

    function slotAt(x, y) {
        const inStrip = allDay.mapFromItem(root, x, y);
        if (allDay.contains(inStrip) && inStrip.x >= allDay.gutter)
            return allDay.chipAt(inStrip.x, inStrip.y) === null ? slot(Math.min(6, Math.floor((inStrip.x - allDay.gutter) / allDay.dayWidth)), -1) : null;
        const inView = hours.mapFromItem(root, x, y);
        if (!hours.contains(inView))
            return null;
        const inGrid = timeGrid.mapFromItem(root, x, y);
        if (inGrid.x < 0 || inGrid.x >= timeGrid.width || timeGrid.chipAt(inGrid.x, inGrid.y) !== null)
            return null;
        if (timeGrid.addButton.visible && timeGrid.addButton.contains(timeGrid.addButton.mapFromItem(root, x, y)))
            return null;
        return slot(Math.min(6, Math.floor(inGrid.x / timeGrid.dayWidth)), Math.min(23, Math.floor(inGrid.y / timeGrid.hourHeight)));
    }

    function cellLabel(index, hour) {
        const parts = [CalendarText.dateText(weekDays[index], Translation.tr), hour < 0 ? Translation.tr("all day") : Days.hourText(hour)];
        const chips = hour < 0 ? (allDayByDay[index] ?? []).map(row => row.title) : timeGrid.chipsIn(index, hour).map(chip => chip.showsTimeLine ? chip.title + " " + chip.timeLine : chip.title);
        const nowHere = hour >= 0 && index === todayIndex && Math.floor(Days.minutesIntoDay(now) / 60) === hour;
        const result = parts.concat(chips);
        if (nowHere)
            result.push(Translation.tr("now"));
        if (chips.length === 0 && !nowHere)
            result.push(Translation.tr("free"));
        return result.join(", ");
    }

    Component.onCompleted: hours.contentY = 8 * timeGrid.hourHeight

    StyledText {
        id: emptyLine
        width: parent.width
        visible: root.empty
        text: Translation.tr("Nothing planned this week. Click a time to add an event.")
        wrapMode: Text.Wrap
    }

    Row {
        id: heads
        anchors.top: root.empty ? emptyLine.bottom : root.top
        anchors.topMargin: root.empty ? 4 : 0
        x: 48
        Repeater {
            model: root.weekDays
            delegate: Column {
                id: head
                required property string modelData
                required property int index
                readonly property bool isToday: index === root.todayIndex
                width: timeGrid.dayWidth
                spacing: 2
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Translation.tr(["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"][head.index])
                    font.weight: head.isToday ? Font.Bold : Font.Normal
                }
                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: String(Days.dayNumber(head.modelData))
                    color: head.isToday ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer1
                    font.pixelSize: Appearance.font.pixelSize.large
                }
                Rectangle {
                    width: parent.width
                    height: 2
                    color: head.isToday ? Appearance.colors.colPrimary : "transparent"
                }
            }
        }
    }

    AllDayStrip {
        id: allDay
        anchors.top: heads.bottom
        anchors.topMargin: 4
        width: parent.width
        height: implicitHeight
        byDay: root.allDayByDay
        feeds: root.feeds
        nextId: root.nextId
        todayIndex: root.todayIndex
        activeIndex: root.activeIndex
        active: root.activeHour < 0
        outlined: grid.outlined
        onCellClicked: index => {
            grid.pointed(index, -1);
            root.slotRequested(root.slot(index, -1), grid);
        }
        onChipActed: (kind, row, opener) => root.chipActed(kind, row, opener)
    }

    Flickable {
        id: hours
        anchors.top: allDay.bottom
        anchors.topMargin: 4
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        contentWidth: width
        contentHeight: timeGrid.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        Controls.ScrollBar.vertical: Controls.ScrollBar {}

        Repeater {
            model: 24
            delegate: StyledText {
                required property int index
                x: 0
                y: index === 0 ? 2 : index * timeGrid.hourHeight - height / 2
                width: 44
                horizontalAlignment: Text.AlignRight
                text: Days.hourText(index)
                color: Appearance.colors.colSubtext
                font.pixelSize: Appearance.font.pixelSize.smaller
            }
        }

        TimeGrid {
            id: timeGrid
            x: 48
            width: hours.width - 48
            height: implicitHeight
            parts: root.parts
            weekDays: root.weekDays
            feeds: root.feeds
            nextId: root.nextId
            todayIndex: root.todayIndex
            nowMinutes: Days.minutesIntoDay(root.now)
            activeIndex: root.activeIndex
            activeHour: root.activeHour
            outlined: grid.outlined
            showAdd: root.empty
            onCellClicked: (index, hour) => {
                grid.pointed(index, hour);
                root.slotRequested(root.slot(index, hour), grid);
            }
            onAddRequested: root.slotRequested(root.slot(root.todayIndex, Math.floor(nowMinutes / 60)), timeGrid.addButton)
            onChipActed: (kind, row, opener) => root.chipActed(kind, row, opener)
        }
    }

    GridFocus {
        id: grid
        columns: 7
        firstRow: -1
        lastRow: 23
        column: root.activeIndex
        row: root.activeHour
        Accessible.name: root.cellLabel(root.activeIndex, root.activeHour)
        onMoved: (column, row) => {
            root.activeIndex = column;
            root.activeHour = row;
            root.reveal();
        }
        onEntered: root.slotRequested(root.slot(root.activeIndex, root.activeHour), grid)
    }
}
