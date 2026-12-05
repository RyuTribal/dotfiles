import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs
import qs.modules.topMenu.calendar
import qs.services

// The top menu's Calendar tab: the real CalendarList over the real Calendar singleton, fed `calendar`
// frames through the stand-in Backend (backend_tests.sh, calendar_root). Calls are answered by hand
// from Backend.calls; time is Backend.now, which each test sets. Every title is invented. Run it
// through backend_tests.sh.
TestCase {
    id: tc
    name: "CalendarTab"
    visible: true
    when: windowShown
    width: 520
    height: 640

    // 600 tall: in this suite the head's buttons are wider than live and wrap under the heading at 480 px,
    // and the busy day's four rows still get their room.
    Component {
        id: listComponent
        CalendarList {
            width: 480
            height: 600
        }
    }

    // The tab as the top menu draws it beside the weather pane (Task 7's case harness: 413 by 456).
    Component {
        id: menuListComponent
        CalendarList {
            width: 413
            height: 456
        }
    }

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

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = at(14, 20);
        Calendar.lastRefusal = null;
        Calendar.undoOffer = null;
        GlobalStates.topMenuOpen = true;
        GlobalStates.calendarOpen = false;
        feed("ok", {});
    }

    function feed(status, overrides, error) {
        Calendar.topic._apply(Frames.frame(status, Frames.data(overrides), error));
    }

    function busyDay() {
        return {
            today: [timed("1:0", "Invented standup", at(9, 0), at(9, 30)), timed("2:0", "Invented lunch", at(12, 0), at(13, 0)), timed("3:0", "Invented review", at(15, 0), at(16, 0), {
                    reminder: true
                }), timed("4:0", "Invented gym", at(18, 0), at(19, 0))],
            undated_head: {
                open: 2,
                first: [
                    {
                        id: "8:0",
                        rev: 1,
                        event: "8",
                        title: "Invented car service"
                    },
                    {
                        id: "9:0",
                        rev: 1,
                        event: "9",
                        title: "Invented passport"
                    }
                ]
            }
        };
    }

    property double configRev: 0

    function make() {
        const list = createTemporaryObject(listComponent, tc);
        verify(list !== null);
        wait(0);
        return list;
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    function shown(item) {
        for (let at = item; at; at = at.parent) {
            if (!at.visible)
                return false;
        }
        return true;
    }

    function typeName(object) {
        return String(object).split("_QML")[0].split("(")[0];
    }

    function shownTexts(list) {
        return descendants(list).filter(child => typeof child.text === "string" && child.text !== "" && shown(child)).map(child => child.text);
    }

    function hasText(list, text) {
        return shownTexts(list).indexOf(text) >= 0;
    }

    function button(list, name) {
        const found = descendants(list).filter(child => typeof child.clicked === "function" && child.Accessible.name === name && shown(child));
        compare(found.length, 1, "one shown button named " + name + ": " + JSON.stringify(shownTexts(list)));
        return found[0];
    }

    function rowsShown(list) {
        return descendants(list).filter(child => typeName(child) === "CalendarRow" && shown(child)).sort((a, b) => a.mapToItem(list, 0, 0).y - b.mapToItem(list, 0, 0).y);
    }

    function titleOf(rowItem) {
        return rowItem.row.title;
    }

    function addField(list) {
        const found = descendants(list).filter(child => typeName(child) === "MaterialTextField");
        compare(found.length, 1);
        return found[0];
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

    function test_nextUpCardThenTodayAndUndatedSegments() {
        feed("ok", busyDay());
        const list = make();
        const card = descendants(list).find(child => typeName(child) === "NextUpCard");
        verify(card !== undefined && shown(card));
        compare(card.row.id, "3:0");
        const today = button(list, "Today 4");
        const undated = button(list, "Undated 2");
        verify(card.mapToItem(list, 0, 0).y + card.height <= today.mapToItem(list, 0, 0).y, "the card is above the list");
        compare(today.toggled, true);
        compare(rowsShown(list).map(titleOf), ["Invented standup", "Invented lunch", "Invented review", "Invented gym"]);
        verify(rowsShown(list)[0].mapToItem(list, 0, 0).y > today.mapToItem(list, 0, 0).y);
        mouseClick(undated);
        compare(rowsShown(list).map(titleOf), ["Invented car service", "Invented passport"]);
        compare(undated.toggled, true);
    }

    function test_rowsThatDoNotFitFoldIntoMoreToday() {
        const rows = [];
        for (let index = 0; index < 20; index += 1)
            rows.push(timed((10 + index) + ":0", "Invented later " + index, at(15, index), at(15, index + 1)));
        feed("ok", {
            today: [timed("1:0", "Invented standup", at(9, 0), at(9, 30))].concat(rows),
            today_more: 3
        });
        const list = make();
        tryVerify(() => rowsShown(list).length > 0);
        const shownRows = rowsShown(list).map(titleOf);
        verify(shownRows.length < 20, JSON.stringify(shownRows));
        compare(shownRows[0], "Invented later 0");
        verify(hasText(list, (20 - shownRows.length + 3) + " more today"), JSON.stringify(shownTexts(list)));
        verify(hasText(list, "1 earlier today"), JSON.stringify(shownTexts(list)));
        const opens = descendants(list).filter(child => typeof child.clicked === "function" && child.Accessible.name === "Open calendar" && shown(child));
        compare(opens.length, 2, "the head's and the fold's");
        mouseClick(opens[1]);
        compare(GlobalStates.calendarOpen, true);
    }

    function test_addFieldPreviewComesFromParse() {
        const list = make();
        const field = addField(list);
        typeText(field, "fri 14:00 Dentist");
        const parses = calls("calendar.parse");
        compare(parses.length, "fri 14:00 Dentist".length);
        compare(parses.map(call => call.args.text)[3], "fri ");
        compare(parses[parses.length - 1].args, {
            text: "fri 14:00 Dentist"
        });
        answer(parses[parses.length - 1], {
            title: "Invented dentist",
            date: "2026-12-04",
            time: "14:00",
            spans: [[0, 9]]
        });
        verify(hasText(list, "Invented dentist, Fri, 04/12 at 14:00. Reminder 10 min before."), JSON.stringify(shownTexts(list)));
        answer(parses[2], {
            title: "fr",
            date: null,
            time: null,
            spans: []
        });
        verify(hasText(list, "Invented dentist, Fri, 04/12 at 14:00. Reminder 10 min before."), "a stale reply leaves the preview");
        keyClick(Qt.Key_Backspace);
        const last = calls("calendar.parse").pop();
        compare(last.args.text, "fri 14:00 Dentis");
        answer(last, {
            title: "Invented undated",
            date: null,
            time: null,
            spans: []
        });
        verify(hasText(list, "Undated item. No reminder until it has a day."), JSON.stringify(shownTexts(list)));
        compare(Backend.calls.filter(call => call.method !== "calendar.parse"), []);
    }

    function test_removeReminderAddsWithEmptyReminders() {
        const list = make();
        const field = addField(list);
        typeText(field, "fri Dentist");
        answer(calls("calendar.parse").pop(), {
            title: "Invented dentist",
            date: "2026-12-04",
            time: null,
            spans: [[0, 3]]
        });
        verify(hasText(list, "Invented dentist, Fri, 04/12, all day."), JSON.stringify(shownTexts(list)));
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
        verify(hasText(list, "Invented dentist, Fri, 04/12, all day. Reminder at 09:00 on the day."), JSON.stringify(shownTexts(list)));
        mouseClick(button(list, "Remove reminder"));
        verify(hasText(list, "Invented dentist, Fri, 04/12, all day. No reminder."), JSON.stringify(shownTexts(list)));
        verify(button(list, "Add reminder") !== null);
        field.forceActiveFocus();
        keyClick(Qt.Key_Return);
        compare(calls("calendar.quick_add").map(call => call.args), [
            {
                text: "fri Dentist",
                reminders: []
            }
        ]);
        mouseClick(button(list, "Add item"));
        compare(calls("calendar.quick_add").length, 1, "nothing more is sent while the add is in flight");
    }

    function test_refusedAddKeepsTheTextAndLeavesNothingBusy() {
        const list = make();
        const field = addField(list);
        typeText(field, "fri 27:00 Garage");
        mouseClick(button(list, "Add item"));
        const add = calls("calendar.quick_add")[0];
        compare(add.args, {
            text: "fri 27:00 Garage"
        });
        add.done({
            ok: false,
            error: {
                code: "invalid_args",
                message: "27:00 is not a time"
            }
        });
        compare(field.text, "fri 27:00 Garage");
        verify(hasText(list, "Could not add that: 27:00 is not a time. Your text is still in the field."), JSON.stringify(shownTexts(list)));
        mouseClick(button(list, "Add item"));
        compare(calls("calendar.quick_add").length, 2, "a second add is sent: nothing stays busy");
    }

    function test_addedLineOffersShowInCalendar() {
        const list = make();
        const field = addField(list);
        typeText(field, "fri 14:00 Dentist");
        answer(calls("calendar.parse").pop(), {
            title: "Invented dentist",
            date: "2026-12-04",
            time: "14:00",
            spans: [[0, 9]]
        });
        keyClick(Qt.Key_Return);
        const add = calls("calendar.quick_add")[0];
        compare(add.args, {
            text: "fri 14:00 Dentist"
        });
        answer(add, {
            id: "12:0"
        });
        compare(field.text, "");
        verify(hasText(list, "Added Invented dentist, Fri 04/12 14:00."), JSON.stringify(shownTexts(list)));
        mouseClick(button(list, "Show in calendar"));
        compare(Calendar.requestedDay, "2026-12-04");
        compare(Calendar.requestedHour, 14);
        compare(GlobalStates.calendarOpen, true);
        compare(GlobalStates.topMenuOpen, false);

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
        verify(hasText(list, "Added \"Invented passport\" to Undated."), JSON.stringify(shownTexts(list)));
        compare(descendants(list).filter(child => child.Accessible.name === "Show in calendar" && shown(child)).length, 0);
    }

    function test_emptyCardButtonIsTypeAnItem() {
        const list = make();
        const field = addField(list);
        verify(hasText(list, "Nothing planned. Add an event or an item below and it shows here."), JSON.stringify(shownTexts(list)));
        verify(!field.activeFocus);
        mouseClick(button(list, "Type an item"));
        verify(field.activeFocus);
        compare(descendants(list).filter(child => typeName(child) === "SelectionGroupButton" && shown(child)).length, 0);
    }

    function test_mutedCardLines() {
        const data = busyDay();
        data.today[2].reminded = true;
        feed("ok", data);
        const list = make();
        verify(button(list, "Snooze 10 min") !== null);
        verify(button(list, "Mute all reminders") !== null);
        data.reminders = {
            muted: true,
            default_min: 10
        };
        feed("ok", data);
        verify(hasText(list, "All reminders are muted. Snooze 10 min is off."), JSON.stringify(shownTexts(list)));
        compare(descendants(list).filter(child => child.Accessible.name === "Snooze 10 min" && shown(child)).length, 0);
        verify(hasText(list, "All reminders are muted."));
        const unmute = descendants(list).filter(child => typeof child.clicked === "function" && child.Accessible.name === "Unmute all reminders" && shown(child));
        compare(unmute.length, 2, "the head button and the status line's");
        mouseClick(unmute[1]);
        compare(calls("calendar.set_muted").map(call => call.args), [
            {
                muted: false
            }
        ]);
    }

    function test_feedStatusLines() {
        feed("ok", {
            today: [timed("1:0", "Invented match", at(18, 0), at(20, 0), {
                    source: "feed",
                    feed: "club"
                })],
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
                }), Frames.feed({
                    id: "home",
                    label: "Invented home",
                    slot: 2
                })]
        });
        const list = make();
        verify(hasText(list, "Invented club is offline. Showing its events as of 11:40."), JSON.stringify(shownTexts(list)));
        verify(hasText(list, "Invented work: the server answered 404. Showing its events as of 09:10."), JSON.stringify(shownTexts(list)));
        compare(shownTexts(list).filter(text => text.indexOf("Invented home") >= 0), []);
        mouseClick(button(list, "Check now"));
        compare(calls("calendar.refresh").map(call => call.args), [
            {
                feed: "club"
            }
        ]);
    }

    function test_statusLineWhenAxonIsDownKeepsTheLastData() {
        feed("ok", busyDay());
        const list = make();
        Backend.up = false;
        verify(hasText(list, "Calendar is not running. Showing what it last sent."), JSON.stringify(shownTexts(list)));
        compare(rowsShown(list).length, 4);
        Backend.up = true;
    }

    function test_tabKeys() {
        const data = busyDay();
        data.today[2].reminded = true;
        data.today[3].source = "feed";
        data.today[3].feed = "work";
        data.feeds = [Frames.feed({
                id: "work",
                label: "Invented work"
            })];
        feed("ok", data);
        const list = make();
        const field = addField(list);

        button(list, "Mute all reminders").forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Tab);
        compare(list.Window.activeFocusItem.Accessible.name, "Open calendar");
        keyClick(Qt.Key_Tab);
        compare(list.Window.activeFocusItem.Accessible.name, "Snooze 10 min");
        let names = [];
        for (let step = 0; step < 14 && !field.activeFocus; step += 1) {
            keyClick(Qt.Key_Tab);
            names.push(list.Window.activeFocusItem.Accessible.name);
        }
        verify(field.activeFocus, JSON.stringify(names));
        verify(names.indexOf("Invented standup") < names.indexOf("Invented review"), JSON.stringify(names));

        const rows = rowsShown(list);
        const title = rowItem => list._focusablePartsOf(rowItem).pop();
        title(rows[0]).forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Down);
        verify(title(rows[1]).activeFocus);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Up);
        verify(title(rows[1]).activeFocus);

        Backend.calls = [];
        keyClick(Qt.Key_Space);
        list._focusablePartsOf(rows[2])[0].forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_X);
        compare(calls("calendar.set_done").map(call => call.args), [
            {
                id: "2:0",
                done: true
            },
            {
                id: "3:0",
                done: true
            }
        ]);

        const feedTitle = title(rows[3]);
        feedTitle.forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_X);
        verify(hasText(list, "Invented work events are read-only. Change them where they come from."), JSON.stringify(shownTexts(list)));
        verify(feedTitle.activeFocus);
        compare(calls("calendar.set_done").length, 2);
        keyClick(Qt.Key_Shift);
        verify(!hasText(list, "Invented work events are read-only. Change them where they come from."));
        keyClick(Qt.Key_Space);
        verify(hasText(list, "Invented work events are read-only. Change them where they come from."));
        Backend.now += 5000;
        verify(!hasText(list, "Invented work events are read-only. Change them where they come from."), "gone after 5 s");

        title(rows[2]).forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_Return);
        compare(GlobalStates.calendarOpen, true);
        compare(Calendar.requestedDay, "2026-12-03");
        compare(Calendar.requestedHour, 15);
        GlobalStates.calendarOpen = false;

        title(rows[0]).forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_C);
        verify(field.activeFocus);
        compare(field.text, "");
        title(rows[0]).forceActiveFocus(Qt.TabFocusReason);
        keyClick(Qt.Key_M, Qt.ShiftModifier);
        compare(calls("calendar.set_muted").map(call => call.args), [
            {
                muted: true
            }
        ]);

        typeText(field, "Invented item");
        keyClick(Qt.Key_Return);
        compare(calls("calendar.quick_add").map(call => call.args.text), ["Invented item"]);
        const counter = Qt.createQmlObject("import QtQuick; Item { property int seen: 0; Keys.onEscapePressed: seen += 1 }", tc);
        list.parent = counter;
        field.forceActiveFocus();
        typeText(field, "more");
        keyClick(Qt.Key_Escape);
        compare(field.text, "");
        compare(counter.seen, 0, "the first Esc only clears the field");
        keyClick(Qt.Key_Escape);
        compare(counter.seen, 1, "the second Esc reaches the top menu");
        list.parent = tc;
        counter.destroy();
    }

    // Cutover 16 Task 6 round 3: the tab defects of Task 7's step 3 crops.

    function test_headingIsNeverCutWhenMuted() {
        feed("ok", {
            reminders: {
                muted: true,
                default_min: 10
            }
        });
        const list = createTemporaryObject(menuListComponent, tc);
        wait(0);
        const heading = descendants(list).find(child => child.text === "Calendar" && child.Accessible.role === Accessible.Heading);
        verify(heading.contentWidth <= heading.width + 0.5, "the heading draws " + heading.contentWidth + " in " + heading.width);
        for (const name of ["Unmute all reminders", "Open calendar"]) {
            const found = descendants(list).filter(child => typeof child.clicked === "function" && child.Accessible.name === name && shown(child));
            const head = found.find(each => each.parent === heading.parent);
            verify(head !== undefined, name);
            const right = head.mapToItem(list, head.width, 0).x;
            verify(right <= list.width + 0.5, name + " ends at " + right + " in " + list.width);
        }
    }

    function test_noRowFitsSoEveryRowIsBehindTheMoreLine() {
        Backend.now = at(16, 50);
        feed("ok", {
            today: [timed("9:0", "Invented nightly", at(2, 30), at(3, 0), {
                    source: "feed",
                    feed: "club"
                }), Frames.row({
                    id: "2:0",
                    title: "Invented all day",
                    all_day: true,
                    start_at: at(0, 0),
                    end_at: at(0, 0, 1)
                }), timed("1:0", "Invented one", at(17, 0), at(18, 0))],
            upcoming: [timed("1:0", "Invented one", at(17, 0), at(18, 0))],
            feeds: [Frames.feed({
                    id: "club",
                    label: "Invented club",
                    status: "error",
                    fetched_at: at(16, 45),
                    error: {
                        code: "fetch_failed",
                        message: "the server answered 404: the address may have been reset"
                    }
                })]
        });
        const list = createTemporaryObject(menuListComponent, tc);
        wait(100);
        compare(rowsShown(list).length, 0, "the feed's line leaves no room for a row");
        verify(hasText(list, "3 more today"), JSON.stringify(shownTexts(list)));
        compare(shownTexts(list).filter(text => text.indexOf("earlier today") >= 0), []);
    }
}
