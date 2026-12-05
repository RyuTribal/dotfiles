import "../../services/calendar.js" as CalendarText
import "days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root

    property string day: ""
    property var rows: []
    property bool known: true // the rows are the range's answer (CalendarBody.rowsKnown)
    property int total: 0
    property var feeds: ({})
    property string nextId: ""
    property string today: ""
    property double now: Backend.now
    readonly property int spanDays: 90
    readonly property bool more: rows.length < total
    readonly property string lastDay: more && rows.length > 0 ? CalendarText.dayOf(rows[rows.length - 1].start_at) : Days.shiftDay(day, spanDays - 1)
    // Without an answer for the range, no week is known to be free: no gap line and no empty state.
    readonly property var entries: known ? entriesOf(rows, day, lastDay, today, now) : []
    readonly property bool empty: known && rows.length === 0 && !more
    readonly property alias list: list

    signal moreRequested
    signal rowOpened(var row, Item opener)
    signal rowTicked(var row)
    signal rowReadOnly(var row)

    function entriesOf(rows, first, last, today, now) {
        const range = CalendarText.rangeOf("agenda", first);
        const byDay = {};
        for (const row of rows) {
            const at = CalendarText.dayOf(Math.max(row.start_at, range.from));
            (byDay[at] = byDay[at] ?? []).push(row);
        }
        const list = [];
        for (let at = first; at <= last; ) {
            const monday = Days.mondayOf(at);
            const sunday = Days.shiftDay(monday, 6);
            if (at === monday && sunday <= last && Days.daysFrom(monday, 7).every(each => byDay[each] === undefined)) {
                list.push({
                    id: "gap:" + monday,
                    kind: "gap",
                    text: CalendarText.fill(Translation.tr("Week %1, %2 to %3: nothing planned"), [CalendarText.weekNumber(monday), CalendarText.dateText(monday, Translation.tr), CalendarText.dateText(sunday, Translation.tr)])
                });
                at = Days.shiftDay(monday, 7);
                continue;
            }
            const dayRows = (byDay[at] ?? []).slice().sort((a, b) => b.all_day - a.all_day || a.start_at - b.start_at);
            if (dayRows.length > 0) {
                list.push({
                    id: "day:" + at,
                    kind: "day",
                    text: at === today ? CalendarText.fill(Translation.tr("%1, Today"), [CalendarText.dateText(at, Translation.tr)]) : CalendarText.dateText(at, Translation.tr)
                });
                const nowAt = at !== today ? -1 : dayRows.findIndex(row => !row.all_day && row.end_at > now);
                dayRows.forEach((row, index) => {
                    if (index === nowAt)
                        list.push({
                            id: "now",
                            kind: "now"
                        });
                    list.push({
                        id: row.id,
                        kind: "row",
                        row: row
                    });
                });
                if (at === today && nowAt < 0 && dayRows.some(row => !row.all_day))
                    list.push({
                        id: "now",
                        kind: "now"
                    });
            }
            at = Days.shiftDay(at, 1);
        }
        if (rows.length > 0 || more)
            list.push({
                id: "fold",
                kind: "fold",
                text: CalendarText.fill(Translation.tr("Showing %1 to %2."), [CalendarText.dateText(first, Translation.tr), CalendarText.dateText(last, Translation.tr)])
            });
        return list;
    }

    function focusedIndex() {
        let item = list.Window.activeFocusItem;
        while (item !== null && item.entryIndex === undefined)
            item = item.parent;
        return item === null ? -1 : item.entryIndex;
    }

    function focusEntry(index) {
        list.positionViewAtIndex(index, ListView.Contain);
        list.itemAtIndex(index)?.takeFocus();
    }

    function focusFirstRow() {
        const index = entries.findIndex(entry => entry.kind === "row" && entry.row.start_at >= Days.startOf(today));
        const first = index >= 0 ? index : entries.findIndex(entry => entry.kind === "row");
        if (first >= 0)
            focusEntry(first);
        return first >= 0;
    }

    function move(key) {
        const at = focusedIndex();
        if (at < 0)
            return false;
        const rowAt = (from, step) => {
            for (let index = from + step; index >= 0 && index < entries.length; index += step) {
                if (entries[index].kind === "row")
                    return index;
            }
            return -1;
        };
        const dayOfEntry = index => CalendarText.dayOf(Math.max(entries[index].row.start_at, CalendarText.rangeOf("agenda", day).from));
        const firstRowOfDay = target => entries.findIndex(entry => entry.kind === "row" && dayOfEntry(entries.indexOf(entry)) === target);
        const here = dayOfEntry(at);
        const days = [...new Set(entries.filter(entry => entry.kind === "row").map(entry => dayOfEntry(entries.indexOf(entry))))];
        const week = days.filter(each => Days.mondayOf(each) === Days.mondayOf(here));
        let target = -1;
        if (key === Qt.Key_Down)
            target = rowAt(at, 1);
        else if (key === Qt.Key_Up)
            target = rowAt(at, -1);
        else if (key === Qt.Key_Right && days.indexOf(here) + 1 < days.length)
            target = firstRowOfDay(days[days.indexOf(here) + 1]);
        else if (key === Qt.Key_Left && days.indexOf(here) > 0)
            target = firstRowOfDay(days[days.indexOf(here) - 1]);
        else if (key === Qt.Key_Home)
            target = firstRowOfDay(week[0]);
        else if (key === Qt.Key_End)
            target = firstRowOfDay(week[week.length - 1]);
        else
            return false;
        if (target >= 0)
            focusEntry(target);
        return true;
    }

    EmptyState {
        anchors.centerIn: parent
        width: Math.min(parent.width, 560)
        visible: root.empty
        icon: "event_available"
        text: Translation.tr("Nothing planned in the next %1 days. Press c to add an event.").arg(root.spanDays)
    }

    StyledListView {
        id: list
        anchors.fill: parent
        visible: !root.empty
        clip: true
        currentIndex: -1
        spacing: 4
        popin: false
        animateAppearance: false
        model: RowModel {
            rows: root.entries
        }
        Keys.onPressed: event => {
            if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier | Qt.ShiftModifier)) && root.move(event.key))
                event.accepted = true;
        }
        delegate: Item {
            id: entry

            required property var modelData
            required property int index
            readonly property int entryIndex: index
            readonly property var row: modelData.kind === "row" ? modelData.row : undefined

            function takeFocus() {
                loader.item?.titleButton?.forceActiveFocus();
            }

            width: list.width
            implicitHeight: loader.implicitHeight

            Loader {
                id: loader
                width: parent.width
                sourceComponent: ({
                        day: dayHeading,
                        row: rowItem,
                        gap: gapLine,
                        now: nowLine,
                        fold: foldLine
                    })[entry.modelData.kind]
            }

            Component {
                id: dayHeading
                StyledText {
                    topPadding: 8
                    text: entry.modelData.text
                    font.weight: Font.Medium
                    Accessible.role: Accessible.Heading
                }
            }
            Component {
                id: rowItem
                CalendarRow {
                    id: calendarRow
                    row: entry.modelData.row
                    feed: entry.modelData.row.feed === null ? null : root.feeds[entry.modelData.row.feed] ?? null
                    next: entry.modelData.row.id === root.nextId
                    now: root.now
                    onOpenRequested: row => root.rowOpened(row, calendarRow.titleButton)
                    onTickRequested: row => root.rowTicked(row)
                    onReadOnlyRequested: row => root.rowReadOnly(row)
                }
            }
            Component {
                id: gapLine
                StyledText {
                    text: entry.modelData.text
                    color: Appearance.colors.colSubtext
                }
            }
            Component {
                id: nowLine
                Item {
                    implicitHeight: 6
                    Accessible.role: Accessible.Separator
                    Accessible.name: Translation.tr("now")
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 2
                        color: Appearance.colors.colPrimary
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: Appearance.colors.colPrimary
                    }
                }
            }
            Component {
                id: foldLine
                FoldLine {
                    text: entry.modelData.text
                    actionText: root.more ? Translation.tr("Show later days") : ""
                    expandable: false
                    onActivated: root.moreRequested()
                }
            }
        }
    }
}
