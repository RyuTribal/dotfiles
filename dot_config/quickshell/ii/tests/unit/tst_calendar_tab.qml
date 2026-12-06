import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs
import qs.modules.common
import qs.modules.topMenu
import qs.services

// The top menu's Calendar tab (mockup B): the real CalendarTab over the real Calendar singleton, fed
// `calendar` frames through the stand-in Backend (backend_tests.sh, calendar_root), its month answered
// by hand from Backend.calls. Today is Thu 03/12/2026, 14:20; December 2026 starts on a Tuesday, so its
// grid starts on Mon 30/11. Every title is invented. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "CalendarTab"
    visible: true
    when: windowShown
    width: 860
    height: 520

    // The size the top menu gives a tab (830 by 416, the SwipeView page the nested-Hyprland crops measured).
    Component {
        id: tabComponent
        CalendarTab {
            width: 830
            height: 416
            shown: true
        }
    }

    // The top menu around the real tab, with stand-ins for the other tabs and the strip.
    Component {
        id: menuComponent
        TopMenuContent {
            scopeRoot: null
        }
    }

    // The live Appearance.qml's families and sizes, so the head and the grid fit as they do on screen
    // (Rubik and Material Symbols Rounded are the shell's own fonts, installed with it).
    readonly property var defaultFont: ({
            family: {
                main: "Rubik",
                title: "Rubik",
                iconMaterial: "Material Symbols Rounded",
                iconNerd: "sans-serif",
                monospace: "monospace",
                reading: "Rubik",
                expressive: "Rubik"
            },
            pixelSize: {
                smallest: 10,
                smaller: 12,
                small: 15,
                normal: 16,
                large: 17,
                larger: 19,
                huge: 22,
                hugeass: 23
            }
        })
    readonly property var fakeFont: Appearance.font
    property double configRev: 0

    function at(hour, minute, days) {
        return new Date(2026, 11, 3 + (days ?? 0), hour, minute).getTime();
    }

    function timed(id, title, from, to, fields) {
        return Frames.row(Object.assign({
            id: id,
            title: title,
            start_at: from,
            end_at: to
        }, fields ?? {}));
    }

    function allDay(id, title, days, fields) {
        return Frames.row(Object.assign({
            id: id,
            title: title,
            all_day: true,
            start_at: at(0, 0, days),
            end_at: at(0, 0, days + 1)
        }, fields ?? {}));
    }

    // Thu 03/12: an all-day offsite, the standup and the review; Fri 04/12: one row.
    function monthRows() {
        return [timed("1:0", "Invented standup", at(10, 0), at(10, 15)), allDay("2:0", "Invented offsite", 0), timed("3:0", "Invented review", at(15, 0), at(16, 0), {
                reminder: true
            }), timed("4:0", "Invented car service", at(9, 0, 1), at(9, 30, 1))];
    }

    function largeFont() {
        return {
            family: tc.defaultFont.family,
            pixelSize: new Proxy({}, {
                get: () => 30
            })
        };
    }

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = at(14, 20);
        Calendar.lastRefusal = null;
        Calendar.undoOffer = null;
        GlobalStates.topMenuOpen = true;
        GlobalStates.calendarOpen = false;
        Appearance.font = tc.defaultFont;
        feed("ok", {});
    }

    function cleanup() {
        Appearance.font = tc.fakeFont;
        tokens(0, 0, 0, 0);
    }

    // Gives the fake Appearance's tokens their durations: the three spatial ones and every other
    // animation token (elementMoveFast's effects duration and the rest).
    function tokens(fast, standard, slow, others) {
        Appearance.animationCurves.expressiveFastSpatialDuration = fast;
        Appearance.animationCurves.expressiveDefaultSpatialDuration = standard;
        Appearance.animationCurves.expressiveSlowSpatialDuration = slow;
        Appearance.animationCurves.expressiveEffectsDuration = others;
        Appearance.motion.duration = others;
    }

    function feed(status, overrides, error) {
        Calendar.topic._apply(Frames.frame(status, overrides === null ? null : Frames.data(overrides), error));
    }

    // Answers every open calendar.list call for the tab's month with the rows inside its range.
    function answerMonth(rows) {
        wait(0);
        for (const call of calls("calendar.list")) {
            if (call.answered)
                continue;
            call.answered = true;
            const items = rows.filter(row => row.start_at < call.args.to && row.end_at > call.args.from);
            call.done({
                ok: true,
                result: {
                    rev: 1,
                    total: items.length,
                    offset: call.args.offset,
                    next: null,
                    items: items
                }
            });
        }
        wait(0);
    }

    // The tab before any month's rows have come.
    function unanswered() {
        const tab = createTemporaryObject(tabComponent, tc);
        verify(tab !== null);
        waitForItemPolished(tab);
        return tab;
    }

    function make(rows) {
        const tab = createTemporaryObject(tabComponent, tc);
        verify(tab !== null);
        answerMonth(rows ?? []);
        waitForItemPolished(tab);
        return tab;
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    // Visible and on screen: inside every clipping item above it, as a month page beside the shown one
    // is not.
    function shown(item) {
        for (let at = item; at; at = at.parent) {
            if (!at.visible)
                return false;
            if (at !== item && at.clip) {
                const box = item.mapToItem(at, 0, 0, item.width, item.height);
                if (box.x >= at.width || box.x + box.width <= 0 || box.y >= at.height || box.y + box.height <= 0)
                    return false;
            }
        }
        return true;
    }

    function typeName(object) {
        return String(object).split("_QML")[0].split("(")[0];
    }

    function shownTexts(item) {
        return descendants(item).filter(child => typeof child.text === "string" && child.text !== "" && shown(child)).map(child => child.text);
    }

    function hasText(item, text) {
        return shownTexts(item).indexOf(text) >= 0;
    }

    function button(item, name) {
        const found = descendants(item).filter(child => typeof child.clicked === "function" && child.Accessible.name === name && shown(child));
        compare(found.length, 1, "one shown button named " + name + ": " + JSON.stringify(shownTexts(item)));
        // A button that just appeared is placed by its layouts' next polish; click it where it will be.
        for (let at = found[0].parent; at && at !== item.parent; at = at.parent)
            waitForItemPolished(at);
        return found[0];
    }

    function named(item, name) {
        const found = descendants(item).find(child => child.objectName === name);
        verify(found !== undefined, "no item named " + name);
        return found;
    }

    function addField(tab) {
        const found = descendants(tab).filter(child => typeName(child) === "MaterialTextField");
        compare(found.length, 1);
        return found[0];
    }

    function cell(tab, day) {
        const index = tab.gridDays.indexOf(day);
        verify(index >= 0, day + " is not on the grid");
        return tab.monthView.cells.itemAt(index);
    }

    function chipsShown(tab) {
        return descendants(tab.monthView).filter(child => typeName(child) === "EventChip" && shown(child));
    }

    function popoverRows(tab) {
        return descendants(tab.dayPopover.contentItem).filter(child => typeName(child) === "CalendarRow" && shown(child));
    }

    function insidePopover(tab, item) {
        for (let at = item; at; at = at.parent) {
            if (at === tab.dayPopover.contentItem)
                return true;
        }
        return false;
    }

    function calls(method) {
        return Backend.calls.filter(call => call.method === method);
    }

    function answer(call, result) {
        call.done({
            ok: true,
            result: result
        });
    }

    function typeText(field, text) {
        field.forceActiveFocus();
        for (const character of text)
            keyClick(character);
    }

    // The month grid (layout.md "cal-b" Fit): six weeks of seven days from the Monday on or before the
    // 1st, asked of the engine as that range.
    function test_monthGridIs42CellsFromTheMondayOnOrBeforeThe1st() {
        const tab = make();
        compare(tab.monthView.cells.count, 42);
        compare(tab.monthView.cells.itemAt(0).modelData, "2026-11-30");
        compare(tab.monthView.cells.itemAt(1).modelData, "2026-12-01");
        compare(tab.monthView.cells.itemAt(41).modelData, "2027-01-10");
        verify(hasText(tab, "December 2026"), JSON.stringify(shownTexts(tab)));
        const asked = calls("calendar.list").find(call => call.args.from === new Date(2026, 10, 30).getTime()).args;
        compare(asked.collection, "occurrences");
        compare(asked.from, new Date(2026, 10, 30).getTime());
        compare(asked.to, new Date(2027, 0, 11).getTime());
        const first = tab.monthView.cells.itemAt(0);
        const second = tab.monthView.cells.itemAt(7);
        verify(Math.abs(second.y - first.y - first.height) < 0.5, "a week is a row");
        verify(Math.abs(tab.monthView.cells.itemAt(6).x + first.width - tab.monthView.width) < 0.5, "Sunday ends the row");
        // February 2027 starts on a Monday: no day of January leads its grid.
        mouseClick(button(tab, "Next month"));
        mouseClick(button(tab, "Next month"));
        verify(hasText(tab, "February 2027"), JSON.stringify(shownTexts(tab)));
        compare(tab.monthView.cells.itemAt(0).modelData, "2027-02-01");
        compare(tab.monthView.cells.count, 42);
    }

    // Each cell shows its number, its first row as a chip (all-day rows first) and "{n} more".
    function test_cellShowsTheFirstChipAndHowManyMore() {
        const tab = make(monthRows());
        verify(tab.monthView.chips, "a chip fits the default text size");
        const thursday = cell(tab, "2026-12-03");
        compare(thursday.chip.item.row.title, "Invented offsite");
        compare(thursday.corner.text, "2 more");
        compare(thursday.corner.visible, true);
        const friday = cell(tab, "2026-12-04");
        compare(friday.chip.item.row.title, "Invented car service");
        compare(friday.corner.visible, false);
        compare(cell(tab, "2026-12-05").chip.item, null);
        compare(chipsShown(tab).map(chip => chip.row.title), ["Invented offsite", "Invented car service"]);
        for (const chip of chipsShown(tab)) {
            const holder = chip.parent.parent;
            const box = chip.mapToItem(holder, 0, 0, chip.width, chip.height);
            verify(box.y + box.height <= holder.height + 0.5, chip.row.title + " ends past its cell");
            compare(chip.button.focusPolicy, Qt.NoFocus);
        }
    }

    // A cell opens its day in a popover inside the tab: the day's rows, Close and Show in calendar.
    // Focus goes into it, and Close, Esc or a click outside return it to the grid.
    function test_cellOpensItsDayInAPopoverAndFocusComesBack() {
        const tab = make(monthRows());
        mouseClick(cell(tab, "2026-12-03"));
        const popover = tab.dayPopover;
        tryVerify(() => popover.opened);
        compare(popover.heading, "Today, Thu, 03/12");
        compare(popoverRows(tab).map(row => row.row.title), ["Invented offsite", "Invented standup", "Invented review"]);
        verify(insidePopover(tab, tab.Window.activeFocusItem), "focus is in the popover: " + tab.Window.activeFocusItem);
        compare(tab.Window.activeFocusItem.visualFocus, false, "a click shows no focus ring");
        verify(popover.x >= 0 && popover.x + popover.width <= tab.width + 0.5, "across " + popover.x + " + " + popover.width);
        verify(popover.y >= 0 && popover.y + popover.height <= tab.height + 0.5, "down " + popover.y + " + " + popover.height);

        mouseClick(popover.closeButton);
        tryVerify(() => !popover.visible);
        verify(tab.monthView.grid.activeFocus, "Close gives focus back to the grid");

        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Return);
        tryVerify(() => popover.opened);
        compare(popover.day, "2026-12-04");
        compare(popover.heading, "Fri, 04/12");
        verify(insidePopover(tab, tab.Window.activeFocusItem), "focus is in the popover: " + tab.Window.activeFocusItem);
        compare(tab.Window.activeFocusItem.visualFocus, true, "the keyboard's open shows the focus ring");
        keyClick(Qt.Key_Escape);
        tryVerify(() => !popover.visible);
        verify(tab.monthView.grid.activeFocus, "Esc gives focus back to the grid");

        mouseClick(cell(tab, "2026-12-05"));
        tryVerify(() => popover.opened);
        verify(hasText(popover.contentItem, "Nothing planned on Sat, 05/12."), JSON.stringify(shownTexts(popover.contentItem)));
        mouseClick(tab, 5, tab.height - 5);
        tryVerify(() => !popover.visible);
        verify(tab.monthView.grid.activeFocus, "a click outside gives focus back to the grid");

        mouseClick(cell(tab, "2026-12-04"));
        tryVerify(() => popover.opened);
        mouseClick(button(popover.contentItem, "Show in calendar"));
        compare(Calendar.requestedDay, "2026-12-04");
        compare(Calendar.requestedHour, -1);
        compare(GlobalStates.calendarOpen, true);
        compare(GlobalStates.topMenuOpen, false);
    }

    // The popover opens to the right of an early-week cell, to the left of a late-week one, and over a
    // midweek one where neither side has its width, always inside the tab.
    function test_popoverOpensBesideItsCell() {
        const rows = monthRows();
        for (let hour = 11; hour < 19; hour += 1)
            rows.push(timed((20 + hour) + ":0", "Invented slot " + hour, at(hour, 30), at(hour, 45)));
        const tab = make(rows);
        const popover = tab.dayPopover;
        const tuesday = cell(tab, "2026-12-01");
        mouseClick(tuesday);
        tryVerify(() => popover.opened);
        verify(popover.x >= tuesday.mapToItem(tab, 0, 0).x + tuesday.width, "right of Tuesday: " + popover.x);
        popover.close();
        tryVerify(() => !popover.visible);
        const sunday = cell(tab, "2026-12-06");
        mouseClick(sunday);
        tryVerify(() => popover.opened);
        verify(popover.x + popover.width <= sunday.mapToItem(tab, 0, 0).x + 0.5, "left of Sunday: " + popover.x);
        popover.close();
        tryVerify(() => !popover.visible);
        const thursday = cell(tab, "2026-12-03");
        mouseClick(thursday);
        tryVerify(() => popover.opened);
        compare(popover.x, tab.width - popover.width);
        compare(popoverRows(tab).length, 11);
        // Eleven rows are taller than the tab: the popover takes the tab's height and scrolls them.
        tryCompare(popover, "height", tab.height);
        verify(popover.y >= 0 && popover.y + popover.height <= tab.height + 0.5, "down " + popover.y + " + " + popover.height);
    }

    // Large text in the fixed frame: when the number and a chip no longer both fit a cell, each cell
    // counts its events instead (mockup B at 150%), and the grid still ends inside the tab.
    function test_largeTextCountsEventsInPlaceOfChips() {
        Appearance.font = largeFont();
        const tab = make(monthRows());
        compare(tab.monthView.chips, false);
        compare(chipsShown(tab).length, 0);
        compare(cell(tab, "2026-12-03").corner.text, "3 events");
        compare(cell(tab, "2026-12-04").corner.text, "1 event");
        compare(cell(tab, "2026-12-05").corner.visible, false);
        compare(tab.width, 830);
        compare(tab.height, 416);
        const last = tab.monthView.cells.itemAt(41);
        verify(last.mapToItem(tab, 0, last.height).y <= tab.height + 0.5, "the sixth week ends inside the tab");
        mouseClick(cell(tab, "2026-12-03"));
        tryVerify(() => tab.dayPopover.opened);
        compare(popoverRows(tab).length, 3, "the popover still holds the titles");
    }

    // The Next up line (copy.md cal-b): "{title}, {time} to {time}," and the countdown; Snooze only on a
    // reminded row and never while muted; a later day's next event in one sentence.
    function test_nextUpLine() {
        const rows = monthRows();
        feed("ok", {
            today: [rows[1], rows[0], rows[2]]
        });
        const tab = make(rows);
        compare(named(tab, "nextLine").visible, true);
        compare(named(tab, "nextText").text, "Invented review, 15:00 to 16:00,");
        compare(named(tab, "countdown").text, "in 40 min");
        compare(descendants(tab).filter(child => child.Accessible.name === "Snooze 10 min" && shown(child)).length, 0);
        compare(named(tab, "nextLine").Accessible.name, "Next up Invented review, 15:00 to 16:00, in 40 min");

        rows[2] = Object.assign({}, rows[2], {
            rev: 2,
            reminded: true
        });
        feed("ok", {
            today: [rows[1], rows[0], rows[2]]
        });
        mouseClick(button(tab, "Snooze 10 min"));
        compare(calls("calendar.snooze").map(call => call.args), [
            {
                id: "3:0",
                minutes: 10
            }
        ]);
        feed("ok", {
            today: [rows[1], rows[0], rows[2]],
            reminders: {
                muted: true,
                default_min: 10
            }
        });
        compare(descendants(tab).filter(child => child.Accessible.name === "Snooze 10 min" && shown(child)).length, 0);
        verify(shownTexts(named(tab, "nextLine")).includes("All reminders are muted."), JSON.stringify(shownTexts(named(tab, "nextLine"))));

        feed("ok", {
            today: [rows[1], rows[0]],
            upcoming: [rows[3]]
        });
        compare(named(tab, "nextText").text, "Nothing more today. Next is Invented car service, Fri, 04/12 at 09:00.");
        compare(named(tab, "countdown").visible, false);
    }

    function test_emptyMonthSaysSoInTheHead() {
        const tab = make([]);
        compare(named(tab, "nextLine").visible, true);
        compare(named(tab, "nextText").text, "Nothing planned this month. Add an event below and it shows on its day.");
        compare(chipsShown(tab).length, 0);
    }

    // One line at the default text size; at large text the Next up line takes its own line and the head
    // wraps, never past the tab's edge.
    function test_headKeepsOneLineThenWraps() {
        const rows = monthRows();
        feed("ok", {
            today: [rows[1], rows[0], rows[2]]
        });
        const tab = make(rows);
        const heading = descendants(tab).find(child => child.text === "December 2026");
        const line = named(tab, "nextLine");
        verify(Math.abs(line.mapToItem(tab, 0, 0).y - heading.mapToItem(tab, 0, 0).y) < 1, "the Next up line is on the heading's line");
        Appearance.font = largeFont();
        waitForItemPolished(tab);
        tryVerify(() => line.mapToItem(tab, 0, 0).y > heading.mapToItem(tab, 0, 0).y + 1);
        for (const name of ["Previous month", "Next month", "Today", "Mute all reminders", "Open calendar"]) {
            const control = button(tab, name);
            verify(control.mapToItem(tab, control.width, 0).x <= tab.width + 0.5, name + " ends past the tab");
        }
    }

    function test_pagingAndToday() {
        const tab = make(monthRows());
        mouseClick(button(tab, "Next month"));
        verify(hasText(tab, "January 2027"), JSON.stringify(shownTexts(tab)));
        compare(Calendar.tabRanges[tab.monthView.shownPage].from, new Date(2026, 11, 28).getTime());
        mouseClick(button(tab, "Previous month"));
        mouseClick(button(tab, "Previous month"));
        verify(hasText(tab, "November 2026"), JSON.stringify(shownTexts(tab)));
        mouseClick(button(tab, "Today"));
        verify(hasText(tab, "December 2026"), JSON.stringify(shownTexts(tab)));
        compare(tab.monthView.activeIndex, tab.gridDays.indexOf("2026-12-03"));
        mouseClick(button(tab, "Next month"));
        tab.monthView.grid.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_T);
        verify(hasText(tab, "December 2026"), "t goes to today");
        GlobalStates.topMenuOpen = false;
        mouseClick(button(tab, "Next month"));
        GlobalStates.topMenuOpen = true;
        verify(hasText(tab, "December 2026"), "the menu opens on today's month");
    }

    // The first day of each month grid asked of the engine, in the order asked.
    function askedFrom() {
        return calls("calendar.list").map(call => new Date(call.args.from).toDateString());
    }

    // The tab's month and the months either side are asked only while it shows, once each: a turn asks
    // only for the month that comes next to the new one. The window's range is never moved by them.
    function test_monthIsAskedOnlyWhileShown() {
        const tab = make(monthRows());
        const grid = (year, month, day) => new Date(year, month, day).toDateString();
        compare(askedFrom().sort(), [grid(2026, 9, 26), grid(2026, 10, 30), grid(2026, 11, 28)].sort(), "November, December and January");
        liveMotion(tab);
        mouseClick(button(tab, "Next month"));
        frames(() => offset(liveCell(tab, "2027-01-12"), tab));
        wait(0);
        compare(askedFrom().slice(3), [grid(2027, 1, 1)], "the turn to January asks only for February");
        Calendar.windowPageRanges = [null, null, null];
        tab.shown = false;
        compare(Calendar.tabRanges, [null, null, null]);
        compare(Calendar.tabMonths.filter(list => list.active).length, 0);
        compare(Calendar.windowPageRanges, [null, null, null], "the window's ranges stay their own");
        tab.shown = true;
        compare(Calendar.tabRanges.filter(range => range !== null).length, 3);
        compare(Calendar.windowPageRanges, [null, null, null]);
    }

    function test_addFieldPreviewComesFromParse() {
        const tab = make();
        const field = addField(tab);
        typeText(field, "fri 14:00 Dentist");
        const parses = calls("calendar.parse");
        compare(parses.length, "fri 14:00 Dentist".length);
        compare(parses[parses.length - 1].args, {
            text: "fri 14:00 Dentist"
        });
        answer(parses[parses.length - 1], {
            title: "Invented dentist",
            date: "2026-12-04",
            time: "14:00",
            spans: [[0, 9]]
        });
        verify(hasText(tab, "Invented dentist, Fri, 04/12 at 14:00. Reminder 10 min before."), JSON.stringify(shownTexts(tab)));
        answer(parses[2], {
            title: "fr",
            date: null,
            time: null,
            spans: []
        });
        verify(hasText(tab, "Invented dentist, Fri, 04/12 at 14:00. Reminder 10 min before."), "a stale reply leaves the preview");
        keyClick(Qt.Key_Backspace);
        answer(calls("calendar.parse").pop(), {
            title: "Invented undated",
            date: null,
            time: null,
            spans: []
        });
        verify(hasText(tab, "Undated item. No reminder until it has a day."), JSON.stringify(shownTexts(tab)));
        compare(Backend.calls.filter(call => call.method !== "calendar.parse" && call.method !== "calendar.list"), []);
    }

    function test_hintSaysUndatedIsInTheWindow() {
        const tab = make();
        compare(named(tab, "addLine").text, "Type a day and time first to give it a date, for example \"tomorrow 14:00 Dentist\". Without a day it waits in Undated, in the calendar window.");
    }

    function test_removeReminderAddsWithEmptyReminders() {
        const tab = make();
        const field = addField(tab);
        typeText(field, "fri Dentist");
        answer(calls("calendar.parse").pop(), {
            title: "Invented dentist",
            date: "2026-12-04",
            time: null,
            spans: [[0, 3]]
        });
        verify(hasText(tab, "Invented dentist, Fri, 04/12, all day."), JSON.stringify(shownTexts(tab)));
        configRev += 1;
        AxonConfig.topic._apply({
            t: "snapshot",
            topic: "config",
            rev: configRev,
            status: "ok",
            source: "live",
            observed_at: 0,
            error: null,
            data: {
                values: {
                    calendar: {
                        all_day_reminder_time: "09:00"
                    }
                },
                issues: []
            }
        });
        verify(hasText(tab, "Invented dentist, Fri, 04/12, all day. Reminder at 09:00 on the day."), JSON.stringify(shownTexts(tab)));
        mouseClick(button(tab, "Remove reminder"));
        verify(hasText(tab, "Invented dentist, Fri, 04/12, all day. No reminder."), JSON.stringify(shownTexts(tab)));
        verify(button(tab, "Add reminder") !== null);
        field.forceActiveFocus();
        keyClick(Qt.Key_Return);
        compare(calls("calendar.quick_add").map(call => call.args), [
            {
                text: "fri Dentist",
                reminders: []
            }
        ]);
        mouseClick(button(tab, "Add item"));
        compare(calls("calendar.quick_add").length, 1, "nothing more is sent while the add is in flight");
    }

    function test_refusedAddKeepsTheTextAndLeavesNothingBusy() {
        const tab = make();
        const field = addField(tab);
        typeText(field, "fri 27:00 Garage");
        mouseClick(button(tab, "Add item"));
        const add = calls("calendar.quick_add")[0];
        add.done({
            ok: false,
            error: {
                code: "invalid_args",
                message: "27:00 is not a time"
            }
        });
        compare(field.text, "fri 27:00 Garage");
        verify(hasText(tab, "Could not add that: 27:00 is not a time. Your text is still in the field."), JSON.stringify(shownTexts(tab)));
        mouseClick(button(tab, "Add item"));
        compare(calls("calendar.quick_add").length, 2, "a second add is sent: nothing stays busy");
    }

    // A dated add offers Show in calendar; an undated one says it went to Undated and offers Open
    // calendar, whose Undated panel holds it (copy.md cal-b "Added, undated").
    function test_addedLines() {
        const tab = make();
        const field = addField(tab);
        typeText(field, "fri 14:00 Dentist");
        answer(calls("calendar.parse").pop(), {
            title: "Invented dentist",
            date: "2026-12-04",
            time: "14:00",
            spans: [[0, 9]]
        });
        keyClick(Qt.Key_Return);
        answer(calls("calendar.quick_add")[0], {
            id: "12:0"
        });
        compare(field.text, "");
        verify(hasText(tab, "Added Invented dentist, Fri 04/12 14:00."), JSON.stringify(shownTexts(tab)));
        compare(button(tab, "Show in calendar").visible, true);

        typeText(field, "Invented passport");
        answer(calls("calendar.parse").pop(), {
            title: "Invented passport",
            date: null,
            time: null,
            spans: []
        });
        keyClick(Qt.Key_Return);
        answer(calls("calendar.quick_add")[1], {
            id: "13:0"
        });
        compare(named(tab, "addLine").text, "Added \"Invented passport\" to Undated.");
        compare(descendants(tab).filter(child => child.Accessible.name === "Show in calendar" && shown(child)).length, 0);
        const opens = descendants(tab).filter(child => typeof child.clicked === "function" && child.Accessible.name === "Open calendar" && shown(child));
        compare(opens.length, 2, "the head's and the added line's");
        // The added line's button just appeared: its layouts place it at their next polish.
        for (let at = opens[1].parent; at && at !== tab.parent; at = at.parent)
            waitForItemPolished(at);
        mouseClick(opens[1]);
        compare(Calendar.requestedDay, "");
        compare(GlobalStates.calendarOpen, true);
        compare(GlobalStates.topMenuOpen, false);
    }

    function test_mutedStatusLineAndIconButton() {
        feed("ok", {
            reminders: {
                muted: true,
                default_min: 10
            }
        });
        const tab = make();
        verify(hasText(tab, "All reminders are muted."), JSON.stringify(shownTexts(tab)));
        const unmute = descendants(tab).filter(child => typeof child.clicked === "function" && child.Accessible.name === "Unmute all reminders" && shown(child));
        compare(unmute.length, 2, "the head's icon button and the status line's");
        compare(unmute[0].contentItem.text, "notifications_off");
        mouseClick(unmute[1]);
        compare(calls("calendar.set_muted").map(call => call.args), [
            {
                muted: false
            }
        ]);
    }

    function test_feedStatusLines() {
        feed("ok", {
            feeds: [Frames.feed({
                    id: "club",
                    label: "Invented club",
                    status: "offline",
                    fetched_at: at(11, 40)
                }), Frames.feed({
                    id: "work",
                    label: "Invented work",
                    slot: 1,
                    status: "error",
                    fetched_at: at(9, 10),
                    error: {
                        code: "fetch_failed",
                        message: "the server answered 404"
                    }
                })]
        });
        const tab = make();
        verify(hasText(tab, "Invented club is offline. Showing its events as of 11:40."), JSON.stringify(shownTexts(tab)));
        verify(hasText(tab, "Invented work: the server answered 404. Showing its events as of 09:10."), JSON.stringify(shownTexts(tab)));
        mouseClick(button(tab, "Check now"));
        compare(calls("calendar.refresh").map(call => call.args), [
            {
                feed: "club"
            }
        ]);
    }

    function test_axonDownKeepsTheMonth() {
        const tab = make(monthRows());
        Backend.up = false;
        verify(hasText(tab, "Calendar is not running. Showing what it last sent."), JSON.stringify(shownTexts(tab)));
        compare(chipsShown(tab).length, 2);
        Backend.up = true;
    }

    function test_offShowsOnlyTheHeadAndItsLine() {
        feed("unconfigured", null, {
            code: "disabled",
            message: "calendar is off"
        });
        const tab = make();
        verify(hasText(tab, "Calendar is off. Turn it on in the axon settings."), JSON.stringify(shownTexts(tab)));
        compare(tab.monthView.visible, false);
        compare(addField(tab).visible, false);
    }

    // Keys (structure keyboard.tab): c to the add field, Shift+M mutes, x on a feed row in the popover
    // says it is read-only and keeps focus, Enter on a row opens it in the window.
    function test_tabKeys() {
        const rows = monthRows();
        rows[0].source = "feed";
        rows[0].feed = "work";
        feed("ok", {
            feeds: [Frames.feed({
                    id: "work",
                    label: "Invented work"
                })]
        });
        const tab = make(rows);
        const field = addField(tab);
        tab.monthView.grid.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_C);
        verify(field.activeFocus);
        compare(field.text, "");
        tab.monthView.grid.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_M, Qt.ShiftModifier);
        compare(calls("calendar.set_muted").map(call => call.args), [
            {
                muted: true
            }
        ]);

        mouseClick(cell(tab, "2026-12-03"));
        tryVerify(() => tab.dayPopover.opened);
        const standup = popoverRows(tab).find(row => row.row.title === "Invented standup");
        standup.titleButton.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_X);
        verify(hasText(tab, "Invented work events are read-only. Change them where they come from."), JSON.stringify(shownTexts(tab)));
        verify(standup.titleButton.activeFocus);
        compare(calls("calendar.set_done").length, 0);
        const review = popoverRows(tab).find(row => row.row.title === "Invented review");
        review.titleButton.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(Calendar.requestedDay, "2026-12-03");
        compare(Calendar.requestedHour, 15);
        compare(GlobalStates.calendarOpen, true);
    }

    // Motion: the fake Appearance's animations take 0 ms; these tests give every token a second, so a
    // sample taken soon after the start lands mid-motion and the end state is waited for.
    function slowMotion(tab) {
        tab.reducedMotion = false;
        tokens(1000, 1000, 1000, 1000);
    }

    // The live Appearance's durations: fast, default and slow spatial 350, 500 and 650, the effects
    // token and every other one 200.
    function liveMotion(tab) {
        tab.reducedMotion = false;
        tokens(350, 500, 650, 200);
    }

    // The named animation under `item`, read while it runs: its duration is what the motion takes.
    function animation(item, name) {
        const found = findChild(item, name);
        verify(found !== null, "no animation named " + name);
        return found;
    }

    // Region-sized moves take the spatial durations (Appearance.qml's animationCurves), not the 200 ms
    // effects token: the Next up line and the chips fade over the fast one; the popover grows over the
    // default one and fades in over the fast one, and leaves over the fast one; opening the tab fades and
    // rises it over the fast one and pops today's number over the fast one. A page turn is the top menu's
    // tab switch (test_monthTurnMovesAsTheTabSwitch).
    function test_motionTakesTheSpatialDurations() {
        const rows = monthRows();
        feed("ok", {
            today: [rows[1], rows[0], rows[2]]
        });
        const tab = make(rows);
        liveMotion(tab);
        const curves = Appearance.animationCurves;
        const grid = tab.monthView;

        mouseClick(cell(tab, "2026-12-01"));
        const popover = tab.dayPopover;
        wait(50);
        verify(popover.scale < 1, "the popover is growing: " + popover.scale);
        compare(animation(popover, "growScale").duration, curves.expressiveDefaultSpatialDuration);
        compare(animation(popover, "growFade").duration, curves.expressiveFastSpatialDuration);
        tryVerify(() => popover.opened, 3000);
        keyClick(Qt.Key_Escape);
        wait(50);
        verify(popover.visible && popover.opacity < 1, "the popover is leaving: " + popover.opacity);
        compare(animation(popover, "shrinkScale").duration, curves.expressiveFastSpatialDuration);
        compare(animation(popover, "shrinkFade").duration, curves.expressiveFastSpatialDuration);
        tryVerify(() => !popover.visible, 3000);

        tab.shown = false;
        tab.shown = true;
        verify(animation(tab, "entrance").running, "the tab comes in");
        compare(animation(animation(tab, "entrance"), "fade").duration, curves.expressiveFastSpatialDuration);
        compare(animation(animation(tab, "entrance"), "rise").duration, curves.expressiveFastSpatialDuration);
        verify(animation(grid, "todayPop").running, "today pops");
        compare(animation(grid, "todayPop").duration, curves.expressiveFastSpatialDuration);
        tryVerify(() => !animation(tab, "entrance").running && !animation(grid, "todayPop").running, 3000);

        feed("ok", {
            today: [rows[1], rows[0]],
            upcoming: [rows[3]]
        });
        verify(animation(tab, "nextFade").running, "the Next up line fades in its new event");
        compare(animation(animation(tab, "nextFade"), "fade").duration, curves.expressiveFastSpatialDuration);
        tryVerify(() => !animation(tab, "nextFade").running, 3000);
    }

    // A chip that arrives with its month fades in over the fast spatial duration.
    function test_chipFadeTakesTheFastSpatialDuration() {
        const tab = unanswered();
        liveMotion(tab);
        mouseClick(button(tab, "Next month"));
        frames(() => offset(liveCell(tab, "2027-01-12"), tab));
        answerMonth([timed("9:0", "Invented launch", new Date(2027, 0, 12, 9, 0).getTime(), new Date(2027, 0, 12, 10, 0).getTime())]);
        const fade = animation(liveCell(tab, "2027-01-12"), "chipFade");
        verify(fade.running, "the chip fades in");
        compare(fade.duration, Appearance.animationCurves.expressiveFastSpatialDuration);
    }

    // Lays out every item under `item`: a layout places its children at its own polish, not at once.
    function laidOut(item) {
        const all = [item];
        for (let at = 0; at < all.length; at++) {
            waitForItemPolished(all[at]);
            for (const child of all[at].children)
                all.push(child);
        }
    }

    // Google Calendar's head: Today, the arrows, then the title. Today, the arrows and everything after
    // the title stand where they are for every month of a year, the shortest name (May) and the longest
    // (September) among them.
    function test_headControlsStandStillForEveryMonth() {
        const rows = monthRows();
        feed("ok", {
            today: [rows[1], rows[0], rows[2]]
        });
        const tab = make(rows);
        const names = ["Today", "Previous month", "Next month", "Mute all reminders", "Open calendar"];
        const heading = descendants(tab).find(child => child.text === "December 2026");
        const placeOf = () => names.map(name => button(tab, name).mapToItem(tab, 0, 0)).concat([named(tab, "nextLine").mapToItem(tab, 0, 0)]).map(point => Math.round(point.x * 100) / 100 + "," + Math.round(point.y * 100) / 100);
        mouseClick(button(tab, "Next month"));
        compare(heading.text, "January 2027");
        laidOut(tab);
        const january = JSON.stringify(placeOf());
        for (let month = 1; month < 12; month++) {
            mouseClick(button(tab, "Next month"));
            laidOut(tab);
            compare(JSON.stringify(placeOf()), january, heading.text);
        }
        compare(heading.text, "December 2027");
        verify(button(tab, "Next month").mapToItem(tab, 0, 0).x < heading.mapToItem(tab, 0, 0).x, "the arrows lead the title");
        verify(button(tab, "Today").mapToItem(tab, 0, 0).x < button(tab, "Previous month").mapToItem(tab, 0, 0).x, "Today leads the arrows");
    }

    function restX(item, within) {
        return item.mapToItem(within, 0, 0).x;
    }

    // The cell of `day` on the page that shows the month.
    function liveCell(tab, day) {
        return tab.monthView.cells.itemAt(tab.gridDays.indexOf(day));
    }

    // Where a cell of the month stands from its place in its page: 0 at rest.
    function offset(cell, tab) {
        return restX(cell, tab.monthView) - cell.x;
    }

    // Samples `read` once a frame from now until it holds for ten frames (three seconds at most).
    function frames(read) {
        const samples = [read()];
        for (let still = 0, count = 0; still < 10 && count < 180; count++) {
            wait(16);
            samples.push(read());
            still = JSON.stringify(samples[samples.length - 1]) === JSON.stringify(samples[samples.length - 2]) ? still + 1 : 0;
        }
        return samples;
    }

    // The month turn is the top menu's tab switch: started together, the month's page and the tab's page
    // both move through the middle and take as long, on the same
    // page move read from both views as they run. The month starts at most two frames later: its slide
    // waits for the frame with the turn's changes to be on screen (PeriodPager).
    function test_monthTurnMovesAsTheTabSwitch() {
        const menu = createTemporaryObject(menuComponent, tc);
        verify(menu !== null);
        menu.selectedTab = 1;
        const tab = descendants(menu).find(child => child.monthView !== undefined && child.goToday !== undefined);
        verify(tab !== undefined, "the Calendar tab is in the menu");
        answerMonth(monthRows());
        const tabAt = () => tab.mapToItem(menu, 0, 0).x;
        frames(tabAt);
        liveMotion(tab);

        const tabFrom = tabAt();
        mouseClick(button(tab, "Next month"));
        menu.selectedTab = 2;
        const entering = liveCell(tab, "2027-01-12");
        const monthFrom = offset(entering, tab);
        const samples = frames(() => [tabAt(), offset(entering, tab), Date.now()]);
        const [tabTo, monthTo] = samples[samples.length - 1];
        verify(tabTo < tabFrom - 1, "the tab strip moved to Weather: " + tabFrom + " to " + tabTo);
        compare(monthTo, 0, "January is at rest");
        const moving = shares => shares.slice(shares.findIndex(share => share > 0));
        const tabShares = moving(samples.map(([tabX]) => (tabX - tabFrom) / (tabTo - tabFrom)));
        const monthShares = moving(samples.map(([, monthX]) => (monthX - monthFrom) / (monthTo - monthFrom)));
        const late = samples.findIndex(([, monthX]) => monthX !== monthFrom) - samples.findIndex(([tabX]) => tabX !== tabFrom);
        verify(late >= 0 && late <= 2, "the month starts at most two frames after the tab: " + late);
        verify(tabShares.some(share => share > 0.2 && share < 0.8), "a frame in the middle of the switch: " + JSON.stringify(tabShares));
        verify(monthShares.some(share => share > 0.2 && share < 0.8), "a frame in the middle of the turn: " + JSON.stringify(monthShares));
        // How long each takes, from its last sample at rest to its first sample at its end: the same within
        // three frames, each end of each measured to the sample a frame falls on.
        const took = (moved, landed) => samples[samples.findIndex(landed)][2] - samples[samples.findIndex(moved) - 1][2];
        const tabTook = took(([tabX]) => tabX !== tabFrom, ([tabX]) => Math.abs(tabX - tabTo) < 0.5);
        const monthTook = took(([, monthX]) => monthX !== monthFrom, ([, monthX]) => Math.abs(monthX - monthTo) < 0.5);
        verify(Math.abs(monthTook - tabTook) <= 50, "as long: the tab " + tabTook + " ms, the month " + monthTook + " ms");
        // The move itself, read from both views as they run: the style's page move, the same in both.
        const views = [(descendants(menu).find(child => child.contentModel !== undefined && child.pageDelegate === undefined)).contentItem, (descendants(tab.monthView).find(child => child.pageDelegate !== undefined)).contentItem];
        for (const name of ["highlightMoveDuration", "highlightMoveVelocity", "highlightRangeMode", "snapMode", "orientation", "boundsBehavior"])
            compare(views[1][name], views[0][name], name);
    }

    // Next brings the next month in a full page from the right while the month left behind leaves a full
    // page to the left, the two a page apart on every frame; Previous travels back from the left.
    function test_nextAndPreviousTurnAFullPage() {
        const tab = make(monthRows());
        liveMotion(tab);
        const width = tab.monthView.width;
        const left = liveCell(tab, "2026-12-15");
        compare(offset(left, tab), 0);
        mouseClick(button(tab, "Next month"));
        const entering = liveCell(tab, "2027-01-12");
        compare(offset(entering, tab), width, "January starts a full page to the right");
        const next = frames(() => [offset(entering, tab), offset(left, tab)]);
        verify(next.some(([at]) => at > 1 && at < width - 1), "January slides in: " + JSON.stringify(next));
        for (const [at, leaving] of next)
            verify(Math.abs(at - leaving - width) < 0.01, "December leaves a page ahead of January: " + at + ", " + leaving);
        compare(next[next.length - 1][0], 0, "January lands in its place");
        compare(next[next.length - 1][1], -width, "December lands a full page to the left");

        mouseClick(button(tab, "Previous month"));
        const back = liveCell(tab, "2026-12-15");
        compare(offset(back, tab), -width, "Previous brings December from a full page to the left");
        const previous = frames(() => offset(back, tab));
        verify(previous.some(at => at < -1 && at > -width + 1), "December slides in: " + JSON.stringify(previous));
        verify(previous.every((at, frame) => frame === 0 || at >= previous[frame - 1]), "December only travels right: " + JSON.stringify(previous));
        compare(previous[previous.length - 1], 0);
    }

    // Today from five months on turns one page back, today's month next to the month shown, never through
    // the months between.
    function test_todayFromFarTurnsOnePage() {
        const tab = make(monthRows());
        tab.reducedMotion = true;
        for (let month = 0; month < 5; month++)
            mouseClick(button(tab, "Next month"));
        verify(hasText(tab, "May 2027"), JSON.stringify(shownTexts(tab)));
        liveMotion(tab);
        const width = tab.monthView.width;
        mouseClick(button(tab, "Today"));
        verify(hasText(tab, "December 2026"), JSON.stringify(shownTexts(tab)));
        const today = liveCell(tab, "2026-12-03");
        compare(offset(today, tab), -width, "December starts one page to the left");
        const samples = frames(() => offset(today, tab));
        verify(samples.every(at => at >= -width - 0.01 && at <= 0.01), "no farther than one page: " + JSON.stringify(samples));
        verify(samples.some(at => at < -1 && at > -width + 1), "December slides in: " + JSON.stringify(samples));
        compare(samples[samples.length - 1], 0);
    }

    // A turn of one month only moves pages: the month turned to is built ahead, so no item is made while
    // the pages slide, Next or Previous.
    function test_aTurnCreatesNoItem() {
        const tab = make(monthRows());
        liveMotion(tab);
        for (const [go, day] of [["Next month", "2027-01-12"], ["Previous month", "2026-12-15"], ["Previous month", "2026-11-17"]]) {
            const before = new Set(descendants(tab.monthView));
            mouseClick(button(tab, go));
            const entering = liveCell(tab, day);
            const made = () => descendants(tab.monthView).filter(item => !before.has(item)).length;
            compare(made(), 0, go + ": items made as the turn starts");
            for (let frame = 0; Math.abs(offset(entering, tab)) > 0.5 && frame < 60; frame++) {
                compare(made(), 0, go + ": items made on frame " + frame);
                wait(16);
            }
            frames(() => offset(entering, tab));
        }
    }

    // A turn moves the pages and fades nothing: no item of the month and not the title is part way
    // transparent on any frame, the chips of November's last days, which hold December's events, included.
    function test_aTurnChangesNoOpacity() {
        const tab = make(monthRows());
        liveMotion(tab);
        const heading = descendants(tab).find(child => child.text === "December 2026");
        const fading = () => [heading].concat(descendants(tab.monthView)).filter(item => shown(item) && item.opacity > 0 && item.opacity < 1).map(item => typeName(item) + " " + item.opacity);
        for (const go of ["Previous month", "Next month", "Next month", "Today"]) {
            mouseClick(button(tab, go));
            const samples = frames(fading);
            for (const [frame, faded] of samples.entries())
                compare(faded.length, 0, go + ", frame " + frame + ": " + JSON.stringify(faded));
            if (go === "Previous month")
                verify(chipsShown(tab).length > 0, "November's grid shows the chips of 03/12 and 04/12");
        }
    }

    // A click lands during the motion: on a cell of the incoming month, and on another day, clear of the
    // popover, while the popover is still on its way out.
    function test_clickDuringMotionActs() {
        const tab = make(monthRows());
        slowMotion(tab);
        const popover = tab.dayPopover;
        const left = liveCell(tab, "2026-12-15");
        mouseClick(button(tab, "Next month"));
        const monday = liveCell(tab, "2027-01-04");
        tryVerify(() => offset(monday, tab) < tab.monthView.width / 2, 3000, "January is half in");
        verify(offset(monday, tab) > 1, "January is still on its way");
        mouseClick(monday);
        tryVerify(() => popover.opened, 3000);
        compare(popover.day, "2027-01-04");
        compare(offset(monday, tab), 0, "the click puts the month at rest under the popover");
        compare(offset(left, tab), -tab.monthView.width, "and December a full page off");
        keyClick(Qt.Key_Escape);
        wait(50);
        verify(popover.visible, "the popover is still leaving");
        mouseClick(liveCell(tab, "2027-01-10"));
        tryVerify(() => popover.opened, 3000);
        compare(popover.day, "2027-01-10");
    }

    // The day popover grows from its cell's side and fades in, focus in it from the first frame; it
    // shrinks and fades out on close and gives focus back to the grid.
    function test_popoverGrowsFromItsCellsSide() {
        const tab = make(monthRows());
        slowMotion(tab);
        const popover = tab.dayPopover;
        mouseClick(cell(tab, "2026-12-01"));
        verify(insidePopover(tab, tab.Window.activeFocusItem), "focus is in the popover as it appears: " + tab.Window.activeFocusItem);
        compare(popover.transformOrigin, Item.Left);
        wait(100);
        verify(popover.scale > 0.919 && popover.scale < 1, "it grows: " + popover.scale);
        verify(popover.opacity > 0 && popover.opacity < 1, "it fades in: " + popover.opacity);
        tryVerify(() => popover.opened, 3000);
        compare(popover.scale, 1);
        compare(popover.opacity, 1);
        keyClick(Qt.Key_Escape);
        wait(100);
        verify(popover.visible && popover.opacity < 1 && popover.scale < 1, "it shrinks and fades out: " + popover.opacity + " " + popover.scale);
        tryVerify(() => !popover.visible, 3000);
        verify(tab.monthView.grid.activeFocus, "Esc gives focus back to the grid");
        mouseClick(cell(tab, "2026-12-06"));
        compare(popover.transformOrigin, Item.Right);
        tryVerify(() => popover.opened, 3000);
    }

    // Coming into view: the tab's content fades and rises into place and today's number pops once.
    function test_tabOpenFadesInAndTodayPops() {
        const tab = make(monthRows());
        slowMotion(tab);
        const content = named(tab, "content");
        const number = cell(tab, "2026-12-03").number;
        compare(content.opacity, 1, "no motion for a tab that was made shown");
        compare(number.scale, 1);
        tab.shown = false;
        tab.shown = true;
        wait(100);
        verify(content.opacity < 1, "the content fades in: " + content.opacity);
        verify(content.mapToItem(tab, 0, 0).y > 0.01, "the content rises: " + content.mapToItem(tab, 0, 0).y);
        verify(number.scale !== 1, "today's number pops: " + number.scale);
        compare(cell(tab, "2026-12-04").number.scale, 1, "only today's number pops");
        tryCompare(content, "opacity", 1, 3000);
        tryVerify(() => Math.abs(content.mapToItem(tab, 0, 0).y) < 0.01, 3000);
        tryCompare(number, "scale", 1, 3000);
    }

    // A month's rows arriving: their chips fade in.
    function test_chipsFadeInWhenTheMonthArrives() {
        const tab = unanswered();
        slowMotion(tab);
        mouseClick(button(tab, "Next month"));
        const chip = liveCell(tab, "2027-01-20").chip;
        wait(50);
        answerMonth([timed("10:0", "Invented workshop", new Date(2027, 0, 20, 9, 0).getTime(), new Date(2027, 0, 20, 10, 0).getTime())]);
        verify(Math.abs(offset(liveCell(tab, "2027-01-20"), tab)) > 1, "the rows came during the slide");
        compare(chip.item, null, "rows that come during the slide wait for the pages to stand");
        tryVerify(() => Math.abs(offset(liveCell(tab, "2027-01-20"), tab)) < 0.01, 3000);
        tryVerify(() => chip.item !== null, 3000, "the chip is there");
        wait(100);
        verify(chip.item.opacity < 1, "the chip fades in: " + chip.item.opacity);
        tryCompare(chip.item, "opacity", 1, 3000);
    }

    // The Next up line fades in a new event; the countdown's tick changes it in place.
    function test_nextUpFadesOnlyWhenItsEventChanges() {
        const rows = monthRows();
        feed("ok", {
            today: [rows[1], rows[0], rows[2]]
        });
        const tab = make(rows);
        slowMotion(tab);
        const content = named(tab, "nextText").parent;
        Backend.now = at(14, 21);
        compare(named(tab, "countdown").text, "in 39 min");
        wait(100);
        compare(content.opacity, 1, "a tick of the countdown does not move");
        feed("ok", {
            today: [rows[1], rows[0]],
            upcoming: [rows[3]]
        });
        compare(named(tab, "nextText").text, "Nothing more today. Next is Invented car service, Fri, 04/12 at 09:00.");
        wait(100);
        verify(content.opacity < 1, "the new event fades in: " + content.opacity);
        tryCompare(content, "opacity", 1, 3000);
    }

    // Reduced motion: every change lands at its end state at once.
    function test_reducedMotionSnaps() {
        const tab = make(monthRows());
        slowMotion(tab);
        tab.reducedMotion = true;
        const grid = tab.monthView;
        const left = cell(tab, "2026-12-15");
        mouseClick(button(tab, "Next month"));
        const entering = liveCell(tab, "2027-01-12");
        compare(restX(entering, grid), entering.x);
        compare(entering.parent.opacity, 1);
        verify(!shown(left) || left.parent === entering.parent, "no page is left behind on screen");
        compare(descendants(tab).find(child => child.text === "January 2027").opacity, 1);
        const still = frames(() => offset(liveCell(tab, "2027-01-12"), tab));
        verify(still.every(at => at === 0), "nothing moves: " + JSON.stringify(still));
        mouseClick(entering);
        verify(tab.dayPopover.visible, "the popover is there at once");
        compare(tab.dayPopover.scale, 1);
        compare(tab.dayPopover.opacity, 1);
        keyClick(Qt.Key_Escape);
        verify(!tab.dayPopover.visible, "and closed at once");
        for (let month = 0; month < 4; month++)
            mouseClick(button(tab, "Next month"));
        mouseClick(button(tab, "Today"));
        compare(offset(liveCell(tab, "2026-12-03"), tab), 0, "Today from May lands at once");
        tab.shown = false;
        tab.shown = true;
        compare(named(tab, "content").opacity, 1);
        compare(Math.abs(named(tab, "content").mapToItem(tab, 0, 0).y), 0);
        compare(liveCell(tab, "2026-12-03").number.scale, 1);
    }
}
