import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property string list: "open"
    property double now: Backend.now
    readonly property BackendList shown: list === "open" ? Calendar.undatedOpen : Calendar.undatedDone
    readonly property alias field: field
    readonly property alias addButton: addButton
    readonly property alias items: items
    property bool reminder: true
    property var preview: null // {text, result} of the last calendar.parse answered for the field
    property string said: ""
    property string refusal: ""
    property bool adding: false

    signal rowOpened(var row, Item opener)
    signal rowReadOnly(var row)

    function previewText() {
        if (preview === null || preview.text !== field.text || field.text.trim() === "")
            return Translation.tr("Without a day it waits here.");
        const parsed = preview.result;
        if (parsed.date === null)
            return Translation.tr("Undated item. No reminder until it has a day.");
        return CalendarText.datedPreviewText(parsed, reminder ? Calendar.defaultReminderMin : -1, AxonConfig.value("calendar.all_day_reminder_time") ?? "", Translation.tr);
    }

    function addedText(parsed) {
        if (parsed === null)
            return "";
        if (parsed.date === null)
            return Translation.tr("Added \"%1\" to Undated.").arg(parsed.title);
        const date = CalendarText.dateText(parsed.date, Translation.tr);
        return parsed.time === null ? CalendarText.fill(Translation.tr("Added \"%1\", %2, all day."), [parsed.title, date]) : CalendarText.fill(Translation.tr("Added \"%1\", %2 at %3."), [parsed.title, date, parsed.time]);
    }

    function add() {
        const text = field.text;
        if (adding || text.trim() === "")
            return;
        const parsed = preview !== null && preview.text === text ? preview.result : null;
        adding = true;
        Calendar.quickAdd(text, reminder ? undefined : [], outcome => {
            root.adding = false;
            if (!outcome.ok) {
                root.refusal = CalendarText.fill(Translation.tr("Could not add that: %1. Your text is still in the field."), [outcome.text]);
                return;
            }
            field.text = "";
            root.reminder = true;
            root.said = root.addedText(parsed);
        });
    }

    function focusedRow() {
        let item = items.Window.activeFocusItem;
        while (item !== null && item.listIndex === undefined)
            item = item.parent;
        return item === null ? -1 : item.listIndex;
    }

    spacing: 8

    StyledText {
        text: Translation.tr("Undated")
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.weight: Font.Medium
        Accessible.role: Accessible.Heading
    }

    // The two lists share the panel's width evenly, so a count that gains a digit moves neither button.
    RowLayout {
        Layout.fillWidth: true
        uniformCellSizes: true
        spacing: 2
        Accessible.role: Accessible.Grouping
        Accessible.name: Translation.tr("Undated items")

        SelectionGroupButton {
            leftmost: true
            Layout.fillWidth: true
            Layout.fillHeight: false
            toggled: root.list === "open"
            buttonText: Translation.tr("Open %1").arg(Calendar.undatedOpen.total)
            Accessible.role: Accessible.RadioButton
            Accessible.checked: toggled
            Accessible.name: buttonText
            onClicked: root.list = "open"
        }
        SelectionGroupButton {
            rightmost: true
            Layout.fillWidth: true
            Layout.fillHeight: false
            toggled: root.list === "done"
            buttonText: Translation.tr("Done %1").arg(Calendar.undatedDone.total)
            Accessible.role: Accessible.RadioButton
            Accessible.checked: toggled
            Accessible.name: buttonText
            onClicked: root.list = "done"
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: root.shown.items.length === 0 && !root.shown.loading && root.shown.errorCode === ""
        text: root.list === "open" ? Translation.tr("No undated items. Type one below and it waits here until you give it a day.") : Translation.tr("Nothing done yet. Items you tick off appear here.")
        wrapMode: Text.Wrap
        color: Appearance.colors.colSubtext
    }

    StyledListView {
        id: items
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        currentIndex: -1
        spacing: 4
        popin: false
        animateAppearance: false
        model: RowModel {
            rows: root.shown.items
        }
        Keys.onPressed: event => {
            if (event.modifiers !== Qt.NoModifier || (event.key !== Qt.Key_Up && event.key !== Qt.Key_Down))
                return;
            const at = root.focusedRow() + (event.key === Qt.Key_Down ? 1 : -1);
            event.accepted = true;
            if (at < 0 || at >= items.count)
                return;
            items.positionViewAtIndex(at, ListView.Contain);
            items.itemAtIndex(at)?.titleButton.forceActiveFocus();
        }
        delegate: CalendarRow {
            id: undatedRow
            required property var modelData
            required property int index
            readonly property int listIndex: index
            width: items.width
            row: modelData
            now: root.now
            onOpenRequested: row => root.rowOpened(row, undatedRow.titleButton)
            onTickRequested: row => Calendar.tick(row, null)
            onReadOnlyRequested: row => root.rowReadOnly(row)
        }
    }

    MaterialTextField {
        id: field
        Layout.fillWidth: true
        placeholderText: Translation.tr("Add an item")
        wrapMode: TextInput.NoWrap
        Accessible.name: Translation.tr("Add an item")
        Accessible.description: line.text
        onTextChanged: {
            root.said = "";
            root.refusal = "";
            const text = field.text;
            if (text.trim() === "") {
                root.preview = null;
                return;
            }
            Calendar.parse(text, outcome => {
                if (outcome.ok && field.text === text)
                    root.preview = {
                        text: text,
                        result: outcome.result
                    };
            });
        }
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.add();
                event.accepted = true;
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        StyledText {
            id: line
            Layout.fillWidth: true
            text: root.refusal || root.said || root.previewText()
            wrapMode: Text.Wrap
            color: root.refusal !== "" ? Appearance.colors.colError : Appearance.colors.colSubtext
        }
        RippleButton {
            id: reminderButton
            visible: root.refusal === "" && root.said === "" && root.preview !== null && root.preview.text === field.text && root.preview.result.date !== null
            Accessible.name: root.reminder ? Translation.tr("Remove reminder") : Translation.tr("Add reminder")
            onClicked: root.reminder = !root.reminder
            contentItem: StyledText {
                text: reminderButton.Accessible.name
                color: Appearance.colors.colPrimary
                font.underline: true
            }
        }
    }

    RippleButtonWithIcon {
        id: addButton
        Layout.alignment: Qt.AlignRight
        materialIcon: "add"
        mainText: Translation.tr("Add item")
        Accessible.name: mainText
        onClicked: root.add()
    }
}
