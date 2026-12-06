import "../../services/calendar.js" as CalendarText
import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs
import qs.services
import qs.modules.calendar
import qs.modules.common
import qs.modules.topMenu

// Runs through backend_tests.sh (calendar_root, TZ=Europe/Stockholm); the clock is Thu 03/12/2026 14:20.
TestCase {
    id: tc
    name: "CalendarWindow"
    when: windowShown
    visible: true
    width: 1600
    height: 900

    readonly property string today: "2026-12-03"
    readonly property var fakeFont: Appearance.font
    property int instance: 0

    Component {
        id: windowComponent
        CalendarWindow {}
    }

    // The top menu, its Calendar tab the real one, for its tab switch beside the window's month turn.
    Component {
        id: menuComponent
        Item {
            readonly property alias content: content
            width: 860
            height: 520
            TopMenuContent {
                id: content
                scopeRoot: null
            }
        }
    }

    function at(day, hour, minute) {
        const parts = day.split("-").map(Number);
        return new Date(parts[0], parts[1] - 1, parts[2], hour, minute ?? 0).getTime();
    }

    function event(id, title, day, from, to, fields) {
        return Frames.row(Object.assign({
            id: id,
            title: title,
            start_at: at(day, Math.floor(from), Math.round((from % 1) * 60)),
            end_at: at(day, Math.floor(to), Math.round((to % 1) * 60))
        }, fields ?? {}));
    }

    function allDay(id, title, day, fields) {
        const parts = day.split("-").map(Number);
        return Frames.row(Object.assign({
            id: id,
            title: title,
            all_day: true,
            start_at: at(day, 0),
            end_at: new Date(parts[0], parts[1] - 1, parts[2] + 1).getTime()
        }, fields ?? {}));
    }

    function init() {
        Backend.calls = [];
        Backend.attachments = [];
        Backend.up = true;
        tc.instance += 1;
        Backend.instance = "window-" + tc.instance;
        Backend.now = at(tc.today, 14, 20);
        GlobalStates.topMenuOpen = false;
        GlobalStates.calendarOpen = false;
        GlobalStates.topMenuTab = "";
        Calendar.undoOffer = null;
        Calendar.lastRefusal = null;
    }

    function cleanup() {
        GlobalStates.calendarOpen = false;
        Appearance.font = tc.fakeFont;
    }

    function feedTopic(overrides, status, error) {
        Calendar.topic._apply(Frames.frame(status ?? "ok", Frames.data(overrides), error));
    }

    function callsOf(method) {
        return Backend.calls.filter(call => call.method === method);
    }

    function lastCallOf(method) {
        const calls = callsOf(method);
        return calls[calls.length - 1] ?? null;
    }

    function answerLists(rows, undated) {
        wait(0);
        for (const call of callsOf("calendar.list")) {
            if (call.answered)
                continue;
            call.answered = true;
            let items = [];
            if (call.args.collection === "occurrences")
                items = (rows ?? []).filter(row => row.start_at < call.args.to && row.end_at > call.args.from);
            else if (call.args.collection === "undated")
                items = (undated ?? []).filter(row => (row.done_at !== null) === call.args.done);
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
        settle();
    }

    // A view switched in, or a window just shown, takes its size at Qt's next polish, not at once.
    function settle() {
        wait(50);
    }

    function answer(call, result) {
        call.done({
            ok: true,
            result: result ?? null
        });
    }

    function refuse(call, code, message, reason) {
        call.done({
            ok: false,
            error: {
                code: code,
                message: message,
                details: reason === undefined ? undefined : {
                    reason: reason
                }
            }
        });
    }

    function open(data, rows, undated) {
        feedTopic(data);
        const win = createTemporaryObject(windowComponent, tc);
        GlobalStates.calendarOpen = true;
        answerLists(rows, undated);
        return win;
    }

    function chipOf(view, id) {
        const found = [];
        collect(view, item => item.row !== undefined && item.row !== null && item.row.id === id && item.button !== undefined, found);
        return found.find(item => item.visible) ?? null;
    }

    function rowItemOf(view, id) {
        const found = [];
        collect(view, item => item.row !== undefined && item.row !== null && item.row.id === id && item.titleButton !== undefined, found);
        return found[0] ?? null;
    }

    function collect(item, test, into) {
        if (test(item))
            into.push(item);
        for (const child of item.children)
            collect(child, test, into);
        if (item.contentItem && item.contentItem !== item && !item.children.includes(item.contentItem))
            collect(item.contentItem, test, into);
    }

    // The row lists: every ListView but the views' pages (PeriodPager), which page periods, not rows.
    function listViews(item) {
        const found = [];
        collect(item, each => each.currentIndex !== undefined && each.model !== undefined && each.positionViewAtIndex !== undefined && !(each.parent instanceof PeriodPager), found);
        return found;
    }

    function texts(item) {
        const found = [];
        collect(item, each => each.text !== undefined && each.visible && typeof each.text === "string", found);
        return found.map(each => each.text);
    }

    function ipcOf(win) {
        return win.resources.find(each => each.target === "calendar") ?? win.data.find(each => each.target === "calendar");
    }

    function clickItem(item) {
        mouseClick(item, item.width / 2, item.height / 2);
    }

    function inside(item, ancestor) {
        for (let at = item; at !== null; at = at.parent) {
            if (at === ancestor)
                return true;
        }
        return false;
    }

    function focusItem() {
        return tc.Window.activeFocusItem;
    }

    function test_clockPressTogglesTheWindowNotTheTopMenu() {
        const area = Qt.createQmlObject(clockArea("../../modules/bar/BarContent.qml", "id: rightCenterGroup", "onPressed"), tc, "BarClockArea");
        area.width = 100;
        area.height = 30;
        GlobalStates.topMenuOpen = true;
        mousePress(area, 50, 15);
        mouseRelease(area, 50, 15);
        compare(GlobalStates.calendarOpen, true);
        compare(GlobalStates.topMenuOpen, false);
        compare(GlobalStates.topMenuTab, "");
        mousePress(area, 50, 15);
        mouseRelease(area, 50, 15);
        compare(GlobalStates.calendarOpen, false);
        compare(GlobalStates.topMenuOpen, false);
        area.destroy();
    }

    function test_verticalClockClickTogglesTheWindow() {
        const area = Qt.createQmlObject(clockArea("../../modules/verticalBar/VerticalClockWidget.qml", "id: mouseArea", "onClicked"), tc, "VerticalClockArea");
        area.width = 40;
        area.height = 80;
        GlobalStates.topMenuOpen = true;
        mouseClick(area, 20, 40, Qt.LeftButton);
        compare(GlobalStates.calendarOpen, true);
        compare(GlobalStates.topMenuOpen, false);
        mouseClick(area, 20, 40, Qt.RightButton);
        compare(GlobalStates.calendarOpen, true);
        mouseClick(area, 20, 40, Qt.LeftButton);
        compare(GlobalStates.calendarOpen, false);
        area.destroy();
    }

    function clockArea(file, idLine, handler) {
        const request = new XMLHttpRequest();
        request.open("GET", Qt.resolvedUrl(file), false);
        request.send();
        const lines = request.responseText.split("\n");
        const idAt = lines.findIndex(line => line.trim() === idLine);
        verify(idAt > 0 && lines[idAt - 1].trim() === "MouseArea {", file + " has no MouseArea with " + idLine);
        const indent = lines[idAt - 1].indexOf("MouseArea");
        const end = lines.findIndex((line, index) => index > idAt && line === " ".repeat(indent) + "}");
        const body = lines.slice(idAt, end);
        const start = body.findIndex(line => line.trim().startsWith(handler + ":"));
        verify(start >= 0, file + ": the clock's MouseArea has no " + handler);
        const handlerIndent = body[start].indexOf(handler);
        const stop = body.findIndex((line, index) => index > start && line === " ".repeat(handlerIndent) + "}");
        const buttons = body.filter(line => line.trim().startsWith("acceptedButtons:"));
        return "import QtQuick\nimport qs\nMouseArea {\n" + buttons.join("\n") + "\n" + body.slice(start, stop + 1).join("\n") + "\n}";
    }

    function test_escOutsideClickAndCloseClose() {
        const win = open();
        const body = win.body;
        compare(win.window.visible, true);
        compare(win.window.grab.active, true);
        compare(win.window.grab.windows[0], win.window);
        keyClick(Qt.Key_Escape);
        compare(GlobalStates.calendarOpen, false);
        compare(win.window.grab.active, false);

        GlobalStates.calendarOpen = true;
        compare(win.window.grab.active, true);
        win.window.grab.cleared();
        compare(GlobalStates.calendarOpen, false);

        GlobalStates.calendarOpen = true;
        clickItem(body.closeButton);
        compare(GlobalStates.calendarOpen, false);
        compare(Calendar.windowPageRanges, [null, null, null]);
    }

    function test_ipcOpenAtShowsTheDayAndHour() {
        const win = open();
        GlobalStates.calendarOpen = false;
        const ipc = ipcOf(win);
        GlobalStates.topMenuOpen = true;
        ipc.openAt("2026-12-17", "15");
        compare(GlobalStates.calendarOpen, true);
        compare(GlobalStates.topMenuOpen, false);
        const body = win.body;
        compare(body.view, "week");
        compare(body.weekView.activeDay, "2026-12-17");
        compare(body.weekView.activeHour, 15);
        compare(body.heading.text, "Week 51");
        compare(JSON.stringify(Calendar.windowPageRanges[body.weekView.shownPage]), JSON.stringify(CalendarText.rangeOf("week", "2026-12-17")));
        verify(body.weekView.grid.activeFocus);

        ipc.openAt("2026-02-31", "27");
        compare(body.weekView.activeDay, tc.today);
        compare(body.weekView.activeHour, 14);

        ipc.close();
        compare(GlobalStates.calendarOpen, false);
        ipc.toggle();
        compare(GlobalStates.calendarOpen, true);
        ipc.toggle();
        compare(GlobalStates.calendarOpen, false);
        ipc.open();
        compare(GlobalStates.calendarOpen, true);
    }

    // The view `name` ("week", "month" or "agenda"), its rows answered and at rest, focus in it.
    function viewOf(name, rows) {
        const win = open({}, rows);
        const body = win.body;
        keyClick(({
                week: Qt.Key_W,
                month: Qt.Key_M,
                agenda: Qt.Key_A
            })[name]);
        compare(body.view, name);
        answerLists(rows);
        body.focusView();
        return body;
    }

    // Every item under `item`.
    function all(item) {
        const found = [];
        collect(item, () => true, found);
        return found;
    }

    // The cell of `day` on the Month view's shown page.
    function monthCell(body, day) {
        return body.monthView.monthGrid.cells.itemAt(body.monthView.gridDays.indexOf(day));
    }

    // The shown view's pages (PeriodPager), found by what they are given rather than by their type.
    function pagerOf(body) {
        return all(body.currentView).find(child => child.pageDelegate !== undefined) ?? null;
    }

    // What the shown view's page of `day`'s period shows.
    function pageAt(body, day) {
        const pager = pagerOf(body);
        verify(pager !== null, "the " + body.view + " view has pages");
        for (let at = 0; at < pager.count; at++) {
            const page = pager.itemAt(at);
            if (pager.same(page.day, day))
                return page.content;
        }
        verify(false, "no " + body.view + " page holds " + day + ": " + JSON.stringify(pager.pageDays));
    }

    // Where a page stands from its place in the view: 0 at rest.
    function offset(page, body) {
        return page.mapToItem(body.currentView, 0, 0).x - pagerOf(body).mapToItem(body.currentView, 0, 0).x;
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

    // Each view's periods from Thu 03/12/2026: the one before, the next and the one after that, as Previous
    // and Next (body.page) move the window's day.
    function turns_data() {
        return [
            {
                tag: "month",
                view: "month",
                previous: "2026-11-01",
                next: "2027-01-01",
                nextAgain: "2027-02-01"
            },
            {
                tag: "week",
                view: "week",
                previous: "2026-11-26",
                next: "2026-12-10",
                nextAgain: "2026-12-17"
            },
            {
                tag: "agenda",
                view: "agenda",
                previous: "2026-09-04",
                next: "2027-03-03",
                nextAgain: "2027-06-01"
            }
        ];
    }

    // A view's turn is the top menu's tab switch: started together, the view's page and the menu's tab
    // both move through the middle and take as long, on the same page move read from both views as they
    // run. The page starts at most two frames later (PeriodPager).
    function test_turnMovesAsTheTabSwitch_data() {
        return turns_data();
    }

    function test_turnMovesAsTheTabSwitch(data) {
        const body = viewOf(data.view, [event("1:1", "Invented review", tc.today, 15, 16)]);
        const holder = createTemporaryObject(menuComponent, tc);
        const menu = holder.content;
        GlobalStates.topMenuOpen = true;
        menu.selectedTab = 1;
        const tab = [];
        collect(menu, item => item.monthView !== undefined && item.goToday !== undefined, tab);
        verify(tab.length === 1, "the Calendar tab is in the menu");
        const tabAt = () => tab[0].mapToItem(menu, 0, 0).x;
        frames(tabAt);
        body.focusView();

        // body.page(1) is what Next and N run; called here so the two moves start in one event.
        const tabFrom = tabAt();
        body.page(1);
        menu.selectedTab = 2;
        compare(body.day, data.next);
        const entering = pageAt(body, data.next);
        const turnFrom = offset(entering, body);
        const samples = frames(() => [tabAt(), offset(entering, body), Date.now()]);
        const [tabTo, turnTo] = samples[samples.length - 1];
        verify(tabTo < tabFrom - 1, "the tab strip moved to Weather: " + tabFrom + " to " + tabTo);
        compare(turnTo, 0, "the next " + data.view + " is at rest");
        const moving = shares => shares.slice(shares.findIndex(share => share > 0));
        const tabShares = moving(samples.map(([tabX]) => (tabX - tabFrom) / (tabTo - tabFrom)));
        const turnShares = moving(samples.map(([, turnX]) => (turnX - turnFrom) / (turnTo - turnFrom)));
        const late = samples.findIndex(([, turnX]) => turnX !== turnFrom) - samples.findIndex(([tabX]) => tabX !== tabFrom);
        verify(late >= 0 && late <= 2, "the page starts at most two frames after the tab: " + late);
        verify(tabShares.some(share => share > 0.2 && share < 0.8), "a frame in the middle of the switch: " + JSON.stringify(tabShares));
        verify(turnShares.some(share => share > 0.2 && share < 0.8), "a frame in the middle of the turn: " + JSON.stringify(turnShares));
        // How long each takes, from its last sample at rest to its first sample at its end: the same within
        // three frames, each end of each measured to the sample a frame falls on.
        const took = (moved, landed) => samples[samples.findIndex(landed)][2] - samples[samples.findIndex(moved) - 1][2];
        const tabTook = took(([tabX]) => tabX !== tabFrom, ([tabX]) => Math.abs(tabX - tabTo) < 0.5);
        const turnTook = took(([, turnX]) => turnX !== turnFrom, ([, turnX]) => Math.abs(turnX - turnTo) < 0.5);
        verify(Math.abs(turnTook - tabTook) <= 50, "as long: the tab " + tabTook + " ms, the turn " + turnTook + " ms");
        // The move itself, read from both views as they run: the style's page move, the same in both.
        const views = [(all(menu).find(child => child.contentModel !== undefined && child.pageDelegate === undefined)).contentItem, pagerOf(body).contentItem];
        for (const name of ["highlightMoveDuration", "highlightMoveVelocity", "highlightRangeMode", "snapMode", "orientation", "boundsBehavior"])
            compare(views[1][name], views[0][name], name);
    }

    // Next (body.page(1), what Next and N run, so the first sample is the turn's first state) brings the
    // next period in a full page from the right while the period shown leaves a full page to the left, the
    // two a page apart on every frame; the next Next does the same into an empty period; Previous travels
    // back from the left.
    function test_turnsAFullPage_data() {
        return turns_data();
    }

    function test_turnsAFullPage(data) {
        const rows = [event("1:1", "Invented review", tc.today, 15, 16), event("2:1", "Invented party", data.next, 20, 22)];
        const body = viewOf(data.view, rows);
        const width = pagerOf(body).width;
        const left = pageAt(body, tc.today);
        compare(offset(left, body), 0);
        body.page(1);
        const entering = pageAt(body, data.next);
        compare(offset(entering, body), width, "the next " + data.view + " starts a full page to the right");
        const next = frames(() => [offset(entering, body), offset(left, body)]);
        verify(next.some(([at]) => at > 1 && at < width - 1), "it slides in: " + JSON.stringify(next));
        for (const [at, leaving] of next)
            verify(Math.abs(at - leaving - width) < 0.01, "the shown one leaves a page ahead of it: " + at + ", " + leaving);
        compare(next[next.length - 1][0], 0, "it lands in its place");
        // With nothing else to draw, the pages stand and the far one takes the period after next.
        tryVerify(() => !pagerOf(body).turning, 500, "the pages stand once the slide has landed");
        verify(pagerOf(body).pageDays.some(day => pagerOf(body).same(day, data.nextAgain)), "the page beside holds the period after next: " + JSON.stringify(pagerOf(body).pageDays));
        answerLists(rows);
        body.page(1);
        const again = pageAt(body, data.nextAgain);
        compare(offset(again, body), width, "a second Next, into an empty period, turns a full page too");
        compare(frames(() => offset(again, body)).pop(), 0);
        body.page(-1);
        answerLists(rows);
        body.page(-1);
        const back = pageAt(body, tc.today);
        compare(offset(back, body), -width, "Previous brings today's " + data.view + " from a full page to the left");
        const previous = frames(() => offset(back, body));
        verify(previous.some(at => at < -1 && at > -width + 1), "it slides in: " + JSON.stringify(previous));
        compare(previous[previous.length - 1], 0);
    }

    // Today from five periods on turns one page back, never through the periods between.
    function test_todayTurnsOnePage_data() {
        return turns_data();
    }

    function test_todayTurnsOnePage(data) {
        const body = viewOf(data.view, []);
        for (let period = 0; period < 5; period++) {
            body.page(1);
            frames(() => offset(pageAt(body, body.day), body));
        }
        const width = pagerOf(body).width;
        clickItem(body.todayButton);
        compare(body.day, tc.today);
        const today = pageAt(body, tc.today);
        compare(offset(today, body), -width, "today's " + data.view + " starts one page to the left");
        const samples = frames(() => offset(today, body));
        verify(samples.every(at => at >= -width - 0.01 && at <= 0.01), "no farther than one page: " + JSON.stringify(samples));
        verify(samples.some(at => at < -1 && at > -width + 1), "it slides in: " + JSON.stringify(samples));
        compare(samples[samples.length - 1], 0);
    }

    // A turn of one period only moves pages: no item is made while they slide.
    function test_turnCreatesNoItem_data() {
        return turns_data();
    }

    function test_turnCreatesNoItem(data) {
        const rows = [event("1:1", "Invented review", tc.today, 15, 16)];
        const body = viewOf(data.view, rows);
        for (const [step, day] of [[1, data.next], [-1, tc.today], [-1, data.previous]]) {
            const before = new Set(all(body.currentView));
            body.page(step);
            const entering = pageAt(body, day);
            const made = () => all(body.currentView).filter(item => !before.has(item)).length;
            compare(made(), 0, "items made as the turn starts");
            for (let frame = 0; Math.abs(offset(entering, body)) > 0.5 && frame < 60; frame++) {
                compare(made(), 0, "items made on frame " + frame);
                wait(16);
            }
            frames(() => offset(entering, body));
            answerLists(rows);
        }
    }

    // Under reduced motion a turn and Today from far snap: the next period stands in its place at once.
    function test_reducedMotionSnaps_data() {
        return turns_data();
    }

    function test_reducedMotionSnaps(data) {
        const body = viewOf(data.view, []);
        body.reducedMotion = true;
        body.page(1);
        const entering = pageAt(body, data.next);
        const still = frames(() => offset(entering, body));
        verify(still.every(at => at === 0), "nothing moves: " + JSON.stringify(still));
        for (let period = 0; period < 4; period++)
            body.page(1);
        clickItem(body.todayButton);
        compare(offset(pageAt(body, tc.today), body), 0, "Today from far lands at once");
    }

    // A press on the page sliding in acts: the turn is put at rest and the press does what it does there.
    function test_clickDuringTurnActs_data() {
        return turns_data();
    }

    function test_clickDuringTurnActs(data) {
        const rows = [event("1:1", "Invented review", tc.today, 15, 16), event("2:1", "Invented party", data.next, 10, 11)];
        const body = viewOf(data.view, rows);
        const width = pagerOf(body).width;
        body.page(1);
        const entering = pageAt(body, data.next);
        tryVerify(() => offset(entering, body) < width / 2, 3000, "the next " + data.view + " is half in");
        verify(offset(entering, body) > 1, "it is still on its way");
        if (data.view === "week") {
            const grid = entering.timeGrid;
            mouseClick(grid, grid.dayWidth * 1.5, grid.hourHeight * 11.5);
            compare(body.card.shown, true);
            compare(body.card.day, "2026-12-08");
        } else if (data.view === "month") {
            const cell = entering.monthGrid.cells.itemAt(entering.days.indexOf("2027-01-13"));
            mouseClick(cell, cell.width / 2, cell.height - 10);
            compare(body.card.shown, true);
            compare(body.card.day, "2027-01-13");
        } else {
            clickItem(rowItemOf(entering, "2:1").titleButton);
            compare(body.eventDialog.shown, true);
            compare(body.eventDialog.row.id, "2:1");
        }
        compare(offset(entering, body), 0, "the press puts the " + data.view + " at rest");
    }

    // The week's hours stay scrolled as they were across a turn: the next week comes in at the same hour.
    function test_weekTurnKeepsTheHour() {
        const body = viewOf("week", []);
        const shown = pageAt(body, tc.today);
        mouseWheel(shown.hours, 100, 100, 0, -360);
        const scrolled = frames(() => shown.hours.contentY).pop();
        verify(scrolled > 8 * 48, "the hours scrolled down from 08:00: " + scrolled);
        body.page(1);
        const entering = pageAt(body, "2026-12-10");
        compare(entering.hours.contentY, scrolled, "the next week starts at the same hour");
        const samples = frames(() => [offset(entering, body), entering.hours.contentY]);
        verify(samples.every(([, y]) => y === scrolled), "and keeps it: " + JSON.stringify(samples));
        compare(samples[samples.length - 1][0], 0);
    }

    // The week's now line stands still under a slide: the time that passes meanwhile moves it at rest.
    function test_weekNowLineHoldsThroughATurn() {
        const body = viewOf("week", []);
        body.page(1);
        frames(() => offset(pageAt(body, "2026-12-10"), body));
        body.page(-1);
        const entering = pageAt(body, tc.today);
        const line = all(entering).find(item => item.objectName === "nowLine");
        verify(line !== undefined, "today's week has its now line");
        const from = line.y;
        Backend.now = at(tc.today, 15, 20);
        const samples = frames(() => [offset(entering, body), line.y]);
        verify(samples.some(([page]) => page < -1), "the week slides in: " + JSON.stringify(samples));
        for (const [page, y] of samples)
            verify(page === 0 || y === from, "the line moved under the slide: " + JSON.stringify(samples));
        compare(samples[samples.length - 1][1], from + 48, "an hour on once the week stands");
    }

    // The views out of sight build nothing under the shown view's turns: each follows the day once it
    // shows again, its period at rest in its place.
    function test_viewsOutOfSightWaitForTheirTurn() {
        const rows = [event("1:1", "Invented review", "2027-01-07", 15, 16)];
        const body = viewOf("week", rows);
        const before = new Set(all(body.monthView).concat(all(body.agendaView)));
        for (const day of ["2026-12-10", "2026-12-17", "2026-12-24", "2026-12-31", "2027-01-07"]) {
            body.page(1);
            frames(() => offset(pageAt(body, day), body));
        }
        compare(all(body.monthView).concat(all(body.agendaView)).filter(item => !before.has(item)).length, 0, "items made out of sight");
        keyClick(Qt.Key_A);
        answerLists(rows);
        compare(offset(pageAt(body, "2027-01-07"), body), 0, "the agenda from the 7th stands in its place");
        verify(rowItemOf(pageAt(body, "2027-01-07"), "1:1") !== null, "with its row");
        keyClick(Qt.Key_M);
        answerLists(rows);
        compare(body.heading.text, "January 2027");
        compare(offset(pageAt(body, "2027-01-07"), body), 0, "and January stands in its place");
    }

    // The time moves only what shows it: out of sight the agenda's pages keep their entries, and in sight
    // only the page that holds today places its now line again.
    function test_onlyTodaysAgendaPageFollowsTheTime() {
        const rows = [event("1:1", "Invented ended", tc.today, 9, 10), event("2:1", "Invented coming", tc.today, 16, 17), event("3:1", "Invented later", "2027-03-05", 9, 10)];
        const body = viewOf("week", rows);
        const pager = all(body.agendaView).find(child => child.pageDelegate !== undefined);
        const entries = () => [0, 1, 2].map(at => pager.itemAt(at).content.entries);
        const hidden = entries();
        Backend.now = at(tc.today, 17, 30);
        const later = entries();
        verify([0, 1, 2].every(at => later[at] === hidden[at]), "the agenda out of sight kept its entries");
        keyClick(Qt.Key_A);
        answerLists(rows);
        const kinds = () => body.agendaView.entries.map(entry => entry.kind === "row" ? entry.row.id : entry.kind).slice(0, 4);
        compare(JSON.stringify(kinds()), JSON.stringify(["day", "1:1", "2:1", "now"]), "today's page places the line at the time it shows");
        const shown = entries();
        Backend.now = at(tc.today, 18, 30);
        const ticked = entries();
        const today = pager.itemAt([0, 1, 2].find(at => pager.same(pager.itemAt(at).day, tc.today))).content.entries;
        verify(ticked.filter((list, at) => list !== shown[at]).length === 1 && ticked.includes(today), "only today's page took the new time");
    }

    // The view's pages are asked for while it shows, the shown period and those either side, and a turn
    // asks only for the period that comes next to the new one; none while the window is closed.
    function test_pagesAreAskedAheadOnlyWhileShown_data() {
        return turns_data();
    }

    function test_pagesAreAskedAheadOnlyWhileShown(data) {
        const body = viewOf(data.view, []);
        const ranges = days => days.map(day => JSON.stringify(CalendarText.rangeOf(data.view, day))).sort();
        const asked = () => Calendar.windowPageRanges.map(range => JSON.stringify(range)).sort();
        compare(asked(), ranges([data.previous, tc.today, data.next]));
        const before = callsOf("calendar.list").length;
        body.page(1);
        frames(() => offset(pageAt(body, data.next), body));
        answerLists([]);
        compare(asked(), ranges([tc.today, data.next, data.nextAgain]));
        const turnAsked = callsOf("calendar.list").slice(before).filter(call => call.args.collection === "occurrences");
        compare(turnAsked.map(call => call.args.from), [CalendarText.rangeOf(data.view, data.nextAgain).from], "the turn asks for the period after the next only");
        GlobalStates.calendarOpen = false;
        compare(Calendar.windowPageRanges, [null, null, null]);
    }

    function test_weekMonthAgendaSwitchAndPaging() {
        const win = open();
        const body = win.body;
        compare(body.view, "week");
        compare(body.heading.text, "Week 49");
        compare(body.miniMonth.band, "2026-11-30");
        const bandedCells = [];
        collect(body.miniMonth, item => item.banded === true, bandedCells);
        compare(JSON.stringify(bandedCells.map(cell => cell.modelData)), JSON.stringify(["2026-11-30", "2026-12-01", "2026-12-02", "2026-12-03", "2026-12-04", "2026-12-05", "2026-12-06"]));
        keyClick(Qt.Key_N);
        compare(body.day, "2026-12-10");
        compare(body.heading.text, "Week 50");
        compare(body.miniMonth.band, "2026-12-07");
        keyClick(Qt.Key_PageUp);
        keyClick(Qt.Key_P);
        compare(body.day, "2026-11-26");
        keyClick(Qt.Key_PageDown);
        compare(body.day, tc.today);
        compare(body.previousButton.Accessible.name, "Previous week");
        mouseWheel(body.weekView.hours, 50, 50, 0, -120);
        compare(body.day, tc.today);

        keyClick(Qt.Key_M);
        compare(body.view, "month");
        compare(body.heading.text, "December 2026");
        compare(body.miniMonth.band, "");
        compare(JSON.stringify(Calendar.windowPageRanges[body.monthView.shownPage]), JSON.stringify(CalendarText.rangeOf("month", tc.today)));
        keyClick(Qt.Key_N);
        compare(body.heading.text, "January 2027");
        mouseWheel(body.monthView, 200, 200, 0, 120);
        compare(body.heading.text, "December 2026");
        mouseWheel(body.monthView, 200, 200, 0, -120);
        compare(body.heading.text, "January 2027");
        compare(body.nextButton.Accessible.name, "Next month");
        clickItem(body.previousButton);
        compare(body.heading.text, "December 2026");

        keyClick(Qt.Key_A);
        compare(body.view, "agenda");
        compare(body.heading.text, "Agenda");
        compare(JSON.stringify(Calendar.windowPageRanges[body.agendaView.shownPage]), JSON.stringify(CalendarText.rangeOf("agenda", body.day)));
        compare(body.day, "2026-12-01");
        keyClick(Qt.Key_PageDown);
        compare(body.day, "2027-03-01");
        compare(JSON.stringify(Calendar.windowPageRanges[body.agendaView.shownPage]), JSON.stringify(CalendarText.rangeOf("agenda", "2027-03-01")));
        compare(body.nextButton.Accessible.name, "Next page");

        clickItem(body.viewButtons.children[0]);
        compare(body.view, "week");
        clickItem(body.viewButtons.children[1]);
        compare(body.view, "month");
    }

    function test_titleClickReturnsToToday() {
        const win = open();
        const body = win.body;
        keyClick(Qt.Key_N);
        keyClick(Qt.Key_N);
        compare(body.heading.text, "Week 51");
        clickItem(body.heading);
        compare(body.day, tc.today);
        compare(body.heading.text, "Week 49");
        compare(body.heading.activeFocusOnTab, false);
        keyClick(Qt.Key_M);
        keyClick(Qt.Key_N);
        clickItem(body.heading);
        compare(body.heading.text, "December 2026");
    }

    function test_monthCountButtonOpensTheAgendaAtItsDay() {
        const rows = [event("1:1", "Invented one", "2026-12-09", 9, 10), event("2:1", "Invented two", "2026-12-09", 11, 12), event("3:1", "Invented three", "2026-12-09", 13, 14), event("4:1", "Invented four", "2026-12-09", 15, 16)];
        const win = open({}, rows);
        const body = win.body;
        keyClick(Qt.Key_M);
        answerLists(rows);
        const wideCell = body.monthView.monthGrid.cells.itemAt(body.monthView.gridDays.indexOf("2026-12-09"));
        compare(wideCell.moreButton.visible, true);
        compare(wideCell.moreButton.Accessible.name, "2 more");
        compare(wideCell.countButton.visible, false);
        clickItem(wideCell.moreButton);
        compare(body.view, "agenda");
        compare(body.day, "2026-12-09");
        compare(JSON.stringify(Calendar.windowPageRanges[body.agendaView.shownPage]), JSON.stringify(CalendarText.rangeOf("agenda", "2026-12-09")));

        win.window.screen = {
            name: "narrow",
            width: 400,
            height: 900
        };
        keyClick(Qt.Key_T);
        keyClick(Qt.Key_M);
        answerLists(rows);
        compare(body.narrow, true);
        const cell = body.monthView.monthGrid.cells.itemAt(body.monthView.gridDays.indexOf("2026-12-09"));
        verify(body.monthView.monthGrid.counts);
        compare(cell.moreButton.visible, false);
        compare(cell.countButton.visible, true);
        compare(cell.countButton.Accessible.name, "4 events on Wed, 09/12");
        const label = cell.countButton.contentItem;
        compare(label.text, "4 events");
        compare(label.wrapMode, Text.WordWrap);
        const word = Qt.createQmlObject("import QtQuick\nTextMetrics { text: \"events\" }", tc);
        word.font = label.font;
        verify(label.contentWidth >= word.advanceWidth, "the word is broken: " + label.contentWidth + " < " + word.advanceWidth);
        clickItem(cell.countButton);
        compare(body.view, "agenda");
        compare(body.day, "2026-12-09");
        word.destroy();
    }

    function test_rowsAreRowModelWithCurrentIndexMinusOne() {
        const rows = [event("1:1", "Invented early", tc.today, 15, 16), event("2:1", "Invented late", tc.today, 17, 18)];
        const undated = [Frames.row({
                id: "5:0",
                title: "Invented errand"
            }), Frames.row({
                id: "6:0",
                title: "Invented chore"
            })];
        const win = open({}, rows, undated);
        const body = win.body;
        keyClick(Qt.Key_A);
        answerLists(rows, undated);
        const lists = listViews(body);
        verify(lists.length >= 2, "found " + lists.length + " lists");
        for (const list of lists) {
            compare(list.currentIndex, -1);
            compare(list.model.objectProp, "id");
            verify(list.model.rows !== undefined, "a list's model is not a RowModel");
        }
        compare(body.undatedPanel.items.count, 2);
        const late = rowItemOf(body.agendaView, "2:1");
        late.titleButton.forceActiveFocus();
        feedTopic({
            occurrences: {
                rev: 2,
                count: 2
            }
        });
        answerLists([event("2:1", "Invented late", tc.today, 13, 14), event("1:1", "Invented early", tc.today, 15, 16)], undated);
        for (const list of lists)
            compare(list.currentIndex, -1);
        verify(rowItemOf(body.agendaView, "2:1").titleButton.activeFocus, "the focused row kept its focus through the move");
    }

    function test_rowActionsUseTheIdCapturedAtTheClick() {
        const first = event("1:1", "Invented first", tc.today, 15, 16);
        const second = event("2:1", "Invented second", tc.today, 17, 18);
        const win = open({}, [first, second]);
        const body = win.body;
        keyClick(Qt.Key_A);
        answerLists([first, second]);
        const row = rowItemOf(body.agendaView, "1:1");
        const tick = row.children[0].children[0];
        const point = tick.mapToItem(tc, tick.width / 2, tick.height / 2);
        mousePress(tc, point.x, point.y);
        feedTopic({
            occurrences: {
                rev: 2,
                count: 2
            }
        });
        answerLists([second, event("1:1", "Invented first", tc.today, 19, 20, {
                rev: 2
            })]);
        mouseRelease(tc, point.x, point.y);
        compare(lastCallOf("calendar.set_done").args.id, "1:1");
    }

    function test_feedRowKeyShowsTheReadOnlyLineAndKeepsFocus() {
        const work = Frames.feed({
            id: "work",
            label: "Invented work",
            slot: 0
        });
        const review = event("9:1", "Invented review", tc.today, 16, 17, {
            source: "feed",
            feed: "work"
        });
        const win = open({
            feeds: [work]
        }, [review]);
        const body = win.body;
        const chip = chipOf(body.weekView, "9:1");
        chip.button.forceActiveFocus();
        keyClick(Qt.Key_X);
        compare(body.flashLine.visible, true);
        compare(body.flashLine.text, "Invented work events are read-only. Change them where they come from.");
        verify(chip.button.activeFocus);
        compare(callsOf("calendar.set_done").length, 0);
        keyClick(Qt.Key_Tab);
        compare(body.flashLine.visible, false);

        chip.button.forceActiveFocus();
        keyClick(Qt.Key_Delete);
        compare(body.flashLine.visible, true);
        compare(callsOf("calendar.delete").length, 0);
        verify(chip.button.activeFocus);
        Backend.now += 4999;
        compare(body.flashLine.visible, true);
        Backend.now += 1;
        compare(body.flashLine.visible, false);

        chip.button.forceActiveFocus();
        keyClick(Qt.Key_E);
        compare(body.flashLine.visible, true);
        mouseClick(body, 30, body.height - 25);
        compare(body.flashLine.visible, false);
    }

    function test_snoozeOnlyOnAReminderedRowAndNeverWhileMuted() {
        const next = event("3:1", "Invented standup", tc.today, 15, 16, {
            reminder: true
        });
        const win = open({
            today: [next]
        });
        const strip = win.body.nextUp;
        const snooze = () => {
            const found = [];
            collect(strip, item => item.Accessible.name === "Snooze 10 min" && item.clicked !== undefined, found);
            return found[0];
        };
        compare(strip.row.id, "3:1");
        compare(snooze().visible, false);
        feedTopic({
            today: [Object.assign({}, next, {
                    rev: 2,
                    reminder: false,
                    reminded: true
                })]
        });
        compare(snooze().visible, true);
        clickItem(snooze());
        compare(JSON.stringify(lastCallOf("calendar.snooze").args), JSON.stringify({
            id: "3:1",
            minutes: 10
        }));
        feedTopic({
            today: [Object.assign({}, next, {
                    rev: 2,
                    reminder: false,
                    reminded: true
                })],
            reminders: {
                muted: true,
                default_min: 10
            }
        });
        compare(snooze().visible, false);
        verify(texts(strip).includes("All reminders are muted."));
    }

    function test_snoozeActsOnTheRowCapturedAtThePress() {
        const standup = event("3:1", "Invented standup", tc.today, 15, 16, {
            reminded: true
        });
        const call = event("4:1", "Invented call", tc.today, 15, 16, {
            reminded: true
        });
        const win = open({
            today: [standup]
        });
        const strip = win.body.nextUp;
        const found = [];
        collect(strip, item => item.Accessible.name === "Snooze 10 min" && item.clicked !== undefined, found);
        const snooze = found[0];
        verify(snooze.visible);
        const point = snooze.mapToItem(tc, snooze.width / 2, snooze.height / 2);
        mousePress(tc, point.x, point.y);
        feedTopic({
            today: [call]
        });
        compare(strip.row.id, "4:1");
        verify(snooze.visible, "the next row is reminded too, so the button stays under the pointer");
        mouseRelease(tc, point.x, point.y);
        compare(JSON.stringify(callsOf("calendar.snooze").map(each => each.args)), JSON.stringify([
            {
                id: "3:1",
                minutes: 10
            }
        ]));
    }

    function test_hidingTheWindowClosesItsDialogs_data() {
        return [
            {
                tag: "outside click",
                hide: win => win.window.grab.cleared()
            },
            {
                tag: "clock",
                hide: () => GlobalStates.calendarOpen = false
            },
            {
                tag: "IPC close",
                hide: win => ipcOf(win).close()
            }
        ];
    }

    function test_hidingTheWindowClosesItsDialogs(row) {
        const work = Frames.feed({
            id: "work",
            label: "Invented work",
            slot: 0
        });
        const win = open({
            feeds: [work]
        });
        const body = win.body;
        const link = "https://feeds.invalid/axon-c16-hide-link/basic.ics";
        body.openAddCalendar(body.newEventButton);
        tryCompare(body.addCalendarDialog, "shown", true);
        body.addCalendarDialog.linkField.text = link;
        body.openCard({
            day: tc.today,
            hour: 15,
            allDay: false,
            rect: Qt.rect(200, 200, 120, 40)
        }, body.newEventButton);
        body.card.datePicker.open(tc.today, body.newEventButton);
        body.card.reminderField.choices.open();
        body.eventDialog.openNew({
            title: "Invented errand"
        }, body.newEventButton);
        body.eventDialog.datePicker.open(tc.today, body.newEventButton);
        body.eventDialog.repeatField.choices.open();
        body.openDatePicker(body.newEventButton);
        body.openEditCalendar(work, body.newEventButton);
        const popups = {
            card: body.card,
            cardPicker: body.card.datePicker,
            cardReminders: body.card.reminderField.choices,
            eventDialog: body.eventDialog,
            eventPicker: body.eventDialog.datePicker,
            eventRepeat: body.eventDialog.repeatField.choices,
            datePicker: body.datePicker,
            addCalendar: body.addCalendarDialog,
            editCalendar: body.calendarEditDialog
        };
        const shownPopups = () => Object.keys(popups).filter(key => popups[key].visible);
        compare(shownPopups(), Object.keys(popups));
        row.hide(win);
        compare(GlobalStates.calendarOpen, false);
        compare(win.window.visible, false);
        compare(shownPopups(), []);
        verify(body.addCalendarDialog.linkField.text === "", "the link is cleared as the window hides");

        GlobalStates.calendarOpen = true;
        settle();
        compare(shownPopups(), []);
    }

    function test_nextUpStripShowsTheEventsOwnReminder() {
        const next = event("3:1", "Invented standup", tc.today, 15, 16, {
            reminder: true
        });
        const win = open({
            today: [next]
        });
        const strip = win.body.nextUp;
        const get = lastCallOf("calendar.get");
        compare(get.args.id, "3:1");
        verify(!texts(strip).some(text => text.startsWith("Reminder")));
        answer(get, {
            id: "3:1",
            reminders: [25, 5]
        });
        verify(texts(strip).includes("Reminder 25 min before"));
        feedTopic({
            today: [Object.assign({}, next, {
                    rev: 2
                })]
        });
        compare(callsOf("calendar.get").length, 1);
        const later = event("4:1", "Invented call", tc.today, 18, 19, {
            reminder: true
        });
        feedTopic({
            today: [later]
        });
        refuse(lastCallOf("calendar.get"), "not_found", "gone");
        verify(!texts(strip).some(text => text.startsWith("Reminder")));
    }

    function test_muteButtonLabels() {
        const win = open();
        const body = win.body;
        compare(body.muteButton.mainText, "Mute all reminders");
        compare(body.muteButton.Accessible.name, "Mute all reminders");
        compare(body.muteButton.checkable, false);
        clickItem(body.muteButton);
        compare(JSON.stringify(lastCallOf("calendar.set_muted").args), JSON.stringify({
            muted: true
        }));
        answer(lastCallOf("calendar.set_muted"));
        feedTopic({
            reminders: {
                muted: true,
                default_min: 10
            }
        });
        compare(body.muteButton.mainText, "Unmute all reminders");
        compare(body.muteButton.Accessible.name, "Unmute all reminders");
        const lines = [];
        for (let index = 0; index < body.statusRepeater.count; index++)
            lines.push(body.statusRepeater.itemAt(index));
        const muted = lines.find(line => line.text === "All reminders are muted.");
        verify(muted !== undefined);
        compare(muted.actionText, "Unmute all reminders");
        keyClick(Qt.Key_M, Qt.ShiftModifier);
        compare(JSON.stringify(lastCallOf("calendar.set_muted").args), JSON.stringify({
            muted: false
        }));
    }

    function test_undoSnackbar10sPausedOnFocusAndNeverPastTheToken() {
        const errand = event("7:1", "Invented errand", tc.today, 16, 17);
        const win = open({}, [errand]);
        const body = win.body;
        const snackbar = body.snackbar;
        chipOf(body.weekView, "7:1").button.forceActiveFocus();
        keyClick(Qt.Key_Delete);
        const remove = lastCallOf("calendar.delete");
        compare(JSON.stringify(remove.args), JSON.stringify({
            id: "7:1",
            scope: "event"
        }));
        answer(remove, {
            undo: "token-1"
        });
        compare(snackbar.shown, true);
        compare(snackbar.offer.text, "Deleted \"Invented errand\".");
        verify(snackbar.undoButton.activeFocus);
        Backend.now += 15000;
        compare(snackbar.shown, true);
        body.weekView.grid.forceActiveFocus();
        Backend.now += 9000;
        compare(snackbar.shown, true);
        Backend.now += 2000;
        compare(snackbar.shown, false);

        chipOf(body.weekView, "7:1").button.forceActiveFocus();
        keyClick(Qt.Key_Delete);
        answer(lastCallOf("calendar.delete"), {
            undo: "token-2"
        });
        verify(snackbar.undoButton.activeFocus);
        Backend.now += 28000;
        compare(snackbar.shown, true);
        Backend.now += 1500;
        compare(snackbar.shown, false);
        compare(Calendar.undoOffer, null);
        keyClick(Qt.Key_U);
        compare(callsOf("calendar.restore").length, 0);
    }

    function test_undoSnackbarAppearsAtOnceUnderReducedMotion() {
        const win = open();
        const snackbar = win.body.snackbar;
        snackbar.reducedMotion = true;
        Calendar.undoOffer = CalendarText.undoOffer("delete", {
            id: "7:1",
            title: "Invented errand",
            scope: "event",
            undo: "token"
        }, Backend.now, text => text);
        compare(snackbar.shown, true);
        compare(snackbar.opacity, 1);
        Calendar.dismissUndo();
        compare(snackbar.visible, false);
        snackbar.reducedMotion = false;
        Calendar.undoOffer = CalendarText.undoOffer("tick", {
            id: "7:1",
            title: "Invented errand"
        }, Backend.now, text => text);
        verify(snackbar.opacity < 1, "without reduced motion the snackbar fades in");
        tryCompare(snackbar, "opacity", 1, 2000);
    }

    function test_chipAccessibleNameIncludesItsCalendar() {
        const work = Frames.feed({
            id: "work",
            label: "Invented work",
            slot: 0
        });
        const rows = [event("9:1", "Invented review", tc.today, 16, 17, {
                source: "feed",
                feed: "work"
            }), event("8:1", "Invented lunch", tc.today, 12, 13), event("7:1", "Invented gym", tc.today, 18, 19, {
                done_at: 1
            }), allDay("6:1", "Invented offsite", tc.today, {
                source: "feed",
                feed: "work"
            })];
        const win = open({
            feeds: [work]
        }, rows);
        const week = win.body.weekView;
        compare(chipOf(week, "9:1").button.Accessible.name, "Invented review, Invented work");
        compare(chipOf(week, "8:1").button.Accessible.name, "Invented lunch, My events");
        compare(chipOf(week, "7:1").button.Accessible.name, "Invented gym, My events, done");
        compare(chipOf(week, "6:1").button.Accessible.name, "Invented offsite, Invented work");
        keyClick(Qt.Key_M);
        answerLists(rows);
        compare(chipOf(win.body.monthView, "6:1").button.Accessible.name, "Invented offsite, Invented work");
    }

    function test_cutChipShowsAToolTipOnHoverAndFocus() {
        const rows = [event("1:1", "Invented quarterly planning review for the whole platform team and its guests", tc.today, 16, 16.5), event("2:1", "Gym", tc.today, 18, 18.5)];
        const win = open({}, rows);
        const week = win.body.weekView;
        const cut = chipOf(week, "1:1");
        const whole = chipOf(week, "2:1");
        compare(cut.cut, true);
        compare(whole.cut, false);
        const tipOf = chip => chip.button.resources.find(item => item.internalVisibleCondition !== undefined);
        compare(tipOf(cut).internalVisibleCondition, false);
        mouseMove(cut, cut.width / 2, cut.height / 2);
        tryCompare(tipOf(cut), "internalVisibleCondition", true);
        compare(tipOf(cut).content, "Invented quarterly planning review for the whole platform team and its guests");
        mouseMove(tc, 1, 1);
        tryCompare(tipOf(cut), "internalVisibleCondition", false);
        cut.button.forceActiveFocus();
        compare(tipOf(cut).internalVisibleCondition, true);
        whole.button.forceActiveFocus();
        mouseMove(whole, whole.width / 2, whole.height / 2);
        compare(tipOf(whole).internalVisibleCondition, false);
    }

    function test_agendaNowLine() {
        const rows = [event("1:1", "Invented ended", tc.today, 9, 10), event("2:1", "Invented coming", tc.today, 16, 17), allDay("3:1", "Invented all day", tc.today), event("4:1", "Invented tomorrow", "2026-12-04", 9, 10)];
        const win = open({}, rows);
        const body = win.body;
        keyClick(Qt.Key_A);
        answerLists(rows);
        const kinds = body.agendaView.entries.map(entry => entry.kind === "row" ? entry.row.id : entry.kind);
        compare(JSON.stringify(kinds), JSON.stringify(["day", "3:1", "1:1", "now", "2:1", "day", "4:1", "gap", "gap", "gap", "gap", "gap", "gap", "gap", "gap", "gap", "gap", "gap", "gap", "fold"]));
        Backend.now = at(tc.today, 18, 0);
        const later = body.agendaView.entries.map(entry => entry.kind === "row" ? entry.row.id : entry.kind);
        compare(JSON.stringify(later.slice(0, 6)), JSON.stringify(["day", "3:1", "1:1", "2:1", "now", "day"]));
    }

    function test_gridFocusOutlineOnlyUnderKeyboardFocus() {
        const win = open();
        const body = win.body;
        const grid = body.weekView.grid;
        verify(grid.activeFocus);
        compare(grid.outlined, false);
        keyClick(Qt.Key_Right);
        compare(grid.outlined, true);
        compare(body.weekView.activeIndex, 4);
        grid.pointed(1, 10);
        compare(grid.outlined, false);
        compare(body.weekView.activeIndex, 1);
        body.todayButton.forceActiveFocus();
        keyClick(Qt.Key_Tab);
        keyClick(Qt.Key_Backtab);
        body.previousButton.forceActiveFocus(Qt.TabFocusReason);
        grid.forceActiveFocus(Qt.TabFocusReason);
        compare(grid.outlined, true);
        keyClick(Qt.Key_M);
        verify(body.monthView.grid.activeFocus);
        compare(body.monthView.grid.outlined, false);
        keyClick(Qt.Key_Down);
        compare(body.monthView.grid.outlined, true);
    }

    function test_slotStyleTable() {
        const feeds = [];
        const rows = [];
        for (let slot = 0; slot < 8; slot++) {
            feeds.push(Frames.feed({
                id: "feed" + slot,
                label: "Invented calendar " + slot,
                slot: slot
            }));
            rows.push(event("1" + slot + ":1", "Invented event " + slot, "2026-12-0" + (1 + slot % 6), 9 + slot, 10 + slot, {
                source: "feed",
                feed: "feed" + slot
            }));
        }
        const win = open({
            feeds: feeds
        }, rows);
        const glyphs = ["circle", "square", "change_history", "diamond", "hexagon", "pentagon", "star", "bookmark"];
        for (let slot = 0; slot < 8; slot++) {
            const chip = chipOf(win.body.weekView, "1" + slot + ":1");
            compare(JSON.stringify(chip.style), JSON.stringify(CalendarText.slotStyle(slot)));
            compare(chip.style.glyph, glyphs[slot]);
            compare(chip.outlined, slot >= 5);
            const found = [];
            collect(chip, item => item.text === glyphs[slot] && item.visible, found);
            compare(found.length, 1, "slot " + slot + " shows its glyph");
        }
    }

    function test_undatedPanelAddUsesQuickAdd() {
        const win = open();
        const panel = win.body.undatedPanel;
        panel.field.forceActiveFocus();
        keyClick(Qt.Key_P);
        keyClick(Qt.Key_A);
        keyClick(Qt.Key_Y);
        compare(win.body.view, "week");
        compare(lastCallOf("calendar.parse").args.text, "pay");
        panel.field.text = "tomorrow 14:00 Invented dentist";
        answer(lastCallOf("calendar.parse"), {
            title: "Invented dentist",
            date: "2026-12-04",
            time: "14:00",
            spans: [[0, 14]]
        });
        verify(texts(panel).includes("Invented dentist, Fri, 04/12 at 14:00. Reminder 10 min before."));
        keyClick(Qt.Key_Return);
        compare(JSON.stringify(lastCallOf("calendar.quick_add").args), JSON.stringify({
            text: "tomorrow 14:00 Invented dentist"
        }));
        compare(callsOf("calendar.add").length, 0);
        refuse(lastCallOf("calendar.quick_add"), "invalid_args", "27:00 is not a time");
        compare(panel.field.text, "tomorrow 14:00 Invented dentist");
        verify(texts(panel).includes("Could not add that: 27:00 is not a time. Your text is still in the field."));
        compare(panel.adding, false);

        panel.field.text = "friday Invented garage";
        answer(lastCallOf("calendar.parse"), {
            title: "Invented garage",
            date: "2026-12-04",
            time: "09:00",
            spans: [[0, 6]]
        });
        const remove = [];
        collect(panel, item => item.Accessible.name === "Remove reminder" && item.visible, remove);
        clickItem(remove[0]);
        verify(texts(panel).includes("Invented garage, Fri, 04/12 at 09:00. No reminder."));
        clickItem(panel.addButton);
        compare(JSON.stringify(lastCallOf("calendar.quick_add").args), JSON.stringify({
            text: "friday Invented garage",
            reminders: []
        }));
        answer(lastCallOf("calendar.quick_add"), {
            id: "12:0"
        });
        compare(panel.field.text, "");
        verify(texts(panel).includes("Added \"Invented garage\", Fri, 04/12 at 09:00."));
    }

    function test_undoTickCallsSetDoneFalse() {
        const errand = event("7:1", "Invented errand", tc.today, 16, 17);
        const win = open({}, [errand]);
        const body = win.body;
        chipOf(body.weekView, "7:1").button.forceActiveFocus();
        keyClick(Qt.Key_X);
        compare(JSON.stringify(lastCallOf("calendar.set_done").args), JSON.stringify({
            id: "7:1",
            done: true
        }));
        answer(lastCallOf("calendar.set_done"));
        compare(body.snackbar.shown, true);
        compare(body.snackbar.offer.text, "Marked \"Invented errand\" done.");
        clickItem(body.snackbar.undoButton);
        compare(JSON.stringify(lastCallOf("calendar.set_done").args), JSON.stringify({
            id: "7:1",
            done: false
        }));
    }

    function test_undoGiveADayRestoresTheOldDate() {
        const win = open();
        const errand = Frames.row({
            id: "5:0",
            title: "Invented errand"
        });
        Calendar.giveDay(errand, {
            date: "2026-12-05"
        }, null);
        answer(lastCallOf("calendar.update"), {
            id: "5:0"
        });
        compare(win.body.snackbar.shown, true);
        compare(win.body.snackbar.offer.text, "Moved \"Invented errand\" to Sat, 05/12.");
        win.body.weekView.grid.forceActiveFocus();
        keyClick(Qt.Key_U);
        compare(JSON.stringify(lastCallOf("calendar.update").args), JSON.stringify({
            id: "5:0",
            date: null,
            start_at: null
        }));
        compare(win.body.snackbar.shown, false);
    }

    function test_calendarCallsPassFitsOneFrame() {
        const win = open();
        const panel = win.body.undatedPanel;
        const sent = () => Backend.calls.filter(call => call.method !== "calendar.list").length;
        const before = sent();
        panel.field.text = "€".repeat(30000);
        panel.field.forceActiveFocus();
        keyClick(Qt.Key_Return);
        compare(JSON.stringify(Backend.calls.filter(call => call.method !== "calendar.list").slice(before).map(call => call.method)), "[]");
        verify(texts(panel).includes("Could not add that: too long to send through axon. Your text is still in the field."));
        compare(panel.field.text.length, 30000);
    }

    function test_monthFreeClickOpensTheCardAllDay() {
        const lunch = event("8:1", "Invented lunch", "2026-12-09", 12, 13);
        const win = open({}, [lunch]);
        const body = win.body;
        keyClick(Qt.Key_M);
        answerLists([lunch]);
        const month = body.monthView;
        const cell = month.monthGrid.cells.itemAt(month.gridDays.indexOf("2026-12-10"));
        mouseClick(cell, cell.width / 2, cell.height - 10);
        compare(body.card.shown, true);
        compare(body.card.day, "2026-12-10");
        compare(body.card.allDay, true);
        verify(inside(focusItem(), body.card.contentItem));
        keyClick(Qt.Key_Escape);
        compare(body.card.shown, false);
        compare(GlobalStates.calendarOpen, true);
        verify(month.grid.activeFocus);
        compare(month.activeDay, "2026-12-10");
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Return);
        compare(body.card.shown, true);
        compare(body.card.day, "2026-12-11");
        compare(body.card.allDay, true);
        keyClick(Qt.Key_Escape);
        const lunchCell = month.monthGrid.cells.itemAt(month.gridDays.indexOf("2026-12-09"));
        clickItem(chipOf(month, "8:1"));
        compare(body.card.shown, false);
        compare(lastCallOf("calendar.get").args.id, "8:1");
        compare(body.eventDialog.shown, true);
        verify(lunchCell !== null);
    }

    function test_newEventCardIsModalWithoutScrimAndOutsideClickOnAFreeSlotMovesIt() {
        const review = event("9:1", "Invented review", "2026-11-30", 15, 16);
        const win = open({}, [review]);
        const body = win.body;
        const grid = body.weekView.timeGrid;
        const slotPoint = (index, hour) => grid.mapToItem(tc, index * grid.dayWidth + grid.dayWidth / 2, hour * grid.hourHeight + grid.hourHeight / 2);
        let point = slotPoint(1, 10);
        mouseClick(tc, point.x, point.y);
        const card = body.card;
        compare(card.shown, true);
        compare(card.modal, true);
        compare(card.dim, false);
        compare(card.day, "2026-12-01");
        compare(card.allDay, false);
        compare(card.from.minuteOfDay, 10 * 60);
        const slotRect = grid.mapToItem(body, 1 * grid.dayWidth, 10 * grid.hourHeight, grid.dayWidth, grid.hourHeight);
        compare(JSON.stringify(card.slot.rect), JSON.stringify(Qt.rect(slotRect.x, slotRect.y, slotRect.width, slotRect.height)));
        verify(card.card.x >= 0 && card.card.y >= 0 && card.card.x + card.card.width <= body.width && card.card.y + card.card.height <= body.height, "the card stays inside the window");

        point = slotPoint(4, 11);
        mouseClick(tc, point.x, point.y);
        compare(card.shown, true);
        compare(card.day, "2026-12-04");
        compare(card.from.minuteOfDay, 11 * 60);

        const next = body.nextButton.mapToItem(tc, body.nextButton.width / 2, body.nextButton.height / 2);
        mouseClick(tc, next.x, next.y);
        compare(card.shown, false);
        compare(body.day, tc.today);
        verify(body.weekView.grid.activeFocus);

        point = slotPoint(5, 15);
        mouseClick(tc, point.x, point.y);
        compare(card.shown, true);
        verify(card.card.x > chipOf(body.weekView, "9:1").mapToItem(body, 0, 0).x + 200, "the card is clear of the chip");
        const chip = chipOf(body.weekView, "9:1");
        const onChip = chip.mapToItem(tc, chip.width / 2, chip.height / 2);
        const gets = callsOf("calendar.get").length;
        mouseClick(tc, onChip.x, onChip.y);
        compare(card.shown, false);
        compare(callsOf("calendar.get").length, gets);
    }

    function test_dialogKeys() {
        const own = event("7:1", "Invented errand", tc.today, 16, 17);
        const win = open({}, [own]);
        const body = win.body;
        const grid = body.weekView.grid;
        keyClick(Qt.Key_Return);
        const card = body.card;
        compare(card.shown, true);
        verify(card.titleField.activeFocus);
        for (let step = 0; step < 12; step++) {
            keyClick(Qt.Key_Tab);
            verify(inside(focusItem(), card.contentItem), "Tab left the card at step " + step);
        }
        for (let step = 0; step < 12; step++) {
            keyClick(Qt.Key_Backtab);
            verify(inside(focusItem(), card.contentItem), "Shift+Tab left the card at step " + step);
        }
        keyClick(Qt.Key_Escape);
        compare(card.shown, false);
        verify(grid.activeFocus);
        compare(GlobalStates.calendarOpen, true);

        keyClick(Qt.Key_Return);
        card.titleField.forceActiveFocus();
        keyClick(Qt.Key_I);
        keyClick(Qt.Key_Return);
        compare(lastCallOf("calendar.add").args.title, "i");
        answer(lastCallOf("calendar.add"), {
            id: "20:0"
        });
        compare(card.shown, false);
        verify(grid.activeFocus);

        const chip = chipOf(body.weekView, "7:1");
        chip.button.forceActiveFocus();
        keyClick(Qt.Key_Return);
        const dialog = body.eventDialog;
        compare(dialog.shown, true);
        compare(lastCallOf("calendar.get").args.id, "7:1");
        answer(lastCallOf("calendar.get"), {
            id: "7:1",
            event: "7",
            source: "local",
            feed: null,
            title: "Invented errand",
            location: "",
            notes: "",
            start_at: own.start_at,
            end_at: own.end_at,
            all_day: false,
            tz: null,
            rrule: null,
            repeats_text: null,
            reminders: [10],
            done_at: null,
            editable: true
        });
        compare(dialog.mode, "view");
        verify(inside(focusItem(), dialog.contentItem));
        for (let step = 0; step < 8; step++) {
            keyClick(Qt.Key_Tab);
            verify(inside(focusItem(), dialog.contentItem), "Tab left the dialog at step " + step);
        }
        keyClick(Qt.Key_Escape);
        compare(dialog.shown, false);
        verify(chip.button.activeFocus);
        compare(GlobalStates.calendarOpen, true);
        keyClick(Qt.Key_Escape);
        compare(GlobalStates.calendarOpen, false);
    }

    function test_addAndEditCalendarFromThePanel() {
        const work = Frames.feed({
            id: "work",
            label: "Invented work",
            slot: 0,
            status: "error",
            fetched_at: at(tc.today, 9, 10),
            error: {
                code: "fetch_failed",
                message: "the server answered 404"
            }
        });
        const club = Frames.feed({
            id: "club",
            label: "Invented club",
            slot: 5,
            status: "offline",
            fetched_at: at(tc.today, 11, 40)
        });
        const win = open({
            feeds: [work, club]
        });
        const body = win.body;
        const legend = body.feedLegend;
        const lines = [];
        for (let index = 0; index < body.statusRepeater.count; index++)
            lines.push(body.statusRepeater.itemAt(index));
        const errorLine = lines.find(line => line.text === "Invented work: the server answered 404. Its events are shown as of 09:10.");
        const offlineLine = lines.find(line => line.text === "Invented club is offline. Its events are shown as of 11:40.");
        verify(errorLine !== undefined && offlineLine !== undefined, JSON.stringify(lines.map(line => line.text)));
        compare(errorLine.kind, "error");
        compare(errorLine.actionText, "Edit calendar");
        compare(offlineLine.actionText, "Check now");
        offlineLine.action();
        compare(JSON.stringify(lastCallOf("calendar.refresh").args), JSON.stringify({
            feed: "club"
        }));
        verify(texts(legend).includes("Invented work, the server answered 404, as of 09:10"));
        verify(texts(legend).includes("Invented club, offline, as of 11:40"));

        legend.addButton.forceActiveFocus();
        clickItem(legend.addButton);
        compare(body.addCalendarDialog.shown, true);
        body.addCalendarDialog.added("Invented choir");
        body.addCalendarDialog.close();
        compare(body.addCalendarDialog.shown, false);
        verify(legend.addButton.activeFocus);
        verify(body.statusLines.some(line => line.text === "Added Invented choir."));

        const edit = [];
        collect(legend, item => item.Accessible.name === "Edit Invented club" && item.clicked !== undefined, edit);
        edit[0].forceActiveFocus();
        clickItem(edit[0]);
        compare(body.calendarEditDialog.shown, true);
        compare(body.calendarEditDialog.feed.id, "club");
        keyClick(Qt.Key_Escape);
        compare(body.calendarEditDialog.shown, false);
        verify(edit[0].activeFocus);
        compare(GlobalStates.calendarOpen, true);

        const errorNow = [];
        for (let index = 0; index < body.statusRepeater.count; index++)
            errorNow.push(body.statusRepeater.itemAt(index));
        errorNow.find(line => line.actionText === "Edit calendar").action();
        compare(body.calendarEditDialog.shown, true);
        compare(body.calendarEditDialog.feed.id, "work");
        keyClick(Qt.Key_Escape);

        const show = [];
        collect(legend, item => item.label !== undefined && item.label.startsWith("Invented club"), show);
        show[0].forceActiveFocus();
        clickItem(show[0]);
        compare(body.hidden.club, true);
        clickItem(show[0]);
        compare(body.hidden.club, false);
    }

    function test_windowKeys() {
        const own = event("7:1", "Invented errand", tc.today, 16, 17);
        const win = open({}, [own]);
        const body = win.body;
        const week = body.weekView;
        verify(week.grid.activeFocus);
        compare(week.activeIndex, 3);
        compare(week.activeHour, 14);
        keyClick(Qt.Key_Left);
        compare(week.activeIndex, 2);
        keyClick(Qt.Key_Up);
        compare(week.activeHour, 13);
        keyClick(Qt.Key_Home);
        compare(week.activeIndex, 0);
        keyClick(Qt.Key_Left);
        compare(week.activeIndex, 0);
        keyClick(Qt.Key_End);
        compare(week.activeIndex, 6);
        keyClick(Qt.Key_Right);
        compare(week.activeIndex, 6);
        keyClick(Qt.Key_Down);
        compare(week.activeHour, 14);
        for (let step = 0; step < 15; step++)
            keyClick(Qt.Key_Up);
        compare(week.activeHour, -1);
        compare(week.grid.Accessible.name, "Sun, 06/12, all day, free");

        keyClick(Qt.Key_X);
        keyClick(Qt.Key_Delete);
        keyClick(Qt.Key_U);
        compare(callsOf("calendar.set_done").length + callsOf("calendar.delete").length + callsOf("calendar.restore").length, 0);

        keyClick(Qt.Key_N);
        compare(body.day, "2026-12-10");
        keyClick(Qt.Key_T);
        compare(body.day, tc.today);
        compare(week.activeIndex, 3);
        keyClick(Qt.Key_PageDown);
        keyClick(Qt.Key_P);
        compare(body.day, tc.today);

        keyClick(Qt.Key_BracketLeft);
        compare(body.leftShown, false);
        keyClick(Qt.Key_BracketLeft);
        compare(body.leftShown, true);
        keyClick(Qt.Key_BracketRight);
        compare(body.rightShown, false);
        compare(Calendar.undatedShown, false);
        keyClick(Qt.Key_BracketRight);
        compare(body.rightShown, true);
        compare(Calendar.undatedShown, true);

        keyClick(Qt.Key_M, Qt.ShiftModifier);
        compare(JSON.stringify(lastCallOf("calendar.set_muted").args), JSON.stringify({
            muted: true
        }));
        compare(body.view, "week");

        const chip = chipOf(week, "7:1");
        chip.button.forceActiveFocus();
        keyClick(Qt.Key_Space);
        compare(JSON.stringify(lastCallOf("calendar.set_done").args), JSON.stringify({
            id: "7:1",
            done: true
        }));
        answer(lastCallOf("calendar.set_done"));
        chip.button.forceActiveFocus();
        keyClick(Qt.Key_Backspace);
        compare(lastCallOf("calendar.delete").args.id, "7:1");
        answer(lastCallOf("calendar.delete"), {
            undo: "token"
        });
        keyClick(Qt.Key_U);
        compare(JSON.stringify(lastCallOf("calendar.restore").args), JSON.stringify({
            undo: "token"
        }));

        keyClick(Qt.Key_A);
        compare(body.view, "agenda");
        keyClick(Qt.Key_W);
        compare(body.view, "week");
        keyClick(Qt.Key_M);
        compare(body.view, "month");
        verify(body.monthView.grid.activeFocus);
        compare(body.monthView.activeDay, tc.today);
        keyClick(Qt.Key_Right);
        compare(body.monthView.activeDay, "2026-12-04");
        keyClick(Qt.Key_Home);
        compare(body.monthView.activeDay, "2026-11-30");
        keyClick(Qt.Key_End);
        compare(body.monthView.activeDay, "2026-12-06");
        keyClick(Qt.Key_Down);
        compare(body.monthView.activeDay, "2026-12-13");

        keyClick(Qt.Key_W);
        verify(week.grid.activeFocus);
        week.show(tc.today, 10);
        keyClick(Qt.Key_Return);
        compare(body.card.shown, true);
        compare(body.card.day, tc.today);
        compare(body.card.from.minuteOfDay, 10 * 60);
        keyClick(Qt.Key_Escape);
        keyClick(Qt.Key_Left);
        keyClick(Qt.Key_C);
        compare(body.card.shown, true);
        compare(body.card.day, "2026-12-02");
        compare(body.card.from.minuteOfDay, 10 * 60);
        keyClick(Qt.Key_Escape);
        keyClick(Qt.Key_A);
        keyClick(Qt.Key_C);
        compare(body.view, "week");
        compare(body.card.day, tc.today);
        compare(body.card.from.minuteOfDay, 15 * 60);
        keyClick(Qt.Key_Escape);
        keyClick(Qt.Key_M);
        keyClick(Qt.Key_C);
        compare(body.card.day, tc.today);
        compare(body.card.allDay, true);
        keyClick(Qt.Key_Escape);
        keyClick(Qt.Key_W);

        chipOf(week, "7:1").button.forceActiveFocus();
        keyClick(Qt.Key_Return);
        compare(body.eventDialog.shown, true);
        compare(lastCallOf("calendar.get").args.id, "7:1");
        keyClick(Qt.Key_Escape);
        compare(body.eventDialog.shown, false);
        chipOf(week, "7:1").button.forceActiveFocus();
        keyClick(Qt.Key_E);
        compare(body.eventDialog.shown, true);
        answer(lastCallOf("calendar.get"), {
            id: "7:1",
            event: "7",
            source: "local",
            feed: null,
            title: "Invented errand",
            location: "",
            notes: "",
            start_at: own.start_at,
            end_at: own.end_at,
            all_day: false,
            tz: null,
            rrule: null,
            repeats_text: null,
            reminders: [10],
            done_at: null,
            editable: true
        });
        compare(body.eventDialog.mode, "edit");
        keyClick(Qt.Key_Escape);
        compare(body.eventDialog.shown, false);

        week.grid.forceActiveFocus();
        keyClick(Qt.Key_G);
        compare(body.datePicker.shown, true);
        body.datePicker.typed.text = "17/12/2026";
        body.datePicker.setDate();
        compare(body.datePicker.shown, false);
        compare(body.day, "2026-12-17");
        compare(week.activeDay, "2026-12-17");
        keyClick(Qt.Key_T);

        keyClick(Qt.Key_Escape);
        compare(GlobalStates.calendarOpen, false);
    }

    function test_deleteOfARepeatingOwnRowAsksThisOrAll() {
        const weekly = event("4:1796198400000", "Invented planning", tc.today, 9, 10, {
            event: "4",
            repeats: true
        });
        const win = open({}, [weekly]);
        const body = win.body;
        chipOf(body.weekView, weekly.id).button.forceActiveFocus();
        keyClick(Qt.Key_Delete);
        compare(callsOf("calendar.delete").length, 0);
        compare(body.eventDialog.shown, true);
        compare(body.eventDialog.mode, "choose");
        compare(body.eventDialog.choice, "delete");
        compare(body.eventDialog.row.id, weekly.id);
    }

    // Cutover 16 Task 6 round 3: the view defects of Task 7's step 3 crops.

    function test_undatedSegmentsKeepTheirOwnHeight() {
        const undated = [Frames.row({
                id: "5:0",
                title: "Invented errand"
            })];
        const win = open({}, [], undated);
        const panel = win.body.undatedPanel;
        answerLists([], undated);
        const segments = [];
        collect(panel, item => item.buttonText !== undefined && item.leftmost !== undefined, segments);
        compare(segments.map(each => each.buttonText), ["Open 1", "Done 0"]);
        for (const segment of segments)
            verify(Math.abs(segment.height - segment.implicitHeight) < 1, segment.buttonText + " is " + segment.height + " tall, its content " + segment.implicitHeight);
        verify(panel.items.height >= 2 * panel.items.itemAtIndex(0).height, "the list gets the panel's room: " + panel.items.height);
    }

    function refuseLists() {
        wait(0);
        for (const call of callsOf("calendar.list")) {
            if (call.answered)
                continue;
            call.answered = true;
            refuse(call, "disconnected", "");
        }
        settle();
    }

    function test_viewsClaimNothingPlannedOnlyWithAnAnswer() {
        Backend.up = false;
        feedTopic({});
        const win = createTemporaryObject(windowComponent, tc);
        GlobalStates.calendarOpen = true;
        refuseLists();
        const body = win.body;
        verify(texts(body).includes("Calendar is not running. Showing what it last sent."), JSON.stringify(texts(body)));
        for (const key of [Qt.Key_W, Qt.Key_M, Qt.Key_A]) {
            keyClick(key);
            refuseLists();
            const said = texts(body.currentView).filter(text => text.indexOf("othing planned") >= 0);
            compare(said, [], body.view + " while axon is down");
        }
        compare(texts(body.undatedPanel).filter(text => text.indexOf("No undated items") >= 0), [], "the undated panel while axon is down");
        Backend.up = true;
        answerLists([]);
        verify(texts(body.agendaView).includes("Nothing planned in the next 90 days. Press c to add an event."), "an answered empty range is nothing planned");
        Backend.up = true;
    }

    function test_loadingLineSitsUnderTheHeader() {
        // The singleton's data outlives earlier tests: the shell's first start has none.
        Calendar.topic._hasData = false;
        Calendar.topic._apply(Frames.frame("starting", null, null));
        const win = createTemporaryObject(windowComponent, tc);
        GlobalStates.calendarOpen = true;
        settle();
        const body = win.body;
        compare(body.loading, true);
        const heading = body.heading.mapToItem(body, 0, 0).y;
        verify(heading < 40, "the heading starts at " + heading);
        const found = [];
        collect(body, item => item.text === "Calendar is starting…" && item.visible, found);
        compare(found.length, 1);
        const line = found[0].mapToItem(body, 0, 0).y;
        verify(line - heading < 80, "the loading line is at " + line + ", the heading at " + heading);
    }

    function test_refusedFlashIsCopyAroundTheReason() {
        const row = event("1:1", "Invented gone", tc.today, 15, 16);
        const win = open({}, [row]);
        const body = win.body;
        body.act("tick", row, null);
        refuse(lastCallOf("calendar.set_done"), "not_found", "no such event");
        compare(body.flashLine.text, "Could not mark it done: no such event.");
        body.toggleMuted();
        refuse(lastCallOf("calendar.set_muted"), "timeout", "");
        compare(body.flashLine.text, "Could not mute all reminders: axon did not answer.");
    }

    Component {
        id: agendaComponent
        AgendaView {
            width: 1000
            height: 600
            day: "2026-12-05"
            today: "2026-12-05"
            now: tc.at("2026-12-05", 15, 45)
        }
    }

    // The stale row: a removed entry's delegate stayed drawn over the rows after it (StyledListView's
    // remove transition without animations).
    function test_agendaDrawsOnlyItsEntries() {
        const view = createTemporaryObject(agendaComponent, tc);
        const own = [event("1", "Invented a", "2026-12-05", 16, 17), event("3", "Invented c", "2026-12-06", 10, 11), event("4", "Invented d", "2026-12-08", 9, 10)];
        view.pageTotals = [0, 3, 0];
        view.pageRows = [[], own, []];
        wait(50);
        view.pageRows = [[], [], []];
        view.pageTotals = [0, 0, 0];
        wait(50);
        const daily = [];
        for (let index = 0; index < 90; index += 1) {
            const day = new Date(2026, 11, 5 + index);
            daily.push(Frames.row({
                id: "f" + index,
                title: "Invented nightly",
                start_at: day.getTime() + 2 * 3600000,
                end_at: day.getTime() + 3 * 3600000,
                source: "feed",
                feed: "work"
            }));
        }
        view.pageTotals = [0, 93, 0];
        view.pageRows = [[], own.concat(daily).sort((a, b) => a.start_at - b.start_at), []];
        wait(100);
        const ids = view.entries.map(entry => entry.id);
        const drawn = view.list.contentItem.children.filter(child => child.visible && child.modelData !== undefined).map(child => child.modelData.id);
        compare(drawn.filter(id => !ids.includes(id)), []);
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

    // The live Appearance.qml's families and sizes (Rubik and Material Symbols Rounded are the shell's
    // own fonts, installed with it), so a label and an icon measure as they do on screen: the fake's
    // one family draws an icon's name as text.
    function liveFont() {
        Appearance.font = {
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
        };
    }

    // Where `item` sits in `within`, to the hundredth of a pixel.
    function placeIn(item, within) {
        const point = item.mapToItem(within, 0, 0);
        return Math.round(point.x * 100) / 100 + "," + Math.round(point.y * 100) / 100;
    }

    // Google Calendar's header: Today, the arrows, then the title and its period. Every control stands
    // where it is whatever the title says: each month of a year (May the shortest name, September the
    // longest), each week's dates, each agenda page, and the three views between them.
    function test_headerControlsStandStillForEveryTitle() {
        liveFont();
        const win = open();
        const body = win.body;
        const controls = [body.todayButton, body.previousButton, body.nextButton, body.viewButtons, body.newEventButton, body.muteButton, body.closeButton];
        const place = () => JSON.stringify(controls.map(control => placeIn(control, body)));
        laidOut(body);
        const first = place();
        const seen = [];
        for (const [view, pages] of [["week", 10], ["month", 12], ["agenda", 3]]) {
            body.switchTo(view);
            answerLists([]);
            laidOut(body);
            for (let page = 0; page < pages; page++) {
                compare(place(), first, body.heading.text + " " + body.periodOf());
                seen.push(body.heading.text);
                clickItem(body.nextButton);
                answerLists([]);
                laidOut(body);
            }
        }
        verify(seen.indexOf("May 2027") >= 0 && seen.indexOf("September 2027") >= 0, JSON.stringify(seen));
        verify(body.todayButton.x < body.previousButton.x && body.nextButton.mapToItem(body, 0, 0).x < body.heading.mapToItem(body, 0, 0).x, "Today and the arrows lead the title");
    }

    // The mute button is as wide as its longer label, so muting moves nothing in the header.
    function test_mutingMovesNothingInTheHeader() {
        liveFont();
        const win = open();
        const body = win.body;
        const place = () => [body.newEventButton, body.muteButton, body.closeButton].map(control => placeIn(control, body) + " " + control.width).join(" ");
        laidOut(body);
        const unmuted = place();
        feedTopic({
            reminders: {
                muted: true,
                default_min: 10
            }
        });
        compare(body.muteButton.mainText, "Unmute all reminders");
        laidOut(body);
        compare(place(), unmuted);
    }

    // A day's date in the new-event card and the event dialog never moves All day beside it.
    function test_allDayStandsStillForAnyDate() {
        liveFont();
        const win = open();
        const body = win.body;
        body.openCard({
            day: "2026-12-09",
            hour: 15,
            allDay: false,
            rect: Qt.rect(200, 200, 120, 40)
        }, body.newEventButton);
        tryCompare(body.card, "shown", true);
        laidOut(body.card.card);
        const cardAt = placeIn(body.card.allDayBox, body.card.card);
        body.card.day = "2026-12-01";
        laidOut(body.card.card);
        verify(body.card.dayButton.width !== 0);
        compare(placeIn(body.card.allDayBox, body.card.card), cardAt, body.card.dayButton.buttonText);
        keyClick(Qt.Key_Escape);
        body.eventDialog.openNew({
            title: "Invented errand"
        }, body.newEventButton);
        tryCompare(body.eventDialog, "shown", true);
        const dialog = body.eventDialog.dayButton.parent.parent;
        body.eventDialog.day = "";
        laidOut(dialog);
        const dialogAt = placeIn(body.eventDialog.allDayBox, dialog);
        body.eventDialog.day = "2026-12-09";
        laidOut(dialog);
        compare(placeIn(body.eventDialog.allDayBox, dialog), dialogAt, body.eventDialog.dayButton.buttonText);
    }

    Component {
        id: foldComponent
        FoldLine {
            width: 600
            actionText: "Show later days"
        }
    }

    Component {
        id: busyComponent
        CalendarButton {
            buttonText: "Add calendar"
            busyText: "Adding…"
        }
    }

    Component {
        id: stripComponent
        NextUpCard {
            width: 900
            strip: true
        }
    }

    // A fold's link stands at the line's end whatever the fold says.
    function test_foldLinkStandsStillForAnyText() {
        const fold = createTemporaryObject(foldComponent, tc);
        const link = fold.children.find(child => child.Accessible.name === "Show later days");
        fold.text = "Showing 1/12 to 3/12.";
        laidOut(fold);
        const at = link.x;
        fold.text = "Showing Wednesday 30/12 to Thursday 31/12.";
        laidOut(fold);
        compare(link.x, at);
    }

    // A button with a busy text is as wide busy as idle, so going busy moves nothing beside it.
    function test_busyButtonKeepsItsWidth() {
        const button = createTemporaryObject(busyComponent, tc);
        laidOut(button);
        const idle = button.implicitWidth;
        button.busy = true;
        laidOut(button);
        compare(button.implicitWidth, idle);
    }

    // The strip's countdown ticking from minutes to hours never moves Snooze.
    function test_snoozeStandsStillAsTheCountdownTicks() {
        const strip = createTemporaryObject(stripComponent, tc);
        strip.row = event("7:1", "Invented review", tc.today, 15, 16, {
            reminded: true
        });
        strip.now = at(tc.today, 14, 51);
        const snooze = [];
        collect(strip, item => item.Accessible.name === "Snooze 10 min" && typeof item.clicked === "function", snooze);
        compare(snooze.length, 1);
        laidOut(strip);
        const minutes = placeIn(snooze[0], strip);
        strip.now = at(tc.today, 13, 49);
        laidOut(strip);
        verify(texts(strip).indexOf("in 1 h 11 min") >= 0, JSON.stringify(texts(strip)));
        compare(placeIn(snooze[0], strip), minutes);
    }

    // The two undated lists share the panel evenly: an open count that gains a digit moves neither.
    function test_undatedListsStandStillAsTheCountsGrow() {
        const nine = Array.from({
            length: 9
        }, (_, index) => Frames.row({
                id: "u" + index,
                title: "Invented chore " + index,
                start_at: null,
                end_at: null,
                done_at: null
            }));
        const win = open({}, [], nine);
        const body = win.body;
        const done = () => {
            const found = [];
            collect(body.undatedPanel, item => typeof item.buttonText === "string" && item.buttonText.startsWith("Done "), found);
            return found[0];
        };
        verify(done() !== undefined);
        laidOut(body.undatedPanel);
        const at = placeIn(done(), body.undatedPanel);
        verify(texts(body.undatedPanel).indexOf("Open 9") >= 0, JSON.stringify(texts(body.undatedPanel)));
        const ten = nine.concat([Frames.row({
                id: "u9",
                title: "Invented chore 9",
                start_at: null,
                end_at: null,
                done_at: null
            })]);
        feedTopic({
            undated: {
                rev: 2,
                count: 10
            }
        });
        answerLists([], ten);
        laidOut(body.undatedPanel);
        verify(texts(body.undatedPanel).indexOf("Open 10") >= 0, JSON.stringify(texts(body.undatedPanel)));
        compare(placeIn(done(), body.undatedPanel), at);
    }
}
