import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs
import qs.services
import qs.modules.calendar

// The date picker of the New event card (F41): a typed date that does not exist, or has the wrong
// shape, keeps the dialog open with copy.md's error under the box, the box described by it and focused,
// and the card's day unchanged; nothing rolls over or is clamped. Run through backend_tests.sh, with
// TZ=Europe/Stockholm.
TestCase {
    id: tc

    name: "DatePicker"
    width: 1280
    height: 800
    visible: true
    when: windowShown

    Item {
        id: host

        anchors.fill: parent
    }

    Component {
        id: cardComponent

        NewEventCard {
            parent: host
        }
    }

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Calendar.topic._apply(Frames.frame("ok", Frames.data(), null));
        failOnWarning(/.*/);
    }

    function find(item, matches) {
        if (matches(item))
            return item;
        for (const child of item.children) {
            const found = find(child, matches);
            if (found !== null)
                return found;
        }
        return null;
    }

    function openPicker() {
        const card = createTemporaryObject(cardComponent, tc);
        card.openAt({
            day: "2026-12-04",
            hour: 15,
            allDay: false,
            rect: Qt.rect(200, 200, 120, 40)
        }, host);
        tryCompare(card, "shown", true);
        compare(card.dayButton.buttonText, "Fri, 04/12");
        mouseClick(card.dayButton);
        tryCompare(card.datePicker, "shown", true);
        tryVerify(() => card.datePicker.month.grid.activeFocus);
        return card;
    }

    function typeAndSet(card, text) {
        const typed = card.datePicker.typed;
        typed.forceActiveFocus();
        typed.selectAll();
        for (const character of text)
            keyClick(character);
        compare(typed.text, text);
        const setDate = find(card.datePicker.contentItem, item => item.Accessible.name === "Set date" && item.visible);
        verify(setDate !== null, "the Set date button");
        mouseClick(setDate);
    }

    function verifyRefused(card, text) {
        const picker = card.datePicker;
        const message = "Enter the date as dd/mm/yyyy, for example 03/12/2026.";
        typeAndSet(card, text);
        verify(picker.shown, "the dialog stays open");
        compare(picker.error, message);
        const shown = find(picker.contentItem, item => item.text === message && item.visible && item !== picker.typed);
        verify(shown !== null, "the error is shown under the box");
        compare(picker.typed.Accessible.description, message);
        verify(picker.typed.activeFocus, "focus stays in the box");
        compare(picker.typed.text, text);
        compare(card.day, "2026-12-04");
        compare(card.dayButton.buttonText, "Fri, 04/12");
        verify(card.shown);
    }

    function test_31_02_2026_leavesTheDialogOpenWithTheErrorAndTheDayUnchanged() {
        verifyRefused(openPicker(), "31/02/2026");
    }

    function test_99_99_9999_same() {
        verifyRefused(openPicker(), "99/99/9999");
    }

    function test_29_02_2026_same() {
        verifyRefused(openPicker(), "29/02/2026");
    }

    function test_29_02_2028_setsTue29_02() {
        const card = openPicker();
        typeAndSet(card, "29/02/2028");
        tryCompare(card.datePicker, "shown", false);
        compare(card.datePicker.error, "");
        compare(card.day, "2028-02-29");
        compare(card.dayButton.buttonText, "Tue, 29/02");
        verify(card.shown, "the card stays open");
        tryVerify(() => card.dayButton.activeFocus, 1000, "focus returns to the Day button");
    }

    function test_wrongShapeShowsTheFormatError() {
        verifyRefused(openPicker(), "4 dec");
    }

    function test_miniMonthArrowsMoveInsideTheGridAndEnterPicks() {
        const card = openPicker();
        const month = card.datePicker.month;
        compare(month.activeDay, "2026-12-04");
        keyClick(Qt.Key_Right);
        compare(month.activeDay, "2026-12-05");
        keyClick(Qt.Key_Down);
        compare(month.activeDay, "2026-12-12");
        keyClick(Qt.Key_Up);
        compare(month.activeDay, "2026-12-05");
        keyClick(Qt.Key_Up);
        compare(month.activeDay, "2026-12-05", "Up in the grid's first week does nothing");
        for (let step = 0; step < 5; step++)
            keyClick(Qt.Key_Left);
        compare(month.activeDay, "2026-11-30");
        keyClick(Qt.Key_Left);
        compare(month.activeDay, "2026-11-30", "Left on the grid's first day does nothing");
        keyClick(Qt.Key_Return);
        compare(card.datePicker.typed.text, "30/11/2026");
        verify(card.datePicker.shown, "picking a day does not set it yet");
        compare(card.day, "2026-12-04");
        verify(find(card.datePicker.contentItem, item => item.text === "Mon, 30/11" && item.visible) !== null, "the large date follows");
        card.datePicker.typed.forceActiveFocus();
        keyClick(Qt.Key_Return);
        tryCompare(card.datePicker, "shown", false);
        compare(card.day, "2026-11-30");
    }
}
