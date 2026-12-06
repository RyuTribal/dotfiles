import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// The Event dialog (layout.md "event"): an event as calendar.get answers it, its editor, and the
// this-or-all choice for a repeating one. `mode` is "loading", "view", "edit", "choose", "missing" (not
// found) or "failed" (get refused). A feed event is shown read-only and needs neither rrule nor
// repeats_text. The editor sends the day and times only when they changed, so editing a whole series
// from one of its occurrences never moves the series.
// A new day for an event that does not repeat, or the first day of an undated one, goes through
// Calendar.giveDay, so it offers Undo.
Controls.Popup {
    id: root

    property Item opener: null
    property var row: null
    property var event: null
    property string mode: ""
    property string choice: "" // "delete" or "change", while mode is "choose"
    property string scope: "occurrence"
    property string refusal: ""
    property string failure: ""
    property string titleError: ""
    property bool busy: false
    property string day: "" // "" while the event is undated
    property var rrule: null // the Repeat choice: null, an rrule, or "kept" for a rule the choices lack
    property var reminders: []
    readonly property bool shown: visible
    readonly property bool own: event === null || event.source === "local"
    readonly property bool repeats: event?.rrule != null || (row?.repeats ?? false)
    readonly property string heading: mode === "missing" ? Translation.tr("Event not found") : event === null && row === null ? Translation.tr("New event") : event?.title ?? row?.title ?? ""
    readonly property string feedName: event?.feed ? (Calendar.feeds.find(feed => feed.id === root.event.feed)?.label ?? event.feed) : ""
    readonly property alias titleField: titleInput
    readonly property alias dayButton: dayPick
    readonly property alias allDayBox: allDayCheck
    readonly property alias from: fromTime
    readonly property alias to: toTime
    readonly property alias repeatField: repeatSelect
    readonly property alias placeField: placeInput
    readonly property alias notesField: notesInput
    readonly property alias datePicker: picker
    readonly property alias headingText: title
    property var _before: null
    property string _back: ""
    property var _pending: null
    property int _seq: 0

    function openEvent(row, opener, editing) {
        _start(row, opener);
        mode = "loading";
        const seq = _seq;
        Calendar.get(row.id, outcome => {
            if (seq !== root._seq)
                return;
            if (outcome.ok) {
                root.event = outcome.result;
                if (editing && outcome.result.editable)
                    root._edit(outcome.result);
                else
                    root.mode = "view";
            } else if (outcome.code === "not_found") {
                root.mode = "missing";
            } else {
                root.failure = CalendarText.fill(Translation.tr("Could not %1: %2."), [Translation.tr("open it"), outcome.text]);
                root.mode = "failed";
            }
        });
    }

    // `fields` add's fields so far (the New event card's Edit details); Save adds the event.
    function openNew(fields, opener) {
        _start(null, opener);
        _edit(fields);
    }

    // The this-or-all choice for deleting a repeating `row`.
    function openDelete(row, opener) {
        _start(row, opener);
        _choose("delete");
    }

    function _start(row, opener) {
        _seq += 1;
        root.row = row;
        root.opener = opener;
        event = null;
        busy = false;
        refusal = "";
        failure = "";
        titleError = "";
        _back = "";
        _pending = null;
        visible = true;
    }

    function _edit(source) {
        const startAt = source.start_at ?? null;
        const allDay = source.date !== undefined && source.date !== null || (source.all_day ?? false);
        day = source.date ?? (startAt === null ? "" : CalendarText.dayOf(startAt));
        titleInput.text = source.title ?? "";
        allDayCheck.checked = allDay;
        if (startAt !== null && !allDay) {
            fromTime.set(new Date(startAt).getHours(), new Date(startAt).getMinutes());
            toTime.set(new Date(source.end_at).getHours(), new Date(source.end_at).getMinutes());
        } else {
            fromTime.set(16, 0);
            toTime.set(17, 0);
        }
        const rule = source.rrule ?? null;
        rrule = rule === null || _repeatChoices.some(choice => choice.value === rule) ? rule : "kept";
        reminders = (source.reminders ?? []).slice();
        placeInput.text = source.location ?? "";
        notesInput.text = source.notes ?? "";
        _before = {
            day: day,
            allDay: allDay,
            from: fromTime.minuteOfDay,
            to: toTime.minuteOfDay,
            rrule: event === null ? null : rrule,
            reminders: reminders.slice()
        };
        titleError = "";
        refusal = "";
        mode = "edit";
    }

    function _choose(choice) {
        root.choice = choice;
        scope = "occurrence";
        _back = mode;
        mode = "choose";
    }

    readonly property var _repeatChoices: [
        {
            text: Translation.tr("Does not repeat"),
            value: null
        },
        {
            text: Translation.tr("Every day"),
            value: "FREQ=DAILY"
        },
        {
            text: Translation.tr("Every week"),
            value: "FREQ=WEEKLY"
        },
        {
            text: Translation.tr("Every month"),
            value: "FREQ=MONTHLY"
        },
        {
            text: Translation.tr("Every year"),
            value: "FREQ=YEARLY"
        }
    ]

    function _endMinute() {
        return toTime.minuteOfDay === 0 ? 1440 : toTime.minuteOfDay;
    }

    function _at(minute) {
        const parts = day.split("-").map(Number);
        return new Date(parts[0], parts[1] - 1, parts[2], 0, minute).getTime();
    }

    function _whenChanged() {
        return event === null || day !== _before.day || allDayCheck.checked !== _before.allDay || !allDayCheck.checked && (fromTime.minuteOfDay !== _before.from || toTime.minuteOfDay !== _before.to);
    }

    function _fields() {
        const fresh = event === null;
        const fields = {
            title: titleInput.text.trim()
        };
        if (placeInput.text !== (fresh ? "" : event.location))
            fields.location = placeInput.text;
        if (notesInput.text !== (fresh ? "" : event.notes))
            fields.notes = notesInput.text;
        if (day !== "" && _whenChanged()) {
            if (allDayCheck.checked) {
                fields.date = day;
            } else {
                fields.start_at = _at(fromTime.minuteOfDay);
                fields.end_at = _at(_endMinute());
            }
        }
        if (day !== "") {
            if (rrule !== "kept" && rrule !== _before.rrule)
                fields.rrule = rrule;
            const list = [...new Set(reminders)];
            if (fresh || JSON.stringify(list) !== JSON.stringify(_before.reminders))
                fields.reminders = list;
        }
        return fields;
    }

    function save() {
        if (busy)
            return;
        if (titleInput.text.trim() === "") {
            titleError = Translation.tr("Enter a title.");
            titleInput.forceActiveFocus();
            return;
        }
        if (day !== "" && !allDayCheck.checked) {
            const bad = fromTime.check() ?? toTime.check();
            if (bad !== null) {
                bad.forceActiveFocus();
                return;
            }
            if (_endMinute() <= fromTime.minuteOfDay) {
                toTime.error = Translation.tr("The end must be after the start.");
                toTime.hoursBox.forceActiveFocus();
                return;
            }
        }
        _pending = _fields();
        if (event !== null && event.rrule !== null) {
            _choose("change");
            return;
        }
        _send(null);
    }

    function _send(scope) {
        const seq = ++_seq;
        busy = true;
        refusal = "";
        const done = outcome => {
            if (seq !== root._seq)
                return;
            root.busy = false;
            if (outcome.ok) {
                root.close();
                return;
            }
            root.refusal = CalendarText.fill(Translation.tr("Could not save: %1. Your changes are still here."), [outcome.text]);
            root.mode = "edit";
        };
        if (event === null)
            Calendar.add(_pending, done);
        else if (scope === null && day !== _before.day)
            Calendar.giveDay(Object.assign({}, event, {
                title: _pending.title
            }), _pending, done);
        else
            Calendar.update(event.id, scope, _pending, done);
    }

    function remove() {
        if (busy)
            return;
        if (mode !== "choose" && repeats) {
            _choose("delete");
            return;
        }
        const target = row ?? {
            id: event.id,
            title: event.title,
            repeats: repeats
        };
        const seq = ++_seq;
        busy = true;
        refusal = "";
        Calendar.remove(target, mode === "choose" ? scope : "event", outcome => {
            if (seq !== root._seq)
                return;
            root.busy = false;
            if (outcome.ok)
                root.close();
            else
                root.refusal = CalendarText.fill(Translation.tr("Could not %1: %2."), [Translation.tr("delete it"), outcome.text]);
        });
    }

    function confirm() {
        if (choice === "delete")
            remove();
        else
            _send(scope);
    }

    function cancel() {
        if (mode === "choose" && _back !== "") {
            mode = _back;
            _back = "";
            refusal = "";
            return;
        }
        close();
    }

    function _primary() {
        if (mode === "view" && own)
            _edit(event);
        else if (mode === "edit")
            save();
        else if (mode === "choose")
            confirm();
        else
            close();
    }

    function _tick() {
        const seq = _seq;
        const ticked = event;
        Calendar.tick(ticked, outcome => {
            if (seq === root._seq && outcome.ok)
                root.event = Object.assign({}, ticked, {
                    done_at: ticked.done_at === null ? Backend.now : null
                });
        });
    }

    function _focusMode() {
        if (!dialog.visible)
            return;
        if (mode === "edit")
            titleInput.forceActiveFocus();
        else if (mode === "choose")
            (scope === "occurrence" ? thisOnly : allEvents).forceActiveFocus();
        else if (mode === "view" && body.implicitHeight > flick.height)
            title.forceActiveFocus();
        else if (mode === "view" && own)
            editButton.forceActiveFocus();
        else
            closeButton.forceActiveFocus();
        flick.contentY = 0;
    }

    x: 0
    y: 0
    width: parent?.width ?? 0
    height: parent?.height ?? 0
    modal: true
    dim: false
    padding: 0
    focus: true
    closePolicy: Controls.Popup.NoAutoClose
    background: null
    onModeChanged: Qt.callLater(_focusMode)
    onClosed: {
        _seq += 1;
        busy = false;
        mode = "";
        if (opener?.visible)
            opener.forceActiveFocus();
    }

    contentItem: WindowDialog {
        id: dialog

        show: root.visible
        backgroundHeight: Math.min(body.implicitHeight + 2 * Appearance.rounding.large, root.height - 20)
        onDismiss: root.cancel()
        onVisibleChanged: root._focusMode()
        Keys.onReturnPressed: root._primary()
        Keys.onEnterPressed: root._primary()

        Flickable {
            id: flick

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentHeight: body.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: body

                width: parent.width
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    CheckCircle {
                        visible: root.mode === "view" && root.own
                        done: root.event?.done_at != null
                        title: root.event?.title ?? ""
                        onClicked: root._tick()
                    }
                    WindowDialogTitle {
                        id: title

                        Layout.fillWidth: true
                        text: root.heading
                        wrapMode: Text.Wrap
                        Accessible.role: Accessible.Heading
                        Accessible.name: text
                    }
                }

                StatusLine {
                    Layout.fillWidth: true
                    kind: "error"
                    text: root.mode === "failed" ? root.failure : root.refusal
                }

                RowLayout {
                    visible: root.mode === "loading"
                    spacing: 8

                    MaterialSymbol {
                        text: "hourglass_top"
                        iconSize: 19
                        color: Appearance.colors.colSubtext
                        Accessible.ignored: true
                    }
                    StyledText {
                        text: Translation.tr("Loading event…")
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: root.mode === "missing"
                    text: Translation.tr("That event no longer exists. It may have been deleted.")
                    wrapMode: Text.Wrap
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.mode === "view"
                    spacing: 12

                    ColumnLayout {
                        spacing: 2

                        StyledText {
                            text: Translation.tr("When")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                        }
                        StyledText {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            text: {
                                const event = root.event;
                                if (event === null)
                                    return "";
                                if (event.start_at === null)
                                    return Translation.tr("Undated");
                                if (event.all_day)
                                    return CalendarText.fill(Translation.tr("%1, %2"), [CalendarText.dateText(event.start_at, Translation.tr), Translation.tr("All day")]);
                                return CalendarText.fill(Translation.tr("%1, %2 to %3"), [CalendarText.dateText(event.start_at, Translation.tr), CalendarText.timeText(event.start_at), CalendarText.timeText(event.end_at)]);
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            wrapMode: Text.Wrap
                            color: Appearance.colors.colSubtext
                            text: root.event?.repeats_text ?? (root.own && root.event?.start_at != null ? Translation.tr("Does not repeat") : "")
                        }
                    }

                    ColumnLayout {
                        visible: reminderLine.text !== ""
                        spacing: 2

                        StyledText {
                            text: Translation.tr("Reminders")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                        }
                        StyledText {
                            id: reminderLine

                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            text: {
                                const event = root.event;
                                if (event === null || event.start_at === null)
                                    return "";
                                if (!root.own)
                                    return event.reminders.length === 0 ? "" : CalendarText.fill(Translation.tr("Reminder %1 min before, set by %2."), [event.reminders[0], root.feedName]);
                                if (event.reminders.length === 0)
                                    return Translation.tr("No reminder");
                                return event.reminders.map(minutes => CalendarText.reminderText(minutes, Translation.tr)).join(", ");
                            }
                        }
                    }

                    ColumnLayout {
                        visible: (root.event?.location ?? "") !== "" || (root.event?.notes ?? "") !== ""
                        spacing: 2

                        StyledText {
                            text: Translation.tr("Details")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            wrapMode: Text.Wrap
                            text: root.event?.location ?? ""
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            wrapMode: Text.Wrap
                            text: root.event?.notes ?? ""
                        }
                    }

                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colSubtext
                        text: root.own ? Translation.tr("From My events") : CalendarText.fill(Translation.tr("From %1. Read-only: change it where it comes from."), [root.feedName])
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.mode === "edit"
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        StyledText {
                            text: Translation.tr("Title")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            Accessible.ignored: true
                        }
                        MaterialTextField {
                            id: titleInput

                            Layout.fillWidth: true
                            // 06 specs "Text field": the value stays on one line and scrolls inside the field.
                            wrapMode: TextInput.NoWrap
                            Accessible.name: Translation.tr("Title")
                            Accessible.description: root.titleError
                            onTextEdited: root.titleError = ""
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: root.titleError !== ""
                            text: root.titleError
                            wrapMode: Text.Wrap
                            color: Appearance.colors.colError
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            Accessible.role: Accessible.StaticText
                            Accessible.name: text
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        ColumnLayout {
                            spacing: 4

                            StyledText {
                                text: Translation.tr("Day")
                                color: Appearance.colors.colSubtext
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                Accessible.ignored: true
                            }
                            CalendarButton {
                                id: dayPick

                                symbol: "event"
                                buttonText: root.day === "" ? Translation.tr("Undated") : CalendarText.dateText(root.day, Translation.tr)
                                Accessible.description: Translation.tr("Day")
                                onClicked: picker.open(root.day !== "" ? root.day : Calendar.day, dayPick)
                            }
                        }
                        // The slack goes here, so the date's length never moves All day at the row's end.
                        Item {
                            Layout.fillWidth: true
                        }
                        CalendarCheckBox {
                            id: allDayCheck

                            Layout.alignment: Qt.AlignBottom
                            label: Translation.tr("All day")
                            onClicked: if (root.day === "")
                                root.day = Calendar.day
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        TimeField {
                            id: fromTime

                            label: Translation.tr("From")
                            example: root.event?.start_at != null ? CalendarText.timeText(root.event.start_at) : "16:00"
                            enabled: !allDayCheck.checked
                        }
                        TimeField {
                            id: toTime

                            label: Translation.tr("To")
                            example: root.event?.start_at != null ? CalendarText.timeText(root.event.start_at) : "16:00"
                            enabled: !allDayCheck.checked
                        }
                    }

                    SelectField {
                        id: repeatSelect

                        visible: root.day !== ""
                        label: Translation.tr("Repeat")
                        options: root.rrule === "kept" ? root._repeatChoices.concat([
                            {
                                text: root.event?.repeats_text ?? root.event?.rrule ?? "",
                                value: "kept"
                            }
                        ]) : root._repeatChoices
                        value: root.rrule
                        onActivated: value => root.rrule = value
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: repeatSelect.visible && root.rrule === "kept"
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colSubtext
                        text: CalendarText.fill(Translation.tr("%1. Edit it where it was made, or choose a new pattern above."), [root.event?.repeats_text ?? ""])
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: root.day !== ""
                        spacing: 4

                        StyledText {
                            text: Translation.tr("Reminders")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                        }
                        Repeater {
                            model: root.reminders.length

                            delegate: RowLayout {
                                id: reminderRow

                                required property int index

                                spacing: 4

                                SelectField {
                                    label: Translation.tr("Reminder")
                                    options: CalendarText.reminderOptions(Calendar.defaultReminderMin, Translation.tr).slice(1)
                                    value: root.reminders[reminderRow.index]
                                    onActivated: value => {
                                        const next = root.reminders.slice();
                                        next[reminderRow.index] = value;
                                        root.reminders = next;
                                    }
                                }
                                CalendarButton {
                                    Layout.alignment: Qt.AlignBottom
                                    symbol: "close"
                                    buttonText: ""
                                    Accessible.name: Translation.tr("Remove reminder")
                                    onClicked: root.reminders = root.reminders.filter((minutes, index) => index !== reminderRow.index)
                                }
                            }
                        }
                        CalendarButton {
                            visible: root.reminders.length < 5
                            symbol: "add"
                            buttonText: Translation.tr("Add reminder")
                            onClicked: root.reminders = root.reminders.concat([Calendar.defaultReminderMin >= 0 ? Calendar.defaultReminderMin : 10])
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        StyledText {
                            text: Translation.tr("Place")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            Accessible.ignored: true
                        }
                        MaterialTextField {
                            id: placeInput

                            Layout.fillWidth: true
                            wrapMode: TextInput.NoWrap
                            Accessible.name: Translation.tr("Place")
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        StyledText {
                            text: Translation.tr("Notes")
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            Accessible.ignored: true
                        }
                        MaterialTextField {
                            id: notesInput

                            Layout.fillWidth: true
                            Accessible.name: Translation.tr("Notes")
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    visible: root.mode === "choose"
                    spacing: 8

                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: CalendarText.fill(root.choice === "delete" ? Translation.tr("Delete which events? \"%1\" repeats.") : Translation.tr("Change which events? \"%1\" repeats."), [root.heading])
                    }
                    StyledRadioButton {
                        id: thisOnly

                        Layout.fillWidth: true
                        description: Translation.tr("This event only")
                        checked: root.scope === "occurrence"
                        activeFocusOnTab: checked
                        Accessible.name: description
                        onClicked: root.scope = "occurrence"
                        Keys.onDownPressed: {
                            root.scope = "event";
                            allEvents.forceActiveFocus();
                        }
                    }
                    StyledRadioButton {
                        id: allEvents

                        Layout.fillWidth: true
                        description: Translation.tr("All events in the series")
                        checked: root.scope === "event"
                        activeFocusOnTab: checked
                        Accessible.name: description
                        onClicked: root.scope = "event"
                        Keys.onUpPressed: {
                            root.scope = "occurrence";
                            thisOnly.forceActiveFocus();
                        }
                    }
                }

                CalendarButton {
                    visible: root.mode === "view" && root.own
                    variant: "danger"
                    symbol: "delete"
                    buttonText: Translation.tr("Delete event")
                    busy: root.busy
                    busyText: Translation.tr("Delete event")
                    onClicked: root.remove()
                }

                WindowDialogButtonRow {
                    Layout.fillWidth: true

                    Layout.margins: 0

                    Item {
                        Layout.fillWidth: true
                    }
                    CalendarButton {
                        visible: root.mode === "edit" || root.mode === "choose"
                        buttonText: Translation.tr("Cancel")
                        onClicked: root.cancel()
                    }
                    CalendarButton {
                        id: closeButton

                        visible: root.mode !== "edit" && root.mode !== "choose"
                        variant: root.mode === "view" && root.own ? "secondary" : "primary"
                        buttonText: Translation.tr("Close")
                        onClicked: root.close()
                    }
                    CalendarButton {
                        id: editButton

                        visible: root.mode === "view" && root.own
                        variant: "primary"
                        buttonText: Translation.tr("Edit event")
                        onClicked: root._edit(root.event)
                    }
                    CalendarButton {
                        visible: root.mode === "edit" || root.mode === "choose" && root.choice === "change"
                        variant: "primary"
                        buttonText: Translation.tr("Save changes")
                        busy: root.busy
                        busyText: Translation.tr("Saving…")
                        onClicked: root.mode === "edit" ? root.save() : root.confirm()
                    }
                    CalendarButton {
                        visible: root.mode === "choose" && root.choice === "delete"
                        variant: "danger"
                        symbol: "delete"
                        buttonText: Translation.tr("Delete event")
                        busy: root.busy
                        busyText: Translation.tr("Delete event")
                        onClicked: root.confirm()
                    }
                }
            }
        }

        DatePickerDialog {
            id: picker

            parent: root.parent
            onPicked: day => root.day = day
        }
    }
}
