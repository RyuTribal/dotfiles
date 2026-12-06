import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// The New event card (layout.md "quick-create", D1, D10): a modal Popup without a scrim over its parent,
// the card itself under its slot, above it where there is no room below, shifted up where there is room
// on neither side. A press outside the card asks the host's `slotAt` (a point in the parent -> a slot or
// null): on a slot the card opens there in the same press, anywhere else it closes (M2). Every close
// resets the fields and gives focus back to the opener while it is visible.
Controls.Popup {
    id: root

    property var slotAt: null
    property var slot: null
    property Item opener: null
    readonly property bool shown: visible
    readonly property string title: titleInput.text
    property string day: ""
    readonly property bool allDay: allDayCheck.checked
    property var reminder: null // minutes, or null for none
    property string titleError: ""
    property string refusal: ""
    property bool busy: false
    readonly property alias card: panel
    readonly property alias titleField: titleInput
    readonly property alias dayButton: dayPick
    readonly property alias allDayBox: allDayCheck
    readonly property alias from: fromTime
    readonly property alias to: toTime
    readonly property alias reminderField: reminderSelect
    readonly property alias saveButton: saveAction
    readonly property alias datePicker: picker
    property int _seq: 0

    signal editDetailsRequested(var fields)

    // `slot` {day: "YYYY-MM-DD", hour: -1..23, allDay, rect: Qt.rect in the parent's coordinates}.
    function openAt(slot, opener) {
        root.slot = slot;
        root.opener = opener;
        _reset();
        day = slot.day;
        allDayCheck.checked = slot.allDay;
        if (slot.hour >= 0) {
            fromTime.set(slot.hour, 0);
            toTime.set((slot.hour + 1) % 24, 0);
        }
        visible = true;
        titleInput.forceActiveFocus();
    }

    function save() {
        if (busy)
            return;
        if (title.trim() === "") {
            titleError = Translation.tr("Enter a title.");
            titleInput.forceActiveFocus();
            return;
        }
        if (!allDay) {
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
        const seq = ++_seq;
        busy = true;
        refusal = "";
        Calendar.add(fields(), outcome => {
            if (seq !== root._seq)
                return;
            root.busy = false;
            if (outcome.ok)
                root.close();
            else
                root.refusal = CalendarText.fill(Translation.tr("Could not save: %1. Your changes are still here."), [outcome.text]);
        });
    }

    // add's fields as the card holds them: the day all day, or its times when both are good and in order.
    function fields() {
        const fields = {
            title: title.trim()
        };
        if (!allDay && fromTime.valid && toTime.valid && _endMinute() > fromTime.minuteOfDay) {
            fields.start_at = _at(fromTime.minuteOfDay);
            fields.end_at = _at(_endMinute());
        } else {
            fields.date = day;
        }
        fields.reminders = reminder === null ? [] : [reminder];
        return fields;
    }

    function editDetails() {
        const asked = fields();
        close();
        editDetailsRequested(asked);
    }

    function _endMinute() {
        return toTime.minuteOfDay === 0 ? 1440 : toTime.minuteOfDay;
    }

    function _at(minute) {
        const parts = day.split("-").map(Number);
        return new Date(parts[0], parts[1] - 1, parts[2], 0, minute).getTime();
    }

    function _reset() {
        _seq += 1;
        busy = false;
        refusal = "";
        titleError = "";
        titleInput.text = "";
        allDayCheck.checked = false;
        fromTime.set(16, 0);
        toTime.set(17, 0);
        reminder = Calendar.defaultReminderMin >= 0 ? Calendar.defaultReminderMin : null;
    }

    function _pressedOutside(point) {
        const slot = slotAt ? slotAt(point) : null;
        if (slot)
            openAt(slot, opener);
        else
            close();
    }

    x: 0
    y: 0
    width: parent?.width ?? 0
    height: parent?.height ?? 0
    modal: true
    dim: false
    padding: 0
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape
    background: null
    onClosed: {
        _reset();
        if (opener?.visible)
            opener.forceActiveFocus();
    }

    contentItem: Item {
        Keys.onReturnPressed: if (titleInput.activeFocus)
            root.save()
        Keys.onEnterPressed: if (titleInput.activeFocus)
            root.save()

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => root._pressedOutside(Qt.point(mouse.x, mouse.y))
        }

        Rectangle {
            id: panel

            readonly property real gap: 8
            readonly property real margin: 16
            readonly property rect anchor: root.slot?.rect ?? Qt.rect(0, 0, 0, 0)
            readonly property real below: anchor.y + anchor.height + gap
            readonly property real above: anchor.y - gap - height

            width: Math.min(340, parent.width - 2 * margin)
            height: Math.min(form.implicitHeight + 2 * Appearance.rounding.large, parent.height - 2 * margin)
            x: Math.max(margin, Math.min(anchor.x, parent.width - margin - width))
            y: below + height <= parent.height - margin ? below : above >= margin ? above : Math.max(margin, parent.height - margin - height)
            radius: Appearance.rounding.large
            color: Appearance.m3colors.m3surfaceContainerHigh
            Accessible.role: Accessible.Dialog
            Accessible.name: Translation.tr("New event")

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: Appearance.rounding.large
                contentHeight: form.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: form

                    width: parent.width
                    spacing: 10

                    WindowDialogTitle {
                        Layout.fillWidth: true
                        text: Translation.tr("New event")
                        wrapMode: Text.Wrap
                    }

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
                                buttonText: root.day === "" ? "" : CalendarText.dateText(root.day, Translation.tr)
                                Accessible.description: Translation.tr("Day")
                                onClicked: picker.open(root.day, dayPick)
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
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        TimeField {
                            id: fromTime

                            label: Translation.tr("From")
                            example: CalendarText.pad2(Math.max(0, root.slot?.hour ?? 16)) + ":00"
                            enabled: !root.allDay
                        }
                        TimeField {
                            id: toTime

                            label: Translation.tr("To")
                            example: fromTime.example
                            enabled: !root.allDay
                        }
                    }

                    SelectField {
                        id: reminderSelect

                        label: Translation.tr("Reminder")
                        options: CalendarText.reminderOptions(Calendar.defaultReminderMin, Translation.tr)
                        value: root.reminder
                        onActivated: value => root.reminder = value
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: root.reminder === null
                        text: Translation.tr("Reminder: None. This event will not notify you.")
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colSubtext
                    }

                    StatusLine {
                        Layout.fillWidth: true
                        kind: "error"
                        text: root.refusal
                    }

                    WindowDialogButtonRow {
                        Layout.fillWidth: true

                        Layout.margins: 0

                        CalendarButton {
                            buttonText: Translation.tr("Cancel")
                            onClicked: root.close()
                        }
                        CalendarButton {
                            variant: "link"
                            buttonText: Translation.tr("Edit details")
                            onClicked: root.editDetails()
                        }
                        Item {
                            Layout.fillWidth: true
                        }
                        CalendarButton {
                            id: saveAction

                            variant: "primary"
                            buttonText: Translation.tr("Save event")
                            busy: root.busy
                            busyText: Translation.tr("Saving…")
                            onClicked: root.save()
                        }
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
