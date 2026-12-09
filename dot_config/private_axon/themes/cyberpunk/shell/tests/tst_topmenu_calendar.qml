import QtQuick
import QtTest
import Quickshell.Io
import "cyberpunk.js" as Cyberpunk
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.lib.topics
import qs.themes.cyberpunk.shell.topmenu

// The cyberpunk Calendar tab over lib/topics/Calendar.qml, FakeAxon and the calendar golden (today is
// Sun 25/10/2026, 11:00), its month answered by hand from Axon.calls: chips and "+n" in the cells, a
// cell's day card with its rows, Close and the tick; Current month offered only off this month; the
// tab's keys (C, T, Shift+M); the add field's quick add; the mute button following the reminders. Every
// title is invented. tools/test.sh runs it with TZ=Europe/Stockholm.
TestCase {
    id: tc

    readonly property double fixtureNow: 1.79292e+12

    function at(day, hour, minute) {
        return new Date(2026, 9, day, hour, minute).getTime();
    }

    function row(id, title, from, to, fields) {
        return Object.assign({
            "id": id,
            "rev": 1,
            "event": id.split(":")[0],
            "source": "local",
            "title": title,
            "start_at": from,
            "end_at": to,
            "all_day": false,
            "done_at": null,
            "repeats": false,
            "reminder": false,
            "reminded": false,
            "feed": null
        }, fields ?? {});
    }

    // Mon 26/10: a planning hour and a later review; Wed 28/10: one row.
    function monthRows() {
        return [row("1:0", "Invented planning", at(26, 9, 0), at(26, 10, 0)), row("2:0", "Invented review", at(26, 15, 0), at(26, 16, 0)), row("3:0", "Invented dentist", at(28, 14, 0), at(28, 15, 0))];
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.up = true;
        Axon.now = fixtureNow;
        Axon.calls = [];
        Calendar.undoOffer = null;
        Popups.open("top_menu");
        Axon.serve("calendar");
        Axon.serve("config");
    }

    function cleanup() {
        Popups.close(Popups.current);
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    function typeName(object) {
        return String(object).split("_QML")[0].split("(")[0];
    }

    function named(item, name) {
        const found = descendants(item).find(child => {
            return child.objectName === name;
        });
        verify(found !== undefined, "no item named " + name);
        return found;
    }

    function calls(method) {
        return Axon.calls.filter(call => {
            return call.method === method;
        });
    }

    // Answers every open calendar.list call with the rows inside its range.
    function answerMonth(rows) {
        wait(0);
        for (const call of calls("calendar.list")) {
            if (call.answered)
                continue;

            call.answered = true;
            const items = rows.filter(entry => {
                return entry.start_at < call.args.to && entry.end_at > call.args.from;
            });
            call.done({
                "ok": true,
                "result": {
                    "rev": 1,
                    "total": items.length,
                    "offset": call.args.offset,
                    "next": null,
                    "items": items
                }
            });
        }
        wait(0);
    }

    function make(rows) {
        const tab = createTemporaryObject(tabComponent, tc);
        verify(tab !== null);
        answerMonth(rows ?? []);
        waitForItemPolished(tab);
        return tab;
    }

    function cell(tab, day) {
        const index = tab.gridDays.indexOf(day);
        verify(index >= 0, day + " is not on the grid");
        return tab.monthView.cells.itemAt(index);
    }

    function cardRows(tab) {
        return descendants(tab.dayPopover.contentItem).filter(child => {
            return typeName(child) === "DayRow" && child.visible;
        });
    }

    function test_cellsShowTheFirstChipAndHowManyMore() {
        const tab = make(monthRows());
        const grid = tab.monthView;
        verify(grid.chips, "a chip fits: cell " + grid.cellHeight + ", number " + grid.numberHeight + ", chip " + grid.chipHeight + ", grid " + grid.height);
        const monday = cell(tab, "2026-10-26");
        compare(monday.chip.item.row.title, "Invented planning");
        compare(monday.corner.text, "+1");
        const wednesday = cell(tab, "2026-10-28");
        compare(wednesday.chip.item.row.title, "Invented dentist");
        compare(wednesday.corner.visible, false);
        compare(cell(tab, "2026-10-27").chip.item, null);
        // A day with rows moves its number to the top left for the chip; an empty one keeps it centred.
        compare(monday.number.x, 8);
        const tuesday = cell(tab, "2026-10-27");
        compare(tuesday.number.x, (tuesday.width - tuesday.number.width) / 2);
        compare(tuesday.number.y, (tuesday.height - tuesday.number.height) / 2);
        compare(cell(tab, "2026-10-25").isToday, true);
    }

    // A cell opens its day's card inside the tab with the day's rows; Close gives focus back to the grid;
    // the tick of my own row sets it done.
    function test_cellOpensItsDayCard() {
        const tab = make(monthRows());
        mouseClick(cell(tab, "2026-10-26"));
        const card = tab.dayPopover;
        tryVerify(() => {
            return card.opened;
        });
        compare(card.heading, "Mon, 26/10");
        compare(cardRows(tab).map(entry => {
            return entry.row.title;
        }), ["Invented planning", "Invented review"]);
        verify(card.x >= 0 && card.x + card.width <= tab.width + 0.5, "across " + card.x + " + " + card.width);
        mouseClick(cardRows(tab)[0].tickButton);
        compare(calls("calendar.set_done").map(call => {
            return call.args;
        }), [
            {
                "id": "1:0",
                "done": true
            }
        ]);
        mouseClick(card.closeButton);
        tryVerify(() => {
            return !card.visible;
        });
        verify(tab.monthView.grid.activeFocus, "Close gives focus back to the grid");
    }

    // Current month is quiet on this month and offered in cyan on another; it brings today's month back.
    function test_currentMonthIsOfferedOnlyOffThisMonth() {
        const tab = make(monthRows());
        const today = named(tab, "todayButton");
        compare(tab.onCurrentMonth, true);
        compare(today.look.tone, "quiet");
        tab.page(1);
        answerMonth([]);
        tryCompare(tab, "shownDay", "2026-11-01");
        compare(today.look.tone, "cy");
        mouseClick(today);
        tryCompare(tab, "month", "");
        compare(tab.onCurrentMonth, true);
    }

    function test_tabKeys() {
        const tab = make(monthRows());
        tab.forceActiveFocus();
        keyClick(Qt.Key_M, Qt.ShiftModifier);
        compare(calls("calendar.set_muted").map(call => {
            return call.args.muted;
        }), [true]);
        keyClick(Qt.Key_C);
        const field = descendants(tab).find(child => {
            return typeName(child) === "Field";
        });
        verify(field.activeFocus, "C focuses the add field");
        tab.page(-1);
        answerMonth([]);
        tab.forceActiveFocus();
        keyClick(Qt.Key_T);
        tryCompare(tab, "month", "");
        verify(tab.monthView.grid.activeFocus, "T puts focus on the grid");
    }

    function test_addFieldQuickAdds() {
        const tab = make(monthRows());
        const field = descendants(tab).find(child => {
            return typeName(child) === "Field";
        });
        field.forceActiveFocus();
        field.text = "tomorrow 14:00 Invented call";
        keyClick(Qt.Key_Return);
        compare(calls("calendar.quick_add").map(call => {
            return call.args.text;
        }), ["tomorrow 14:00 Invented call"]);
        mouseClick(named(tab, "addButton"));
        compare(calls("calendar.quick_add").length, 1, "a second add waits for the first");
    }

    function test_muteButtonFollowsTheReminders() {
        const tab = make(monthRows());
        const mute = named(tab, "muteButton");
        compare(mute.symbol, "notifications");
        const data = Axon.fixture("calendar");
        data.reminders.muted = true;
        Axon.serve("calendar", {
            "data": data
        });
        tryCompare(mute, "symbol", "notifications_off");
        compare(mute.Accessible.name, "Unmute all reminders");
        mouseClick(mute);
        compare(calls("calendar.set_muted").map(call => {
            return call.args.muted;
        }), [false]);
    }

    name: "CyberpunkCalendar"
    visible: true
    when: windowShown
    width: 860
    height: 520

    Component {
        id: tabComponent

        CalendarPage {
            width: 828
            height: 399
            showing: true
        }
    }
}
