import QtQuick
import QtTest
import Quickshell.Io
import "cyberpunk.js" as Cyberpunk
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.lib.ui
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit

// iris's calendar window with this theme's pieces (CalendarWindow.qml) under the skin, over FakeAxon and
// the calendar golden: the week's gutter holds its hours in the mono and All day as a caption, whole; the
// New event card stands its cyan kicker over its title and keeps All day inside its edge.
TestCase {
    id: tc
    name: "CyberpunkCalendarWindow"
    when: windowShown
    visible: true
    width: 1600
    height: 900

    Component {
        id: windowComponent
        CalendarWindow {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.up = true;
        Axon.calls = [];
        Axon.serve("calendar");
    }

    function cleanup() {
        Popups.close("calendar_window");
    }

    function open() {
        const win = createTemporaryObject(windowComponent, tc);
        Popups.open("calendar_window");
        tryVerify(() => win.visible && win.body !== null);
        win.body.implicitWidth = 1560;
        win.body.implicitHeight = 820;
        wait(50);
        return win;
    }

    function laidOut(item) {
        const all = [item];
        for (let at = 0; at < all.length; at++) {
            waitForItemPolished(all[at]);
            for (const child of all[at].children)
                all.push(child);
        }
    }

    function test_theWeekGutterHoldsItsHoursAndAllDayWhole() {
        const body = open().body;
        laidOut(body.weekView);
        const allDay = findChild(body.weekView.allDay, "allDayLabel");
        compare(allDay.font.family, Type.deco);
        compare(allDay.font.capitalization, Font.AllUppercase);
        verify(allDay.contentWidth <= allDay.width, `All day is ${allDay.contentWidth} wide in ${allDay.width}`);
        const hours = body.weekView.hours.contentItem.children.filter(child => child.text !== undefined);
        compare(hours.length, 24);
        for (const hour of hours) {
            compare(hour.font.family, Type.mono);
            verify(hour.contentWidth <= hour.width, `${hour.text} is ${hour.contentWidth} wide in ${hour.width}`);
        }
        compare(body.weekView.timeGrid.x, body.weekView.allDay.gutter);
    }

    function test_theNewEventCardHasItsKickerAndKeepsAllDayInside() {
        const body = open().body;
        body.openCard({
            day: "2026-12-09",
            hour: 15,
            allDay: false,
            item: body,
            area: () => Qt.rect(200, 200, 120, 40)
        }, body.newEventButton);
        tryCompare(body.card, "shown", true);
        laidOut(body.card.card);
        const card = body.card.card;
        const kicker = card.children.length > 0 ? findKicker(card) : null;
        verify(kicker !== null, "no kicker in the card");
        compare(kicker.text, "Calendar · Mine");
        compare(kicker.color, Neon.label("cy"));
        const title = findTitle(card);
        verify(kicker.mapToItem(card, 0, kicker.height).y <= title.mapToItem(card, 0, 0).y, "the kicker stands over the title");
        const label = findChild(body.card.allDayBox, "label");
        let shown = label.parent;
        while (shown.contentY === undefined)
            shown = shown.parent;
        const end = label.mapToItem(shown, label.contentWidth, 0).x;
        verify(end <= shown.width, `All day ends at ${end}, past the card's ${shown.width}`);
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    function findKicker(card) {
        return descendants(card).find(child => child.text === "Calendar · Mine") ?? null;
    }

    function findTitle(card) {
        return descendants(card).find(child => child.text === "New event");
    }
}
