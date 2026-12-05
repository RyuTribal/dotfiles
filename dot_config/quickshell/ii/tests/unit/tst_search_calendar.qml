import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs
import qs.modules.overview
import qs.services

// The overview search's calendar rows: the real SearchWidget and SearchItem over the real Calendar
// singleton, fed `calendar` frames and calendar.list pages through the stand-in Backend
// (backend_tests.sh, clipboard_root). `@` lists the engine's matches, `/todo` adds through quick_add,
// and a refusal shows when the overview next opens. Every title is invented. Run it through
// backend_tests.sh.
TestCase {
    id: tc
    name: "SearchCalendar"
    visible: true
    when: windowShown
    width: 800
    height: 1000

    Component {
        id: searchComponent
        SearchWidget {
            width: 700
            height: 900
        }
    }

    function at(day, hour, minute) {
        return new Date(2026, 11, day, hour, minute).getTime();
    }

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = at(3, 14, 20);
        Calendar.lastRefusal = null;
        Calendar.matchQuery = "";
        GlobalStates.overviewOpen = true;
        GlobalStates.calendarOpen = false;
        Calendar.topic._apply(Frames.frame("ok", Frames.data({})));
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children ?? [])
            found = found.concat([child], descendants(child));
        return found;
    }

    function rowsOf(widget) {
        return descendants(widget).filter(child => child.itemExecute !== undefined && child.entry !== undefined && child.visible).sort((a, b) => a.y - b.y);
    }

    function shownTexts(widget) {
        return descendants(widget).filter(child => typeof child.text === "string" && child.visible).map(child => child.text);
    }

    function calls(method) {
        return Backend.calls.filter(call => call.method === method);
    }

    function open() {
        const widget = createTemporaryObject(searchComponent, tc);
        verify(widget !== null);
        return widget;
    }

    function todo(widget, text) {
        widget.setSearchingText("/todo " + text);
        tryVerify(() => rowsOf(widget).some(row => row.itemType === "Action"));
        rowsOf(widget).find(row => row.itemType === "Action").clicked();
    }

    function answerMatches(call, items) {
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

    function match(id, title, startAt, allDay) {
        return Object.assign(Frames.row({
            id: id,
            title: title,
            start_at: startAt,
            end_at: startAt === null ? null : startAt + 3600000,
            all_day: allDay ?? false
        }), {
            location: ""
        });
    }

    function test_todoActionCallsQuickAddWithTheText() {
        const widget = open();
        todo(widget, "tomorrow 14:00 Invented dentist");
        compare(calls("calendar.quick_add").map(call => call.args), [
            {
                text: "tomorrow 14:00 Invented dentist"
            }
        ]);
        compare(GlobalStates.overviewOpen, false);
    }

    function test_todoRefusalShownOnTheNextOpenWithin60s() {
        let widget = open();
        todo(widget, "friday 25:00 Invented garage");
        const add = calls("calendar.quick_add")[0];
        widget.destroy();
        wait(0);
        add.done({
            ok: false,
            error: {
                code: "invalid_args",
                message: "25:00 is not a time"
            }
        });
        GlobalStates.overviewOpen = true;
        widget = open();
        const shownLine = "Calendar could not do that: 25:00 is not a time";
        verify(shownTexts(widget).indexOf(shownLine) >= 0, JSON.stringify(shownTexts(widget)));
        Backend.now += 59000;
        verify(shownTexts(widget).indexOf(shownLine) >= 0);
        Backend.now += 1000;
        verify(shownTexts(widget).indexOf(shownLine) < 0, JSON.stringify(shownTexts(widget)));
    }

    function test_atPrefixListsMatchesClampedTo200() {
        const widget = open();
        widget.setSearchingText("@" + "y".repeat(250));
        tryVerify(() => calls("calendar.list").length === 1);
        const call = calls("calendar.list")[0];
        compare(call.args.collection, "matches");
        compare(call.args.query, "y".repeat(200));
        compare(Calendar.matchQuery, "y".repeat(200));
        answerMatches(call, [match("5:0", "Invented dentist", at(4, 14, 0)), match("6:0", "Invented passport", null)]);
        tryVerify(() => rowsOf(widget).length === 2);
        compare(rowsOf(widget).map(row => [row.itemName, row.itemType]), [["Invented dentist", "Fri, 04/12 14:00"], ["Invented passport", "Undated"]]);
        widget.setSearchingText("plain");
        compare(Calendar.matchQuery, "");
    }

    function test_atSearchNeverShowsAnotherQuerysMatches() {
        const widget = open();
        widget.setSearchingText("@dentist");
        tryVerify(() => calls("calendar.list").length === 1);
        answerMatches(calls("calendar.list")[0], [match("5:0", "Invented dentist", at(4, 14, 0))]);
        tryVerify(() => rowsOf(widget).length === 1);

        widget.setSearchingText("@passport");
        tryVerify(() => calls("calendar.list").length === 2);
        compare(rowsOf(widget).map(row => row.itemName), [], "the old query's match is gone at once");
        answerMatches(calls("calendar.list")[1], [match("6:0", "Invented passport", null)]);
        tryVerify(() => rowsOf(widget).length === 1);
        compare(rowsOf(widget)[0].itemName, "Invented passport");

        GlobalStates.overviewOpen = false;
        compare(Calendar.matchQuery, "");
        GlobalStates.overviewOpen = true;
        tryVerify(() => calls("calendar.list").length === 3);
        compare(rowsOf(widget).map(row => row.itemName), [], "nothing from before the search closed");
        answerMatches(calls("calendar.list")[2], [match("6:0", "Invented passport", null)]);
        tryVerify(() => rowsOf(widget).length === 1);
    }

    function test_choosingAMatchOpensTheWindowOnItsDay() {
        const widget = open();
        widget.setSearchingText("@invented");
        tryVerify(() => calls("calendar.list").length === 1);
        answerMatches(calls("calendar.list")[0], [match("5:0", "Invented dentist", at(4, 14, 0)), match("7:0", "Invented holiday", at(9, 0, 0), true)]);
        tryVerify(() => rowsOf(widget).length === 2);
        const holiday = rowsOf(widget)[1];
        compare(holiday.itemName, "Invented holiday");
        holiday.clicked();
        compare(GlobalStates.calendarOpen, true);
        compare(GlobalStates.overviewOpen, false);
        compare(Calendar.requestedDay, "2026-12-09");
        compare(Calendar.requestedHour, -1);
        compare(Backend.calls.filter(call => call.method !== "calendar.list"), []);

        GlobalStates.overviewOpen = true;
        const again = open();
        again.setSearchingText("@dentist");
        tryVerify(() => calls("calendar.list").length === 2);
        answerMatches(calls("calendar.list")[1], [match("5:0", "Invented dentist", at(4, 14, 0))]);
        tryVerify(() => rowsOf(again).length === 1);
        rowsOf(again)[0].clicked();
        compare(Calendar.requestedDay, "2026-12-04");
        compare(Calendar.requestedHour, 14);
    }
}
