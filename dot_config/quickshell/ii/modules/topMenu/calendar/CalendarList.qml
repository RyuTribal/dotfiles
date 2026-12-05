pragma ComponentBehavior: Bound

import "../../../services/calendar.js" as CalendarText
import "../../calendar/days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.calendar
import QtQuick
import QtQuick.Layouts

// The top menu's Calendar tab: the head, the status lines, the Next up card, Today and Undated behind
// a Segmented button, the Undo snackbar and the add field.
Item {
    id: root

    property string list: "today"
    property bool earlierOpen: false

    readonly property double minuteNow: Math.floor(Backend.now / 60000) * 60000
    readonly property bool off: Calendar.topic.errorCode === "disabled"
    readonly property bool loading: !Calendar.hasData && Backend.up && (Calendar.status === "waiting" || Calendar.status === "starting")
    readonly property bool bodyShown: Calendar.hasData && !off

    readonly property var nextRow: Days.nextRow(Calendar.today, Calendar.upcoming, minuteNow)
    readonly property var earlierRows: Calendar.today.filter(row => _ended(row))
    readonly property var todayRows: earlierRows.concat(Calendar.today.filter(row => !_ended(row)))
    readonly property var undatedRows: Calendar.undatedHead.first.map(head => Object.assign({
            source: "local",
            start_at: null,
            end_at: null,
            all_day: false,
            done_at: null,
            repeats: false,
            reminder: false,
            reminded: false,
            feed: null
        }, head))
    readonly property int todayCount: Calendar.today.length + Calendar.todayMore
    readonly property int undatedCount: Calendar.undatedHead.open
    readonly property var troubledFeeds: Calendar.feeds.filter(feed => feed.status !== "ok")

    property int _todayFrom: 0
    property int _todayTo: 0
    property int _undatedTo: 0
    readonly property int earlierHidden: earlierOpen ? 0 : _todayFrom
    readonly property int moreHidden: list === "today" ? todayRows.length - _todayTo + Calendar.todayMore : undatedCount - _undatedTo
    readonly property int _gap: 4

    property var _parsed: null
    property string _parsedText: ""
    property var _lastAdd: null
    property bool _reminderOff: false
    property bool _adding: false
    readonly property var addLine: _lastAdd ?? (addField.text === "" || _parsed === null ? {
            text: Translation.tr("Type a day and time first to give it a date, for example \"%1\". Without a day it waits in Undated.").arg(Translation.tr("tomorrow 14:00 Dentist")),
            error: false,
            action: ""
        } : _previewOf(_parsed))

    property string callRefusal: ""
    property string readOnlyText: ""
    property double _readOnlyAt: -1

    function _ended(row) {
        return !row.all_day && row.end_at !== null && row.end_at <= minuteNow;
    }

    function _feedOf(row) {
        return row.feed === null ? null : Calendar.feeds.find(feed => feed.id === row.feed) ?? null;
    }

    function _answered(outcome) {
        callRefusal = outcome.ok ? "" : CalendarText.fill(Translation.tr("Could not change that: %1."), [outcome.text]);
    }

    function toggleMute() {
        Calendar.setMuted(!Calendar.muted, outcome => root._answered(outcome));
    }

    function focusAddField() {
        addField.forceActiveFocus();
    }

    function _open(row) {
        if (row.start_at === null)
            Calendar.openAt("", -1);
        else
            Calendar.openAt(CalendarText.dayOf(row.start_at), row.all_day ? -1 : new Date(row.start_at).getHours());
    }

    function _tick(row) {
        Calendar.tick(row, outcome => root._answered(outcome));
    }

    function _readOnly(row) {
        readOnlyText = CalendarText.fill(Translation.tr("%1 events are read-only. Change them where they come from."), [_feedOf(row)?.label ?? ""]);
        _readOnlyAt = Backend.now;
    }

    function _clearReadOnly() {
        readOnlyText = "";
        _readOnlyAt = -1;
    }

    function _previewOf(outcome) {
        if (!outcome.ok)
            return {
                text: outcome.text,
                error: true,
                action: ""
            };
        const reply = outcome.result;
        if (reply.date === null)
            return {
                text: Translation.tr("Undated item. No reminder until it has a day."),
                error: false,
                action: ""
            };
        if (reply.title === "")
            return {
                text: Translation.tr("Enter a title."),
                error: true,
                action: ""
            };
        const reminded = !_reminderOff && Calendar.defaultReminderMin >= 0;
        return {
            text: CalendarText.datedPreviewText(reply, reminded ? Calendar.defaultReminderMin : -1, AxonConfig.value("calendar.all_day_reminder_time") ?? "", Translation.tr),
            error: false,
            action: _reminderOff ? "add-reminder" : reminded ? "remove-reminder" : ""
        };
    }

    function _addedOf(reply) {
        if (reply.date === null)
            return {
                text: Translation.tr("Added \"%1\" to Undated.").arg(reply.title),
                error: false,
                action: ""
            };
        const date = CalendarText.dateText(reply.date, Translation.tr).replace(",", "");
        return {
            text: reply.time === null ? CalendarText.fill(Translation.tr("Added %1, %2, all day."), [reply.title, date]) : CalendarText.fill(Translation.tr("Added %1, %2 %3."), [reply.title, date, reply.time]),
            error: false,
            action: "show",
            day: reply.date,
            hour: reply.time === null ? -1 : Number(reply.time.slice(0, 2))
        };
    }

    function _textEdited() {
        _lastAdd = null;
        const text = addField.text;
        if (text === "") {
            _parsed = null;
            _parsedText = "";
            return;
        }
        if (!Backend.up)
            return;
        Calendar.parse(text, outcome => {
            if (addField.text !== text)
                return;
            const refusedForItsText = outcome.code === "invalid_args";
            if (!outcome.ok && !refusedForItsText)
                return;
            root._parsed = outcome;
            root._parsedText = text;
        });
    }

    function _add() {
        const text = addField.text;
        if (text.trim() === "") {
            addField.forceActiveFocus();
            return;
        }
        if (_adding)
            return;
        _adding = true;
        const parsed = _parsedText === text && _parsed.ok ? _parsed.result : null;
        Calendar.quickAdd(text, _reminderOff ? [] : undefined, outcome => {
            root._adding = false;
            if (!outcome.ok) {
                root._lastAdd = {
                    text: CalendarText.fill(Translation.tr("Could not add that: %1. Your text is still in the field."), [outcome.text]),
                    error: true,
                    action: ""
                };
                return;
            }
            if (addField.text === text)
                addField.text = "";
            root._reminderOff = false;
            if (parsed !== null) {
                root._lastAdd = root._addedOf(parsed);
                return;
            }
            Calendar.parse(text, reread => {
                if (reread.ok)
                    root._lastAdd = root._addedOf(reread.result);
            });
        });
    }

    function _lineAction() {
        switch (addLine.action) {
        case "remove-reminder":
            _reminderOff = true;
            break;
        case "add-reminder":
            _reminderOff = false;
            break;
        case "show":
            Calendar.openAt(addLine.day, addLine.hour);
            break;
        }
    }

    function _heightsOf(repeater) {
        return Array.from({
            length: repeater.count
        }, (_, index) => repeater.itemAt(index)?.implicitHeight ?? 0);
    }

    // The rows from `from` on that fit `budget`: {end, used}.
    function _rowsFitting(sizes, from, budget) {
        let used = 0;
        let end = from;
        while (end < sizes.length && used + sizes[end] + (end > from ? _gap : 0) <= budget) {
            used += sizes[end] + (end > from ? _gap : 0);
            end += 1;
        }
        return {
            end: end,
            used: used
        };
    }

    // The rows that fit `room`, or `foldRoom` once some fold behind the more line.
    function _runFitting(sizes, from, hiddenElsewhere, room, foldRoom) {
        const run = _rowsFitting(sizes, from, room);
        return run.end < sizes.length || hiddenElsewhere ? _rowsFitting(sizes, from, foldRoom) : run;
    }

    // The ended rows, latest first, that still fit above a later run that all fits.
    function _earlierFitting(sizes, run, room) {
        let used = run.used;
        let from = run.from;
        while (from > 0 && used + sizes[from - 1] + (run.end > from ? _gap : 0) <= room) {
            used += sizes[from - 1] + (run.end > from ? _gap : 0);
            from -= 1;
        }
        return from;
    }

    function _fit() {
        const room = rowsBox.height + (moreFold.visible ? moreFold.height + area.spacing : 0);
        const foldRoom = room - moreFold.implicitHeight - area.spacing;
        const today = _heightsOf(todayRepeater);
        const start = earlierOpen ? 0 : Math.min(earlierRows.length, today.length);
        const later = _runFitting(today, start, Calendar.todayMore > 0, room, foldRoom);
        const allLaterShown = later.end === today.length && Calendar.todayMore === 0;
        // No row fits: nothing is earlier than a shown row, so every row of today is behind the more line.
        const none = later.end === start && !allLaterShown;
        _todayFrom = none ? 0 : allLaterShown ? _earlierFitting(today, Object.assign({
            from: start
        }, later), room) : start;
        _todayTo = none ? 0 : later.end;
        const undated = _heightsOf(undatedRepeater);
        _undatedTo = _runFitting(undated, 0, undatedCount > undated.length, room, foldRoom).end;
    }

    function _refit() {
        Qt.callLater(root._fit);
    }

    function _rowItems() {
        return (list === "today" ? todayColumn : undatedColumn).children.filter(child => child.visible && child.tickRequested !== undefined);
    }

    function _rowHolding(item) {
        for (let at = item; at; at = at.parent) {
            if (at.tickRequested !== undefined && at.row !== undefined)
                return at;
        }
        return null;
    }

    function _focusablePartsOf(rowItem) {
        const found = [];
        const walk = item => {
            for (const child of item.children) {
                if (child.activeFocusOnTab && child.visible)
                    found.push(child);
                else
                    walk(child);
            }
        };
        walk(rowItem);
        return found;
    }

    function _moveRow(step) {
        const focused = Window.activeFocusItem;
        const current = _rowHolding(focused);
        if (current === null)
            return false;
        const rows = _rowItems();
        const target = rows[rows.indexOf(current) + step];
        if (target === undefined)
            return true;
        const onCircle = _focusablePartsOf(current).length > 1 && _focusablePartsOf(current)[0] === focused;
        const controls = _focusablePartsOf(target);
        (onCircle && controls.length > 1 ? controls[0] : controls[controls.length - 1]).forceActiveFocus(Qt.TabFocusReason);
        return true;
    }

    onTodayRowsChanged: _refit()
    onUndatedRowsChanged: _refit()
    onEarlierOpenChanged: _refit()
    onListChanged: _refit()
    onUndatedCountChanged: _refit()
    Component.onCompleted: _refit()
    Window.onActiveFocusItemChanged: _clearReadOnly()

    Connections {
        target: Calendar
        function onTodayMoreChanged() {
            root._refit();
        }
    }

    Connections {
        target: Backend
        function onNowChanged() {
            if (root._readOnlyAt >= 0 && Backend.now - root._readOnlyAt >= 5000)
                root._clearReadOnly();
        }
    }

    Connections {
        target: GlobalStates
        function onTopMenuOpenChanged() {
            if (GlobalStates.topMenuOpen) {
                root.list = "today";
                root.earlierOpen = false;
            }
        }
    }

    Keys.onPressed: event => {
        _clearReadOnly();
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        const row = _rowHolding(Window.activeFocusItem);
        if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            event.accepted = _moveRow(event.key === Qt.Key_Down ? 1 : -1);
        } else if (row !== null && event.key === Qt.Key_X) {
            if (row.own)
                _tick(row.row);
            else
                _readOnly(row.row);
            event.accepted = true;
        } else if (row !== null && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) {
            _open(row.row);
            event.accepted = true;
        } else if (event.key === Qt.Key_C && !(event.modifiers & Qt.ShiftModifier)) {
            focusAddField();
            event.accepted = true;
        } else if (event.key === Qt.Key_M && (event.modifiers & Qt.ShiftModifier)) {
            toggleMute();
            event.accepted = true;
        }
    }

    PointHandler {
        onActiveChanged: {
            if (active)
                root._clearReadOnly();
        }
    }

    ColumnLayout {
        id: area
        anchors.fill: parent
        spacing: 8

        Item {
            id: headRow
            Layout.fillWidth: true
            implicitHeight: head.implicitHeight

            // The heading and the two buttons on one line when they fit; a button wraps under the heading
            // when it does not, so no label is ever cut (06 specs "Text").
            Flow {
                id: head
                width: parent.width
                spacing: 8

                StyledText {
                    width: Math.max(implicitWidth, head.width - muteButton.implicitWidth - openButton.implicitWidth - 2 * head.spacing)
                    height: muteButton.implicitHeight
                    verticalAlignment: Text.AlignVCenter
                    text: Translation.tr("Calendar")
                    font.family: Appearance.font.family.title
                    font.pixelSize: Appearance.font.pixelSize.huge
                    font.weight: Font.Bold
                    color: Appearance.colors.colOnLayer1
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }
                RippleButton {
                    id: muteButton
                    readonly property string label: Calendar.muted ? Translation.tr("Unmute all reminders") : Translation.tr("Mute all reminders")
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: label
                    onClicked: root.toggleMute()
                    contentItem: RowLayout {
                        spacing: 4
                        MaterialSymbol {
                            text: Calendar.muted ? "notifications_off" : "notifications"
                            iconSize: 18
                            color: Appearance.colors.colOnLayer1
                            Accessible.ignored: true
                        }
                        StyledText {
                            text: muteButton.label
                            color: Appearance.colors.colOnLayer1
                            font.underline: muteButton.visualFocus
                        }
                    }
                }
                RippleButton {
                    id: openButton
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: Translation.tr("Open calendar")
                    onClicked: Calendar.openAt("", -1)
                    contentItem: RowLayout {
                        spacing: 4
                        MaterialSymbol {
                            text: "calendar_month"
                            iconSize: 18
                            color: Appearance.colors.colOnLayer1
                            Accessible.ignored: true
                        }
                        StyledText {
                            text: Translation.tr("Open calendar")
                            color: Appearance.colors.colOnLayer1
                            font.underline: openButton.visualFocus
                        }
                    }
                }
            }

            StatusLine {
                id: readOnlyOverlay
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                z: 1
                text: root.readOnlyText
                kind: "info"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.loading
            spacing: 8
            StyledIndeterminateProgressBar {
                Layout.preferredWidth: 48
            }
            StyledText {
                Layout.fillWidth: true
                text: Calendar.statusLine
                wrapMode: Text.Wrap
                color: Appearance.colors.colSubtext
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
        }

        StatusLine {
            Layout.fillWidth: true
            text: root.loading ? "" : Calendar.statusLine
            kind: !Backend.up ? "warn" : root.off ? "info" : "error"
        }

        StatusLine {
            Layout.fillWidth: true
            text: root.callRefusal
            kind: "error"
        }

        StatusLine {
            Layout.fillWidth: true
            text: root.bodyShown && Calendar.muted ? Translation.tr("All reminders are muted.") : ""
            kind: "info"
            actionText: Translation.tr("Unmute all reminders")
            onAction: root.toggleMute()
        }

        Repeater {
            model: RowModel {
                rows: root.bodyShown ? root.troubledFeeds : []
            }
            delegate: StatusLine {
                id: feedLine
                required property var modelData
                readonly property bool offline: modelData.status === "offline"
                Layout.fillWidth: true
                text: CalendarText.feedStatusText(modelData, ms => CalendarText.timeText(ms), Translation.tr)
                kind: offline ? "warn" : "error"
                actionText: offline ? Translation.tr("Check now") : Translation.tr("Edit calendar")
                onAction: {
                    if (feedLine.offline)
                        Calendar.refresh(feedLine.modelData.id, outcome => root._answered(outcome));
                    else
                        Calendar.openAt("", -1);
                }
            }
        }

        NextUpCard {
            Layout.fillWidth: true
            visible: root.bodyShown && root.nextRow !== null
            row: root.nextRow
        }

        EmptyState {
            Layout.fillWidth: true
            visible: root.bodyShown && root.nextRow === null && root.todayCount === 0 && root.undatedCount === 0
            text: Translation.tr("Nothing planned. Add an event or an item below and it shows here.")
            actionText: Translation.tr("Type an item")
            onAction: root.focusAddField()
        }

        ColumnLayout {
            id: listArea
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.bodyShown && (root.todayCount > 0 || root.undatedCount > 0)
            spacing: area.spacing

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        {
                            list: "today",
                            label: Translation.tr("Today %1").arg(root.todayCount)
                        },
                        {
                            list: "undated",
                            label: Translation.tr("Undated %1").arg(root.undatedCount)
                        }
                    ]
                    delegate: SelectionGroupButton {
                        id: segment
                        required property var modelData
                        required property int index
                        buttonText: modelData.label
                        toggled: root.list === modelData.list
                        leftmost: index === 0
                        rightmost: index === 1
                        Layout.fillWidth: false
                        Layout.fillHeight: false
                        activeFocusOnTab: toggled
                        Accessible.role: Accessible.RadioButton
                        Accessible.checked: toggled
                        Accessible.name: modelData.label
                        onClicked: root.list = modelData.list
                        Keys.onPressed: event => {
                            if (event.key !== Qt.Key_Left && event.key !== Qt.Key_Right)
                                return;
                            root.list = root.list === "today" ? "undated" : "today";
                            const other = segment.parent.children.find(child => child !== segment && child.buttonText !== undefined);
                            other?.forceActiveFocus(Qt.TabFocusReason);
                            event.accepted = true;
                        }
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
                FoldLine {
                    visible: root.list === "today" && (root.earlierHidden > 0 || (root.earlierOpen && root.earlierRows.length > 0))
                    text: Translation.tr("%1 earlier today").arg(root.earlierOpen ? root.earlierRows.length : root.earlierHidden)
                    actionText: root.earlierOpen ? Translation.tr("Hide earlier") : Translation.tr("Show earlier")
                    expanded: root.earlierOpen
                    onActivated: root.earlierOpen = !root.earlierOpen
                }
            }

            Item {
                id: rowsBox
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                onHeightChanged: root._refit()
                onWidthChanged: root._refit()

                Column {
                    id: todayColumn
                    width: rowsBox.width
                    spacing: root._gap
                    visible: root.list === "today"

                    Repeater {
                        id: todayRepeater
                        model: RowModel {
                            rows: root.todayRows
                        }
                        delegate: CalendarRow {
                            required property var modelData
                            required property int index
                            width: todayColumn.width
                            row: modelData
                            feed: root._feedOf(modelData)
                            now: root.minuteNow
                            visible: index >= root._todayFrom && index < root._todayTo
                            onOpenRequested: row => root._open(row)
                            onTickRequested: row => root._tick(row)
                            onReadOnlyRequested: row => root._readOnly(row)
                        }
                    }
                }

                Column {
                    id: undatedColumn
                    width: rowsBox.width
                    spacing: root._gap
                    visible: root.list === "undated"

                    Repeater {
                        id: undatedRepeater
                        model: RowModel {
                            rows: root.undatedRows
                        }
                        delegate: CalendarRow {
                            required property var modelData
                            required property int index
                            width: undatedColumn.width
                            row: modelData
                            now: root.minuteNow
                            visible: index < root._undatedTo
                            onOpenRequested: row => root._open(row)
                            onTickRequested: row => root._tick(row)
                            onReadOnlyRequested: row => root._readOnly(row)
                        }
                    }

                    StyledText {
                        width: undatedColumn.width
                        visible: root.undatedCount === 0
                        text: Translation.tr("No undated items. Type one below and it waits here until you give it a day.")
                        wrapMode: Text.Wrap
                        color: Appearance.colors.colSubtext
                    }
                }
            }

            FoldLine {
                id: moreFold
                visible: root.moreHidden > 0
                text: root.list === "today" ? Translation.tr("%1 more today").arg(root.moreHidden) : Translation.tr("%1 more undated").arg(root.moreHidden)
                actionText: Translation.tr("Open calendar")
                expandable: false
                onActivated: Calendar.openAt("", -1)
            }
        }

        Item {
            Layout.fillHeight: !listArea.visible
        }

        Snackbar {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: area.width
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: root.bodyShown
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MaterialTextField {
                    id: addField
                    Layout.fillWidth: true
                    placeholderText: Translation.tr("Add an item")
                    wrapMode: TextInput.NoWrap
                    Accessible.name: Translation.tr("Add an item")
                    Accessible.description: root.addLine.text
                    onTextChanged: root._textEdited()
                    onAccepted: root._add()
                    Keys.onEscapePressed: event => {
                        if (addField.text === "") {
                            event.accepted = false;
                            return;
                        }
                        addField.text = "";
                        root._reminderOff = false;
                        event.accepted = true;
                    }
                }
                RippleButton {
                    id: addButton
                    colBackground: Appearance.colors.colPrimary
                    colBackgroundHover: Appearance.colors.colPrimaryHover
                    colRipple: Appearance.colors.colPrimaryActive
                    Accessible.name: Translation.tr("Add item")
                    onClicked: root._add()
                    contentItem: StyledText {
                        text: Translation.tr("Add item")
                        color: Appearance.colors.colOnPrimary
                        font.underline: addButton.visualFocus
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                MaterialSymbol {
                    Layout.alignment: Qt.AlignTop
                    visible: root.addLine.error
                    text: "error"
                    iconSize: 16
                    color: Appearance.colors.colError
                    Accessible.ignored: true
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.addLine.text
                    wrapMode: Text.Wrap
                    color: root.addLine.error ? Appearance.colors.colError : Appearance.colors.colSubtext
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
                RippleButton {
                    id: lineButton
                    readonly property string label: ({
                            "remove-reminder": Translation.tr("Remove reminder"),
                            "add-reminder": Translation.tr("Add reminder"),
                            show: Translation.tr("Show in calendar")
                        })[root.addLine.action] ?? ""
                    visible: label !== ""
                    Accessible.name: label
                    onClicked: root._lineAction()
                    contentItem: StyledText {
                        text: lineButton.label
                        color: Appearance.colors.colPrimary
                        font.underline: lineButton.visualFocus
                    }
                }
            }
        }
    }
}
