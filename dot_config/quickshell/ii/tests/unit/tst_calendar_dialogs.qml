import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs
import qs.services
import qs.modules.calendar

// The calendar window's overlays over the real Calendar facade and the stand-in Backend: the New event
// card, the Event dialog, Add calendar and Edit calendar, each in the states the hand-off lists, with
// the exact calls they make. Titles are invented and links end in .invalid. Run it through
// backend_tests.sh, with TZ=Europe/Stockholm.
TestCase {
    id: tc

    name: "CalendarDialogs"
    width: 1280
    height: 800
    visible: true
    when: windowShown

    readonly property string plantedLink: "https://feeds.invalid/axon-c16-secret-link/basic.ics"
    readonly property var slot: ({
            day: "2026-12-04",
            hour: 15,
            allDay: false,
            rect: Qt.rect(200, 200, 120, 40)
        })

    Item {
        id: host

        anchors.fill: parent
    }

    Component {
        id: eventComponent

        EventDialog {
            parent: host
        }
    }

    Component {
        id: addComponent

        AddCalendarDialog {
            parent: host
        }
    }

    Component {
        id: editComponent

        CalendarEditDialog {
            parent: host
        }
    }

    TextInput {
        id: clipboardSource

        visible: false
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
        Backend.now = 1796385600000;
        Clipboard.currentId = "";
        Calendar.undoOffer = null;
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

    function shownText(root, text) {
        return find(root, item => item.text === text && item.visible && !("echoMode" in item));
    }

    function named(root, name) {
        return find(root, item => item.Accessible.name === name && item.visible);
    }

    // A control that just turned visible is placed at the layout's next polish, as a frame would.
    function press(item) {
        verify(item !== null, "the control is shown");
        waitForPolish(tc.Window.window);
        mouseClick(item);
    }

    function verifyFits(dialog) {
        waitForPolish(tc.Window.window);
        const flick = find(dialog.contentItem, item => "contentHeight" in item && "flicking" in item);
        const body = flick.contentItem.children[0];
        for (const child of body.children)
            verify(!child.visible || child.x + child.width <= flick.width + 0.5, "laid out inside the dialog: " + child);
    }

    function typeInto(field, text) {
        field.forceActiveFocus();
        field.selectAll();
        for (const character of text)
            keyClick(character);
    }

    function lastCall() {
        return Backend.calls[Backend.calls.length - 1];
    }

    function answer(call, result) {
        call.done({
            ok: true,
            result: result
        });
    }

    function refuse(call, code, message, reason, field) {
        const error = {
            code: code,
            message: message
        };
        if (reason !== undefined)
            error.details = {
                reason: reason
            };
        if (field !== undefined)
            error.details = {
                field: field
            };
        call.done({
            ok: false,
            error: error
        });
    }

    function openCard(slot) {
        const card = createTemporaryObject(cardComponent, tc);
        card.openAt(slot ?? tc.slot, host);
        tryCompare(card, "shown", true);
        return card;
    }

    function chooseReminder(card, text) {
        press(card.reminderField.face);
        tryCompare(card.reminderField.choices, "visible", true);
        press(named(card.reminderField.choices.contentItem, text));
        tryCompare(card.reminderField.choices, "visible", false);
    }

    function test_newEventCardDefault() {
        const card = openCard();
        verify(card.modal, "modal");
        verify(!card.dim, "no scrim");
        tryVerify(() => card.titleField.activeFocus, 1000, "focus on Title");
        compare(card.title, "");
        compare(card.day, "2026-12-04");
        compare(card.allDay, false);
        compare(card.dayButton.buttonText, "Fri, 04/12");
        compare([card.from.hoursBox.text, card.from.minutesBox.text], ["15", "00"]);
        compare([card.to.hoursBox.text, card.to.minutesBox.text], ["16", "00"]);
        compare(card.reminderField.currentText, "10 min before");
        compare(shownText(card.contentItem, "Reminder: None. This event will not notify you."), null);
        compare(card.saveButton.Accessible.name, "Save event");
        verify(named(card.contentItem, "Cancel") !== null);
        verify(named(card.contentItem, "Edit details") !== null);
        compare(card.card.y, 200 + 40 + 8);
        compare(card.card.x, 200);
        compare(Backend.calls, []);
    }

    function test_newEventCardNoReminder() {
        const card = openCard();
        chooseReminder(card, "None");
        compare(card.reminderField.currentText, "None");
        verify(shownText(card.contentItem, "Reminder: None. This event will not notify you.") !== null);
        typeInto(card.titleField, "Invented climbing");
        press(card.saveButton);
        compare(lastCall().method, "calendar.add");
        compare(lastCall().args.reminders, []);
    }

    function test_newEventCardBusy() {
        const card = openCard();
        typeInto(card.titleField, "Invented climbing");
        press(card.saveButton);
        compare(Backend.calls.length, 1);
        verify(card.saveButton.busy);
        compare(card.saveButton.Accessible.name, "Saving…");
        verify(shownText(card.saveButton, "Saving…") !== null);
        press(card.saveButton);
        keyClick(Qt.Key_Return);
        compare(Backend.calls.length, 1);
        verify(card.shown);
    }

    function test_newEventCardError() {
        const card = openCard();
        press(card.saveButton);
        verify(shownText(card.contentItem, "Enter a title.") !== null);
        compare(card.titleField.Accessible.description, "Enter a title.");
        verify(card.titleField.activeFocus);
        compare(Backend.calls, []);

        typeInto(card.titleField, "Invented climbing");
        compare(shownText(card.contentItem, "Enter a title."), null);
        typeInto(card.from.hoursBox, "25");
        verify(card.from.hoursBox.marked);
        verify(shownText(card.contentItem, "Enter the time as hh:mm, for example 15:00.") !== null);
        press(card.saveButton);
        verify(card.from.hoursBox.activeFocus);
        compare(Backend.calls, []);

        typeInto(card.from.hoursBox, "15");
        typeInto(card.to.hoursBox, "14");
        press(card.saveButton);
        verify(shownText(card.contentItem, "The end must be after the start.") !== null);
        verify(card.to.hoursBox.activeFocus);
        compare(Backend.calls, []);
        verify(card.shown);
    }

    function test_newEventCardRefused() {
        const card = openCard();
        typeInto(card.titleField, "Invented climbing");
        press(card.saveButton);
        refuse(lastCall(), "conflict", "the calendar store is full", "store_full");
        verify(card.shown, "the card stays open");
        verify(shownText(card.contentItem, "Could not save: the calendar is full. Your changes are still here.") !== null);
        compare(card.title, "Invented climbing");
        verify(!card.saveButton.busy, "nothing stays busy");
        compare(card.saveButton.Accessible.name, "Save event");
    }

    function test_newEventCardSaveSendsAddWithItsExactArgs_data() {
        return [
            {
                tag: "timed, the slot's hour",
                allDay: false,
                to: "",
                args: {
                    title: "Invented climbing",
                    start_at: 1796392800000,
                    end_at: 1796396400000,
                    reminders: [10]
                }
            },
            {
                tag: "To 00:00 is the end of the day",
                allDay: false,
                to: "00",
                args: {
                    title: "Invented climbing",
                    start_at: 1796392800000,
                    end_at: 1796425200000,
                    reminders: [10]
                }
            },
            {
                tag: "all day",
                allDay: true,
                to: "",
                args: {
                    title: "Invented climbing",
                    date: "2026-12-04",
                    reminders: [10]
                }
            }
        ];
    }

    function test_newEventCardSaveSendsAddWithItsExactArgs(row) {
        const card = openCard();
        typeInto(card.titleField, "  Invented climbing ");
        if (row.to !== "")
            typeInto(card.to.hoursBox, row.to);
        if (row.allDay)
            press(card.allDayBox);
        compare(card.allDay, row.allDay);
        card.titleField.forceActiveFocus();
        keyClick(Qt.Key_Return);
        compare(Backend.calls.length, 1);
        compare(lastCall().method, "calendar.add");
        compare(lastCall().args, row.args);
        answer(lastCall(), {
            id: "41"
        });
        tryCompare(card, "shown", false);
        compare(card.title, "");
        verify(host.activeFocus, "focus back on the opener");
    }

    function test_newEventCardOutsidePressMovesItToAFreeSlotOrCloses() {
        const card = openCard();
        const asked = [];
        card.slotAt = point => {
            asked.push([point.x, point.y]);
            return point.x > 900 ? {
                day: "2026-12-05",
                hour: 9,
                allDay: false,
                rect: Qt.rect(900, 300, 120, 40)
            } : null;
        };
        typeInto(card.titleField, "Invented climbing");
        mousePress(host, 950, 320);
        mouseRelease(host, 950, 320);
        compare(asked, [[950, 320]]);
        verify(card.shown, "moved, still open");
        compare(card.day, "2026-12-05");
        compare(card.title, "");
        compare([card.from.hoursBox.text, card.to.hoursBox.text], ["09", "10"]);
        compare(card.card.y, 300 + 40 + 8);
        tryVerify(() => card.titleField.activeFocus);

        mousePress(host, 50, 700);
        mouseRelease(host, 50, 700);
        tryCompare(card, "shown", false);
        verify(host.activeFocus, "focus back on the opener");
        compare(Backend.calls, []);
    }

    function test_newEventCardEscClosesThePickerFirst() {
        const card = openCard();
        press(card.dayButton);
        tryCompare(card.datePicker, "shown", true);
        keyClick(Qt.Key_Escape);
        tryCompare(card.datePicker, "shown", false);
        verify(card.shown, "the card stays open");
        tryVerify(() => card.dayButton.activeFocus);
        keyClick(Qt.Key_Escape);
        tryCompare(card, "shown", false);
        verify(host.activeFocus);
    }

    function getReply(fields) {
        return Object.assign({
            id: "7:1796392800000",
            event: "7",
            source: "local",
            feed: null,
            title: "Invented dentist",
            location: "Invented street 1",
            notes: "Bring the invented card",
            start_at: 1796392800000,
            end_at: 1796396400000,
            all_day: false,
            tz: "Europe/Stockholm",
            rrule: null,
            repeats_text: null,
            reminders: [10],
            done_at: null,
            editable: true
        }, fields ?? {});
    }

    function eventRow(fields) {
        return Frames.row(Object.assign({
            id: "7:1796392800000",
            title: "Invented dentist",
            start_at: 1796392800000,
            end_at: 1796396400000,
            reminder: true
        }, fields ?? {}));
    }

    function openEvent(row, editing, reply) {
        const dialog = createTemporaryObject(eventComponent, tc);
        dialog.openEvent(row, host, editing);
        tryCompare(dialog, "shown", true);
        compare(lastCall().method, "calendar.get");
        compare(lastCall().args, {
            id: row.id
        });
        if (reply !== undefined)
            answer(lastCall(), reply);
        return dialog;
    }

    function flickOf(dialog) {
        return find(dialog.contentItem, item => "contentHeight" in item && "flicking" in item);
    }

    function test_eventDialogLoading() {
        const dialog = openEvent(eventRow(), false);
        compare(dialog.mode, "loading");
        compare(dialog.headingText.text, "Invented dentist");
        verify(shownText(dialog.contentItem, "Loading event…") !== null);
        tryVerify(() => named(dialog.contentItem, "Close")?.activeFocus ?? false, 1000, "focus on Close");
        compare(named(dialog.contentItem, "Edit event"), null);
        const get = lastCall();
        press(named(dialog.contentItem, "Close"));
        tryCompare(dialog, "shown", false);
        verify(host.activeFocus, "focus back on the opener");
        answer(get, getReply());
        compare(dialog.event, null);
        compare(dialog.shown, false);
    }

    function test_eventDialogDefault() {
        const dialog = openEvent(eventRow(), false, getReply());
        compare(dialog.mode, "view");
        compare(dialog.headingText.text, "Invented dentist");
        for (const text of ["Fri, 04/12, 15:00 to 16:00", "Does not repeat", "10 min before", "Invented street 1", "Bring the invented card", "From My events"])
            verify(shownText(dialog.contentItem, text) !== null, text);
        verify(named(dialog.contentItem, "Mark Invented dentist done") !== null, "the check circle");
        verify(named(dialog.contentItem, "Delete event") !== null);
        verify(named(dialog.contentItem, "Close") !== null);
        tryVerify(() => named(dialog.contentItem, "Edit event")?.activeFocus ?? false, 1000, "focus on Edit event");
        const flick = flickOf(dialog);
        tryVerify(() => flick.height >= flick.contentHeight, 1000, "the dialog grew from loading to the event");
        verifyFits(dialog);
    }

    function test_eventDialogEditing() {
        const dialog = openEvent(eventRow(), true, getReply());
        compare(dialog.mode, "edit");
        tryVerify(() => dialog.titleField.activeFocus, 1000, "focus on Title");
        compare(dialog.titleField.text, "Invented dentist");
        compare(dialog.dayButton.buttonText, "Fri, 04/12");
        compare([dialog.from.hoursBox.text, dialog.from.minutesBox.text, dialog.to.hoursBox.text, dialog.to.minutesBox.text], ["15", "00", "16", "00"]);
        compare(dialog.repeatField.currentText, "Does not repeat");
        verifyFits(dialog);
        compare(dialog.reminders, [10]);
        compare(dialog.placeField.text, "Invented street 1");
        compare(dialog.notesField.text, "Bring the invented card");
        verify(named(dialog.contentItem, "Remove reminder") !== null);
        verify(named(dialog.contentItem, "Add reminder") !== null);
        verify(named(dialog.contentItem, "Cancel") !== null);
        typeInto(dialog.titleField, "Invented dentist moved");
        press(named(dialog.contentItem, "Save changes"));
        compare(lastCall().method, "calendar.update");
        compare(lastCall().args, {
            id: "7:1796392800000",
            title: "Invented dentist moved"
        });
        answer(lastCall(), {
            id: "7"
        });
        tryCompare(dialog, "shown", false);
        compare(Calendar.undoOffer, null, "a new title alone moves nothing, so nothing to undo");
    }

    function pickDay(dialog, typed) {
        press(dialog.dayButton);
        tryCompare(dialog.datePicker, "shown", true);
        typeInto(dialog.datePicker.typed, typed);
        press(named(dialog.datePicker.contentItem, "Set date"));
        tryCompare(dialog.datePicker, "shown", false);
    }

    function test_eventDialogGivingADayOffersUndo_data() {
        return [
            {
                tag: "an undated item gets a day",
                reply: {
                    id: "5:0",
                    event: "5",
                    title: "Invented errand",
                    location: "",
                    notes: "",
                    start_at: null,
                    end_at: null,
                    tz: null,
                    reminders: []
                },
                typed: "05/12/2026",
                sent: {
                    start_at: new Date(2026, 11, 5, 16, 0).getTime(),
                    end_at: new Date(2026, 11, 5, 17, 0).getTime()
                },
                text: "Moved \"Invented errand\" to Sat, 05/12.",
                previous: {
                    date: null,
                    start_at: null
                }
            },
            {
                tag: "an event moves to another day",
                reply: {},
                typed: "07/12/2026",
                sent: {
                    start_at: new Date(2026, 11, 7, 15, 0).getTime(),
                    end_at: new Date(2026, 11, 7, 16, 0).getTime()
                },
                text: "Moved \"Invented dentist\" to Mon, 07/12.",
                previous: {
                    start_at: 1796392800000,
                    end_at: 1796396400000
                }
            }
        ];
    }

    function test_eventDialogGivingADayOffersUndo(row) {
        const reply = getReply(row.reply);
        const dialog = openEvent(eventRow({
            id: reply.id,
            title: reply.title,
            start_at: reply.start_at,
            end_at: reply.end_at
        }), true, reply);
        pickDay(dialog, row.typed);
        press(named(dialog.contentItem, "Save changes"));
        compare(lastCall().method, "calendar.update");
        compare(lastCall().args.id, reply.id);
        compare([lastCall().args.start_at, lastCall().args.end_at], [row.sent.start_at, row.sent.end_at]);
        compare(Calendar.undoOffer, null, "no Undo before the engine answers");
        answer(lastCall(), {
            id: reply.event
        });
        tryCompare(dialog, "shown", false);
        verify(Calendar.undoOffer !== null, "the Undo snackbar's offer");
        compare(Calendar.undoOffer.text, row.text);
        Calendar.undo(null);
        compare(lastCall().method, "calendar.update");
        compare(lastCall().args, Object.assign({
            id: reply.event
        }, row.previous));
    }

    function test_eventDialogReadOnlyFeedNeedsNeitherRruleNorRepeatsText() {
        Calendar.topic._apply(Frames.frame("ok", Frames.data({
            feeds: [Frames.feed({
                    id: "work",
                    label: "Invented work"
                })]
        }), null));
        const reply = getReply({
            id: "9:1796392800000",
            event: "9",
            source: "feed",
            feed: "work",
            title: "Invented review",
            location: "",
            notes: "",
            tz: null,
            reminders: [],
            editable: false
        });
        verify(reply.rrule === null && reply.repeats_text === null);
        const dialog = openEvent(eventRow({
            id: "9:1796392800000",
            source: "feed",
            feed: "work",
            title: "Invented review"
        }), true, reply);
        compare(dialog.mode, "view");
        verify(shownText(dialog.contentItem, "From Invented work. Read-only: change it where it comes from.") !== null);
        verify(shownText(dialog.contentItem, "Fri, 04/12, 15:00 to 16:00") !== null);
        compare(shownText(dialog.contentItem, "Does not repeat"), null);
        compare(named(dialog.contentItem, "Edit event"), null);
        compare(named(dialog.contentItem, "Delete event"), null);
        compare(named(dialog.contentItem, "Mark Invented review done"), null);
        tryVerify(() => named(dialog.contentItem, "Close")?.activeFocus ?? false, 1000, "focus on Close");
        keyClick(Qt.Key_Return);
        tryCompare(dialog, "shown", false);
        compare(Backend.calls.length, 1);
    }

    function test_eventDialogThisOrAllForChange_data() {
        return [
            {
                tag: "this event only",
                pick: "This event only",
                scope: "occurrence"
            },
            {
                tag: "all events in the series",
                pick: "All events in the series",
                scope: "event"
            }
        ];
    }

    function test_eventDialogThisOrAllForChange(row) {
        const dialog = openEvent(eventRow({
            id: "8:1796392800000",
            title: "Invented standup",
            repeats: true
        }), true, getReply({
            id: "8:1796392800000",
            event: "8",
            title: "Invented standup",
            rrule: "FREQ=WEEKLY",
            repeats_text: "Every week"
        }));
        compare(dialog.repeatField.currentText, "Every week");
        typeInto(dialog.titleField, "Invented standup, longer");
        press(named(dialog.contentItem, "Save changes"));
        compare(Backend.calls.length, 1);
        compare(dialog.mode, "choose");
        verify(shownText(dialog.contentItem, "Change which events? \"Invented standup\" repeats.") !== null);
        tryVerify(() => named(dialog.contentItem, "This event only")?.activeFocus ?? false, 1000, "focus on the chosen radio");
        verify(named(dialog.contentItem, "This event only").checked);
        press(named(dialog.contentItem, row.pick));
        press(named(dialog.contentItem, "Save changes"));
        compare(lastCall().method, "calendar.update");
        compare(lastCall().args, {
            id: "8:1796392800000",
            scope: row.scope,
            title: "Invented standup, longer"
        });
        answer(lastCall(), {
            id: "8"
        });
        tryCompare(dialog, "shown", false);
    }

    function test_eventDialogThisOrAllForDelete_data() {
        return [
            {
                tag: "this event only",
                pick: "This event only",
                scope: "occurrence",
                text: "Deleted this event of \"Invented standup\"."
            },
            {
                tag: "all events in the series",
                pick: "All events in the series",
                scope: "event",
                text: "Deleted all events of \"Invented standup\"."
            }
        ];
    }

    function test_eventDialogThisOrAllForDelete(row) {
        const dialog = createTemporaryObject(eventComponent, tc);
        const series = eventRow({
            id: "8:1796392800000",
            title: "Invented standup",
            repeats: true
        });
        dialog.openDelete(series, host);
        tryCompare(dialog, "shown", true);
        compare(dialog.mode, "choose");
        verify(shownText(dialog.contentItem, "Delete which events? \"Invented standup\" repeats.") !== null);
        verifyFits(dialog);
        tryVerify(() => named(dialog.contentItem, "This event only")?.activeFocus ?? false, 1000, "focus on the chosen radio");
        compare(Backend.calls, []);
        press(named(dialog.contentItem, row.pick));
        press(named(dialog.contentItem, "Delete event"));
        compare(lastCall().method, "calendar.delete");
        compare(lastCall().args, {
            id: "8:1796392800000",
            scope: row.scope
        });
        answer(lastCall(), {
            undo: "0123456789abcdef0123456789abcdef"
        });
        tryCompare(dialog, "shown", false);
        compare(Calendar.undoOffer.text, row.text);
        verify(host.activeFocus, "focus back on the opener");
    }

    function test_eventDialogDeleteOfARepeatingEventAsksThisOrAll() {
        const dialog = openEvent(eventRow({
            id: "8:1796392800000",
            title: "Invented standup",
            repeats: true
        }), false, getReply({
            id: "8:1796392800000",
            event: "8",
            title: "Invented standup",
            rrule: "FREQ=WEEKLY",
            repeats_text: "Every week"
        }));
        verify(shownText(dialog.contentItem, "Every week") !== null);
        press(named(dialog.contentItem, "Delete event"));
        compare(dialog.mode, "choose");
        compare(Backend.calls.length, 1);
        keyClick(Qt.Key_Escape);
        compare(dialog.mode, "view");
        verify(dialog.shown);
    }

    function test_eventDialogNotFound() {
        const dialog = openEvent(eventRow(), false);
        refuse(lastCall(), "not_found", "no such event");
        compare(dialog.mode, "missing");
        compare(dialog.headingText.text, "Event not found");
        verify(shownText(dialog.contentItem, "That event no longer exists. It may have been deleted.") !== null);
        compare(named(dialog.contentItem, "Edit event"), null);
        tryVerify(() => named(dialog.contentItem, "Close")?.activeFocus ?? false, 1000, "focus on Close");
    }

    function test_eventDialogError() {
        const dialog = openEvent(eventRow(), true, getReply());
        typeInto(dialog.titleField, "");
        dialog.titleField.clear();
        press(named(dialog.contentItem, "Save changes"));
        verify(shownText(dialog.contentItem, "Enter a title.") !== null);
        compare(dialog.titleField.Accessible.description, "Enter a title.");
        verify(dialog.titleField.activeFocus);
        compare(Backend.calls.length, 1);
        verify(dialog.shown);
    }

    function test_eventDialogRefused() {
        const dialog = openEvent(eventRow(), true, getReply());
        typeInto(dialog.titleField, "Invented dentist moved");
        press(named(dialog.contentItem, "Save changes"));
        refuse(lastCall(), "timeout", "");
        verify(dialog.shown, "the editor stays open");
        compare(dialog.mode, "edit");
        verify(shownText(dialog.contentItem, "Could not save: axon did not answer. Your changes are still here.") !== null);
        compare(dialog.titleField.text, "Invented dentist moved");
        verify(!named(dialog.contentItem, "Save changes").busy, "nothing stays busy");
    }

    function verifyLinkHidden(dialog) {
        let inputs = 0;
        const walk = item => {
            if ("echoMode" in item && item.text === tc.plantedLink) {
                inputs += 1;
                verify(item.echoMode === TextInput.Password, "the link's box shows dots");
                verify(!item.displayText.includes("secret-link"), "its shown text is dots");
            } else if (typeof item.text === "string") {
                verify(!item.text.includes("secret-link"), "no text holds the link");
            }
            verify(!String(item.Accessible.name).includes("secret-link"), "no accessible name holds the link");
            verify(!String(item.Accessible.description).includes("secret-link"), "no accessible description holds the link");
            for (const child of item.children)
                walk(child);
        };
        walk(dialog.contentItem);
        return inputs;
    }

    function openAdd() {
        const dialog = createTemporaryObject(addComponent, tc);
        dialog.open(host);
        tryCompare(dialog, "shown", true);
        tryVerify(() => dialog.nameField.activeFocus, 1000, "focus on Name");
        return dialog;
    }

    function fillAdd(dialog) {
        typeInto(dialog.nameField, "Invented football");
        typeInto(dialog.linkField, tc.plantedLink);
        verify(dialog.linkField.text === tc.plantedLink, "the link is in its box");
    }

    function test_addCalendarLinkFieldIsMaskedAndClearedAfterSuccess() {
        const dialog = openAdd();
        compare(dialog.linkField.echoMode, TextInput.Password);
        compare(dialog.linkField.Accessible.name, "Link (hidden as you type)");
        verify(shownText(dialog.contentItem, "Paste the calendar's private link. The link must start with https://") !== null);
        fillAdd(dialog);
        compare(verifyLinkHidden(dialog), 1);
        const added = [];
        verifyFits(dialog);
        dialog.added.connect(name => added.push(name));
        press(named(dialog.contentItem, "Add calendar"));
        compare(Backend.calls.length, 1);
        compare(lastCall().method, "calendar.subscribe");
        compare(Object.keys(lastCall().args).sort(), ["link", "name"]);
        verify(lastCall().args.link === tc.plantedLink, "the link is sent as typed");
        compare(lastCall().args.name, "Invented football");
        verify(shownText(dialog.contentItem, "Checking the link…") !== null);
        verify(named(dialog.contentItem, "Adding…") !== null, "Add calendar is busy");
        compare(verifyLinkHidden(dialog), 1);
        answer(lastCall(), {
            feed: "football"
        });
        tryCompare(dialog, "shown", false);
        compare(added, ["Invented football"]);
        verify(dialog.linkField.text === "", "the link is cleared");
        compare(dialog.nameField.text, "");
        compare(verifyLinkHidden(dialog), 0);
        verify(host.activeFocus, "focus back on the opener");
    }

    function test_addCalendarSendsTheClipboardIdSeenAtThePaste() {
        const dialog = openAdd();
        typeInto(dialog.nameField, "Invented football");
        clipboardSource.text = tc.plantedLink;
        clipboardSource.selectAll();
        clipboardSource.copy();
        clipboardSource.text = "";
        Clipboard.currentId = "41";
        dialog.linkField.forceActiveFocus();
        keySequence(StandardKey.Paste);
        verify(dialog.linkField.text === tc.plantedLink, "the paste landed");
        Clipboard.currentId = "42";
        press(named(dialog.contentItem, "Add calendar"));
        compare(lastCall().method, "calendar.subscribe");
        compare(lastCall().args.clipboard_id, "41");
        verify(lastCall().args.link === tc.plantedLink, "the pasted link is sent");
        compare(verifyLinkHidden(dialog), 1);
    }

    function test_addCalendarErrorsShowTheReasonAndKeepTheDialog_data() {
        return [
            {
                tag: "offline",
                code: "unavailable",
                message: "the machine is offline",
                reason: "offline",
                line: "You are offline. Connect, then add the calendar. Your name and link are still here.",
                fields: true
            },
            {
                tag: "fetch_failed",
                code: "fetch_failed",
                message: "the server answered 404",
                reason: undefined,
                line: "Could not add it: the server answered 404. Your name and link are still here.",
                fields: true
            },
            {
                tag: "too_many_feeds",
                code: "conflict",
                message: "there are 8 calendars already",
                reason: "too_many_feeds",
                line: "No room for another calendar. Remove one first.",
                fields: false
            },
            {
                tag: "name taken",
                code: "invalid_args",
                message: "another calendar already has this name",
                reason: undefined,
                field: "name",
                line: "A calendar named \"Invented football\" already exists. Choose another name.",
                fields: true
            },
            {
                tag: "a bad link under a taken name",
                code: "invalid_args",
                message: "the link is not a valid address",
                reason: undefined,
                field: "link",
                line: "Could not add it: the link is not a valid address. Your name and link are still here.",
                fields: true
            }
        ];
    }

    function test_addCalendarErrorsShowTheReasonAndKeepTheDialog(row) {
        Calendar.topic._apply(Frames.frame("ok", Frames.data({
            feeds: [Frames.feed({
                    id: "football",
                    label: "Invented football"
                })]
        }), null));
        const dialog = openAdd();
        fillAdd(dialog);
        press(named(dialog.contentItem, "Add calendar"));
        refuse(lastCall(), row.code, row.message, row.reason, row.field);
        verify(dialog.shown, "the dialog stays open");
        verify(shownText(dialog.contentItem, row.line) !== null, "the reason is shown");
        compare(verifyLinkHidden(dialog), 1);
        verify(dialog.linkField.text === tc.plantedLink, "the link is kept");
        compare(dialog.nameField.text, "Invented football");
        compare(dialog.nameField.visible, row.fields);
        compare(named(dialog.contentItem, "Adding…"), null);
        compare(named(dialog.contentItem, "Add calendar") !== null, row.fields);
        if (!row.fields)
            tryVerify(() => named(dialog.contentItem, "Cancel")?.activeFocus ?? false, 1000, "focus on Cancel");
        press(named(dialog.contentItem, "Cancel"));
        tryCompare(dialog, "shown", false);
        verify(dialog.linkField.text === "", "the link is cleared on Cancel too");
    }

    function test_addCalendarChecksItsOwnFields() {
        const dialog = openAdd();
        typeInto(dialog.linkField, "http://feeds.invalid/x.ics");
        press(named(dialog.contentItem, "Add calendar"));
        verify(shownText(dialog.contentItem, "Enter a name.") !== null);
        verify(shownText(dialog.contentItem, "The link must start with https://") !== null);
        compare(dialog.linkField.Accessible.description, "The link must start with https://");
        verify(dialog.nameField.activeFocus);
        compare(Backend.calls, []);
    }

    function test_editDialogRenamesChecksAndRemovesWithConfirm() {
        const work = Frames.feed({
            id: "work",
            label: "Invented work",
            checked_at: 1796385720000
        });
        Calendar.topic._apply(Frames.frame("ok", Frames.data({
            feeds: [work, Frames.feed({
                    id: "holidays",
                    label: "Invented holidays",
                    slot: 6
                })]
        }), null));
        const dialog = createTemporaryObject(editComponent, tc);
        dialog.open(work, host);
        tryCompare(dialog, "shown", true);
        compare(dialog.headingText.text, "Edit Invented work");
        tryVerify(() => dialog.nameField.activeFocus, 1000, "focus on Name");
        compare(dialog.nameField.text, "Invented work");
        verify(shownText(dialog.contentItem, "Status: ok, as of 13:02") !== null);
        verifyFits(dialog);

        press(named(dialog.contentItem, "Check now"));
        compare(lastCall().method, "calendar.refresh");
        compare(lastCall().args, {
            feed: "work"
        });
        refuse(lastCall(), "timeout", "");
        verify(shownText(dialog.contentItem, "Could not check it now: axon did not answer.") !== null);
        verify(dialog.shown);

        typeInto(dialog.nameField, "Invented holidays");
        press(named(dialog.contentItem, "Save name"));
        compare(lastCall().method, "calendar.rename");
        compare(lastCall().args, {
            feed: "work",
            name: "Invented holidays"
        });
        refuse(lastCall(), "invalid_args", "the feed is not a calendar key", undefined, "feed");
        verify(shownText(dialog.contentItem, "A calendar named \"Invented holidays\" already exists. Choose another name.") === null, "only a refusal naming the name says it is taken");
        compare(dialog.nameError, "");
        press(named(dialog.contentItem, "Save name"));
        refuse(lastCall(), "invalid_args", "another calendar already has this name", undefined, "name");
        verify(shownText(dialog.contentItem, "A calendar named \"Invented holidays\" already exists. Choose another name.") !== null);
        compare(dialog.nameField.Accessible.description, "A calendar named \"Invented holidays\" already exists. Choose another name.");
        verify(dialog.shown);

        press(named(dialog.contentItem, "Remove calendar"));
        compare(dialog.headingText.text, "Remove Invented work?");
        verify(shownText(dialog.contentItem, "Remove \"Invented work\"? Its events disappear from here and its saved link is deleted. To bring it back, paste the link again.") !== null);
        tryVerify(() => named(dialog.contentItem, "Keep calendar")?.activeFocus ?? false, 1000, "focus on Keep calendar");
        verifyFits(dialog);
        press(named(dialog.contentItem, "Keep calendar"));
        compare(dialog.headingText.text, "Edit Invented work");
        const calls = Backend.calls.length;
        press(named(dialog.contentItem, "Remove calendar"));
        compare(Backend.calls.length, calls, "the first Remove only asks");
        press(named(dialog.contentItem, "Remove calendar"));
        compare(lastCall().method, "calendar.unsubscribe");
        compare(lastCall().args, {
            feed: "work",
            confirm: true
        });
        answer(lastCall(), null);
        tryCompare(dialog, "shown", false);

        dialog.open(work, host);
        tryCompare(dialog, "shown", true);
        typeInto(dialog.nameField, "Invented job");
        keyClick(Qt.Key_Return);
        compare(lastCall().args, {
            feed: "work",
            name: "Invented job"
        });
        answer(lastCall(), null);
        tryCompare(dialog, "shown", false);
        verify(host.activeFocus, "focus back on the opener");
    }

    function test_timeFieldTakesDigitsMovesOnAndSteps() {
        const card = openCard();
        const hours = card.from.hoursBox;
        const minutes = card.from.minutesBox;
        hours.forceActiveFocus();
        hours.selectAll();
        keyClick("a");
        keyClick("0");
        compare(hours.text, "0");
        verify(hours.activeFocus, "one digit stays");
        keyClick("9");
        compare(hours.text, "09");
        verify(minutes.activeFocus, "two digits move on to mm");
        keyClick(Qt.Key_Up);
        compare(minutes.text, "01");
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Down);
        compare(minutes.text, "59");
        verify(minutes.activeFocus, "stepping never moves focus");
        hours.forceActiveFocus();
        hours.text = "23";
        keyClick(Qt.Key_Up);
        compare(hours.text, "00");
        hours.text = "";
        keyClick(Qt.Key_Down);
        compare(hours.text, "23");
        hours.text = "99";
        verify(hours.marked, "two digits above the range are marked");
        keyClick(Qt.Key_Up);
        compare(hours.text, "23");
        verify(!hours.marked);
    }

    // Cutover 16 Task 6 round 3: the card's title holds one line that scrolls (06 specs "Text field"),
    // so a long title never pushes the refusal and Save out of the card.
    function test_newEventCardTitleStaysOneLine() {
        const card = openCard();
        const oneLine = card.titleField.height;
        card.titleField.text = "Invented long title " + "x".repeat(1001);
        wait(0);
        compare(card.titleField.height, oneLine);
        press(card.saveButton);
        refuse(lastCall(), "invalid_args", "title is longer than 1000 characters", undefined, "title");
        const save = card.saveButton.mapToItem(card.card, 0, 0).y + card.saveButton.height;
        verify(save <= card.card.height, "Save ends at " + save + " in a card " + card.card.height + " tall");
        verify(shownText(card.contentItem, "Could not save: title is longer than 1000 characters. Your changes are still here.") !== null);
    }

    // Refusals in the event dialog are copy around the engine's reason, never the reason alone.
    function test_eventDialogDeleteAndOpenRefusalsAreCopy() {
        const dialog = createTemporaryObject(eventComponent, tc);
        dialog.openDelete(eventRow({
            id: "8:1796392800000",
            title: "Invented standup",
            repeats: true
        }), host);
        tryCompare(dialog, "shown", true);
        press(named(dialog.contentItem, "Delete event"));
        refuse(lastCall(), "timeout", "");
        verify(shownText(dialog.contentItem, "Could not delete it: axon did not answer.") !== null);
        const opened = openEvent(eventRow(), false);
        refuse(lastCall(), "timeout", "");
        compare(opened.mode, "failed");
        verify(shownText(opened.contentItem, "Could not open it: axon did not answer.") !== null);
    }
}
