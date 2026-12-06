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
    property var feeds: ({})
    property string nextId: ""
    property string today: ""
    property int activeIndex: 0
    // The rows of each page's month, by page (Calendar.windowPages' items), and whether they are its
    // range's answer (CalendarBody.pageKnown).
    property var pageRows: [[], [], []]
    property var pageKnown: [true, true, true]
    property bool reducedMotion: false
    readonly property var range: CalendarText.rangeOf("month", day)
    readonly property var gridDays: Days.daysFrom(CalendarText.dayOf(range.from), 42)
    readonly property bool empty: (pager.shownPeriodPage?.known ?? false) && pager.shownPeriodPage.rows.length === 0
    readonly property alias grid: grid
    readonly property alias pageDays: pager.pageDays
    readonly property alias shownPage: pager.shownPage
    // The shown page's six weeks and their grid.
    readonly property WindowPage weeks: pager.shownContent as WindowPage
    readonly property MonthGrid monthGrid: weeks?.monthGrid ?? null
    readonly property string activeDay: gridDays[activeIndex]

    signal slotRequested(var slot, Item opener)
    signal agendaRequested(string day, Item opener)
    signal chipActed(string kind, var row, Item opener)
    signal pageRequested(int step)

    // Turns one page toward the month `change` moves to (PeriodPager.turnPage).
    function turnPage(step, change) {
        pager.turnPage(step, change);
    }

    function show(day) {
        activeIndex = Math.max(0, gridDays.indexOf(day));
        Qt.callLater(reveal);
    }

    function reveal() {
        const cell = monthGrid.cells.itemAt(activeIndex);
        if (cell === null)
            return;
        if (cell.y < weeks.contentY)
            weeks.contentY = cell.y;
        else if (cell.y + cell.height > weeks.contentY + weeks.height)
            weeks.contentY = cell.y + cell.height - weeks.height;
    }

    function slot(index) {
        const cell = monthGrid.cells.itemAt(index);
        const rect = cell.mapToItem(root, 0, 0, cell.width, cell.height);
        return {
            day: gridDays[index],
            hour: -1,
            allDay: true,
            rect: Qt.rect(rect.x, rect.y, rect.width, rect.height)
        };
    }

    function slotAt(x, y) {
        if (!weeks.contains(weeks.mapFromItem(root, x, y)))
            return null;
        const point = monthGrid.mapFromItem(root, x, y);
        if (point.x < 0 || point.y < 0 || point.x >= monthGrid.width || point.y >= 6 * monthGrid.cellHeight || monthGrid.chipAt(point.x, point.y) !== null)
            return null;
        return slot(Math.min(41, Math.floor(point.y / monthGrid.cellHeight) * 7 + Math.min(6, Math.floor(point.x / monthGrid.cellWidth))));
    }

    function cellLabel(index) {
        const rows = weeks?.byDay[index] ?? [];
        const parts = [String(Days.dayNumber(gridDays[index])), CalendarText.dateText(gridDays[index], Translation.tr)];
        if (rows.length === 0)
            parts.push(Translation.tr("free"));
        const shown = rows.length > 3 ? rows.slice(0, 2) : rows;
        for (const row of shown)
            parts.push(row.title);
        if (rows.length > 3)
            parts.push(Translation.tr("%1 more").arg(rows.length - 2));
        return parts.join(", ");
    }

    // Its line keeps its room in every month, so a turn into or out of an empty month moves no page.
    Item {
        id: emptyLine
        width: parent.width
        height: emptyText.implicitHeight

        StyledText {
            id: emptyText
            width: parent.width
            visible: root.empty
            text: Translation.tr("Nothing planned this month. Click a day to add an event.")
            wrapMode: Text.Wrap
        }
    }

    Row {
        id: weekdays
        anchors.top: emptyLine.bottom
        anchors.topMargin: 4
        Repeater {
            model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            delegate: StyledText {
                required property string modelData
                width: root.width / 7
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr(modelData)
                color: Appearance.colors.colSubtext
            }
        }
    }

    // The month's pages, on the top menu's own paging, so a turn here is the tab's turn and the top menu's
    // tab switch.
    PeriodPager {
        id: pager
        anchors.top: weekdays.bottom
        anchors.topMargin: 4
        anchors.bottom: parent.bottom
        width: parent.width
        period: "month"
        shownDay: root.day
        pageRows: root.pageRows
        pageKnown: root.pageKnown
        reducedMotion: root.reducedMotion
        pageDelegate: windowPage
    }

    // A page: its six weeks, scrolled when the cells' least height does not fit. Only the current page
    // takes the pointer.
    Component {
        id: windowPage

        WindowPage {}
    }

    component WindowPage: Flickable {
        id: weeks

        required property PeriodPager.PeriodPage periodPage
        readonly property alias monthGrid: monthGrid
        readonly property var days: periodPage.range === null ? [] : Days.daysFrom(CalendarText.dayOf(periodPage.range.from), 42)
        readonly property var byDay: periodPage.range === null ? [] : Days.rowsByDay(days, periodPage.rows, periodPage.range.from, periodPage.range.to)

        anchors.fill: parent
        clip: true
        contentWidth: width
        contentHeight: 6 * monthGrid.cellHeight
        boundsBehavior: Flickable.StopAtBounds
        interactive: false
        Controls.ScrollBar.vertical: Controls.ScrollBar {}

        MonthGrid {
            id: monthGrid
            width: weeks.width
            height: Math.max(weeks.height, implicitHeight)
            gridDays: weeks.days
            byDay: weeks.byDay
            feeds: root.feeds
            nextId: root.nextId
            today: root.today
            shownMonth: weeks.periodPage.day
            activeIndex: root.activeIndex
            outlined: grid.outlined && weeks.periodPage.current
            onCellClicked: index => {
                if (!weeks.periodPage.current)
                    return;
                pager.settle();
                grid.pointed(index % 7, Math.floor(index / 7));
                root.slotRequested(root.slot(index), grid);
            }
            onAgendaRequested: (day, opener) => {
                if (!weeks.periodPage.current)
                    return;
                pager.settle();
                root.agendaRequested(day, opener);
            }
            onChipActed: (kind, row, opener) => {
                if (!weeks.periodPage.current)
                    return;
                pager.settle();
                root.chipActed(kind, row, opener);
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
        onMoved: (column, row) => {
            root.activeIndex = row * 7 + column;
            root.reveal();
        }
        onEntered: root.slotRequested(root.slot(root.activeIndex), grid)
    }
}
