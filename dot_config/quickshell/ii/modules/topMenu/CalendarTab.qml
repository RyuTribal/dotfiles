pragma ComponentBehavior: Bound

import "../../services/calendar.js" as CalendarText
import "../calendar/days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.calendar
import qs.modules.topMenu.calendar
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The top menu's Calendar tab (layout.md "cal-b", mockup B): the month's title with its paging, Today,
// the one-line Next up, Mute all reminders and Open calendar; the status lines; the month grid, whose
// cells open a day's popover; the add field. Undated items live in the calendar window (Open calendar).
Item {
    id: root

    // Shown: the tab is the top menu's current page while the menu is open. Only then is its month asked.
    property bool shown: SwipeView.isCurrentItem && GlobalStates.topMenuOpen
    // A day of the month shown; "" is today's month.
    property string month: ""
    property bool reducedMotion: Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion

    readonly property double minuteNow: Math.floor(Backend.now / 60000) * 60000
    readonly property bool off: Calendar.topic.errorCode === "disabled"
    readonly property bool loading: !Calendar.hasData && Backend.up && (Calendar.status === "waiting" || Calendar.status === "starting")
    readonly property bool bodyShown: Calendar.hasData && !off

    readonly property string today: Calendar.day
    readonly property string shownDay: month !== "" ? month : today
    readonly property var range: shownDay === "" ? null : CalendarText.rangeOf("month", shownDay)
    readonly property var gridDays: range === null ? [] : Days.daysFrom(CalendarText.dayOf(range.from), 42)
    readonly property var rows: Calendar.tabOccurrences.items
    readonly property var byDay: range === null ? [] : Days.rowsByDay(gridDays, rows, range.from, range.to)
    readonly property var feedById: Calendar.feeds.reduce((byId, feed) => Object.assign(byId, {
            [feed.id]: feed
        }), {})
    readonly property bool monthEmpty: range !== null && !Calendar.tabOccurrences.loading && Calendar.tabOccurrences.errorCode === "" && rows.length === 0

    readonly property var nextRow: Days.nextRow(Calendar.today, Calendar.upcoming, minuteNow)
    readonly property bool nextLaterDay: nextRow !== null && CalendarText.dayOf(nextRow.start_at) !== Calendar.day
    readonly property bool snoozable: nextRow !== null && nextRow.reminded && !Calendar.muted && !nextLaterDay
    // The engine's NOTICE_SNOOZE_MINUTES, which its own notice snoozes by too.
    readonly property int snoozeMinutes: 10
    readonly property var troubledFeeds: Calendar.feeds.filter(feed => feed.status !== "ok")

    readonly property alias monthView: monthView
    readonly property alias dayPopover: dayPopover

    property var _parsed: null
    property string _parsedText: ""
    property var _lastAdd: null
    property bool _reminderOff: false
    property bool _adding: false
    readonly property var addLine: _lastAdd ?? (addField.text === "" || _parsed === null ? {
            text: Translation.tr("Type a day and time first to give it a date, for example \"%1\". Without a day it waits in Undated, in the calendar window.").arg(Translation.tr("tomorrow 14:00 Dentist")),
            error: false,
            action: ""
        } : _previewOf(_parsed))

    property string callRefusal: ""
    property string readOnlyText: ""
    property double _readOnlyAt: -1

    function _answered(outcome) {
        callRefusal = outcome.ok ? "" : CalendarText.fill(Translation.tr("Could not change that: %1."), [outcome.text]);
    }

    function toggleMute() {
        Calendar.setMuted(!Calendar.muted, outcome => root._answered(outcome));
    }

    function focusAddField() {
        addField.forceActiveFocus();
    }

    function page(step) {
        dayPopover.closeNow();
        const to = Days.shiftMonth(shownDay, step);
        monthView.turnPage(step, () => month = to);
    }

    // `turn` slides the month into view from the side of travel; opening the menu jumps to it.
    function goToday(turn) {
        dayPopover.closeNow();
        const travel = turn && range !== null && today !== "" ? CalendarText.rangeOf("month", today).from - range.from : 0;
        monthView.turnPage(travel, () => month = "");
        _settleActive();
    }

    // The active cell of a newly shown month: today when it is on the grid, else the 1st.
    function _settleActive() {
        const at = gridDays.indexOf(today);
        monthView.activeIndex = at >= 0 ? at : Math.max(0, gridDays.indexOf(shownDay.slice(0, 8) + "01"));
    }

    // The widest title the year of `day` can show, in `font`: the width the head keeps for its title.
    function _titleWidth(font, day) {
        const titles = day === "" ? [Translation.tr("Calendar")] : Array.from({
            length: 12
        }, (_, month) => Qt.locale().toString(new Date(Number(day.slice(0, 4)), month, 1), "MMMM yyyy"));
        return Math.ceil(Math.max(...titles.map(title => titleMetrics.advanceWidth(title))));
    }

    function openDay(index) {
        monthView.settle();
        monthView.activeIndex = index;
        dayPopover.openBeside(gridDays[index], monthView.cells.itemAt(index), monthView.mapToItem(root, 0, 0).y);
    }

    function _open(row) {
        Calendar.openAt(CalendarText.dayOf(row.start_at), row.all_day ? -1 : new Date(row.start_at).getHours());
    }

    function _tick(row) {
        Calendar.tick(row, outcome => root._answered(outcome));
    }

    function _readOnly(row) {
        readOnlyText = CalendarText.fill(Translation.tr("%1 events are read-only. Change them where they come from."), [feedById[row.feed]?.label ?? ""]);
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

    // An undated add is off the tab: its line offers Open calendar, whose Undated panel holds it.
    function _addedOf(reply) {
        if (reply.date === null)
            return {
                text: Translation.tr("Added \"%1\" to Undated.").arg(reply.title),
                error: false,
                action: "open"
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
        case "open":
            Calendar.openAt("", -1);
            break;
        }
    }

    function _askMonth() {
        Calendar.tabRange = shown && bodyShown ? range : null;
    }

    onShownChanged: {
        _askMonth();
        if (shown) {
            entrance.play();
            monthView.popToday();
        }
    }
    onBodyShownChanged: _askMonth()
    onRangeChanged: _askMonth()
    onGridDaysChanged: _settleActive()
    Component.onCompleted: {
        _askMonth();
        _settleActive();
    }
    Component.onDestruction: Calendar.tabRange = null
    Window.onActiveFocusItemChanged: _clearReadOnly()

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
            if (GlobalStates.topMenuOpen)
                root.goToday(false);
        }
    }

    Keys.onPressed: event => {
        _clearReadOnly();
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return;
        if (event.key === Qt.Key_C && !(event.modifiers & Qt.ShiftModifier)) {
            focusAddField();
            event.accepted = true;
        } else if (event.key === Qt.Key_T && !(event.modifiers & Qt.ShiftModifier)) {
            goToday(true);
            monthView.grid.forceActiveFocus(Qt.TabFocusReason);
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

    // Opening the tab: its content fades and rises into place.
    Appear {
        id: entrance
        objectName: "entrance"
        target: area
        reduced: root.reducedMotion
    }

    ColumnLayout {
        id: area
        objectName: "content"
        anchors.fill: parent
        spacing: 8
        transform: entrance.shift

        Item {
            Layout.fillWidth: true
            implicitHeight: head.implicitHeight

            // Google Calendar's order: Today and the arrows lead, so no month's name moves them, then the
            // title in the width of the year's longest month name, so nothing after it moves either. One
            // line when the Next up line keeps at least 240 px beside the rest; else it takes a line of its
            // own and the buttons after it wrap under it, so nothing is ever cut (mockup B at 150%).
            Flow {
                id: head
                width: parent.width
                spacing: 8

                readonly property real titleWidth: root._titleWidth(titleMetrics.font, root.shownDay)
                readonly property real fixedWidth: titleWidth + previousButton.implicitWidth + nextButton.implicitWidth + todayButton.implicitWidth + muteButton.implicitWidth + openButton.implicitWidth + 6 * spacing

                FontMetrics {
                    id: titleMetrics
                    font: heading.font
                }

                RippleButtonWithIcon {
                    id: todayButton
                    materialIcon: "today"
                    mainText: Translation.tr("Today")
                    Accessible.name: mainText
                    onClicked: root.goToday(true)
                }
                RippleButton {
                    id: previousButton
                    implicitWidth: 35
                    implicitHeight: 35
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: Translation.tr("Previous month")
                    onClicked: root.page(-1)
                    contentItem: MaterialSymbol {
                        text: "chevron_left"
                        iconSize: 19
                        horizontalAlignment: Text.AlignHCenter
                        Accessible.ignored: true
                    }
                }
                RippleButton {
                    id: nextButton
                    implicitWidth: 35
                    implicitHeight: 35
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: Translation.tr("Next month")
                    onClicked: root.page(1)
                    contentItem: MaterialSymbol {
                        text: "chevron_right"
                        iconSize: 19
                        horizontalAlignment: Text.AlignHCenter
                        Accessible.ignored: true
                    }
                }
                StyledText {
                    id: heading
                    width: head.titleWidth
                    height: todayButton.implicitHeight
                    verticalAlignment: Text.AlignVCenter
                    text: root.shownDay === "" ? Translation.tr("Calendar") : Qt.locale().toString(new Date(...CalendarText.civil(root.shownDay)), "MMMM yyyy")
                    font.pixelSize: Appearance.font.pixelSize.large
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnLayer1
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                    onTextChanged: titleFade.play()

                    Appear {
                        id: titleFade
                        objectName: "titleFade"
                        target: heading
                        distance: 0
                        reduced: root.reducedMotion
                    }
                }

                Item {
                    id: nextSlot
                    readonly property real room: head.width - head.fixedWidth
                    width: room >= 240 ? room : head.width
                    height: todayButton.implicitHeight

                    Rectangle {
                        id: nextLine
                        objectName: "nextLine"
                        anchors.fill: parent
                        visible: root.bodyShown && (root.nextRow !== null || root.monthEmpty)
                        radius: Appearance.rounding.small
                        color: root.nextRow !== null ? Appearance.colors.colPrimaryContainer : "transparent"
                        Accessible.role: Accessible.StaticText
                        Accessible.name: [nextLabel.text, nextText.text, countdown.text, mutedNote.text].filter(part => part !== "" && part !== undefined).join(" ")

                        Rectangle {
                            visible: root.nextRow !== null
                            width: 4
                            height: parent.height
                            radius: 2
                            color: Appearance.colors.colPrimary
                        }

                        // A new event in the line fades in; the countdown's tick changes it in place.
                        readonly property string event: root.nextRow?.id ?? ""
                        onEventChanged: nextFade.play()

                        Appear {
                            id: nextFade
                            objectName: "nextFade"
                            target: nextContent
                            distance: 0
                            reduced: root.reducedMotion
                        }

                        RowLayout {
                            id: nextContent
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 8

                            StyledText {
                                id: nextLabel
                                visible: root.nextRow !== null
                                text: Translation.tr("Next up")
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnPrimaryContainer
                                Accessible.ignored: true
                            }
                            StyledText {
                                id: nextText
                                objectName: "nextText"
                                Layout.fillWidth: true
                                text: {
                                    const row = root.nextRow;
                                    if (row === null)
                                        return Translation.tr("Nothing planned this month. Add an event below and it shows on its day.");
                                    if (root.nextLaterDay)
                                        return row.all_day ? CalendarText.fill(Translation.tr("Nothing more today. Next is %1, %2."), [row.title, CalendarText.dateText(row.start_at, Translation.tr)]) : CalendarText.fill(Translation.tr("Nothing more today. Next is %1, %2 at %3."), [row.title, CalendarText.dateText(row.start_at, Translation.tr), CalendarText.timeText(row.start_at)]);
                                    return CalendarText.fill(Translation.tr("%1, %2 to %3,"), [row.title, CalendarText.timeText(row.start_at), CalendarText.timeText(row.end_at)]);
                                }
                                elide: Text.ElideRight
                                color: root.nextRow !== null ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colSubtext
                                Accessible.ignored: true
                            }
                            StyledText {
                                id: countdown
                                objectName: "countdown"
                                visible: root.nextRow !== null && !root.nextLaterDay
                                text: root.nextRow === null ? "" : CalendarText.countdownText(root.nextRow.start_at, Backend.now, Translation.tr, root.nextRow.all_day)
                                font.weight: Font.DemiBold
                                color: Appearance.colors.colOnPrimaryContainer
                                Accessible.ignored: true
                            }
                            StyledText {
                                id: mutedNote
                                visible: root.nextRow !== null && Calendar.muted
                                text: visible ? Translation.tr("All reminders are muted.") : ""
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colOnPrimaryContainer
                                Accessible.ignored: true
                            }
                            CalendarButton {
                                id: snoozeButton
                                visible: root.snoozable
                                variant: "link"
                                buttonText: Translation.tr("Snooze %1 min").arg(root.snoozeMinutes)
                                onClicked: Calendar.snooze(root.nextRow.id, root.snoozeMinutes, null)
                            }
                        }
                    }
                }

                RippleButton {
                    id: muteButton
                    implicitWidth: 35
                    implicitHeight: 35
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: Calendar.muted ? Translation.tr("Unmute all reminders") : Translation.tr("Mute all reminders")
                    onClicked: root.toggleMute()
                    contentItem: MaterialSymbol {
                        text: Calendar.muted ? "notifications_off" : "notifications"
                        iconSize: 19
                        horizontalAlignment: Text.AlignHCenter
                        Accessible.ignored: true
                    }

                    StyledToolTip {
                        content: muteButton.Accessible.name
                    }
                }
                RippleButtonWithIcon {
                    id: openButton
                    materialIcon: "calendar_month"
                    mainText: Translation.tr("Open calendar")
                    Accessible.name: mainText
                    onClicked: Calendar.openAt("", -1)
                }
            }

            StatusLine {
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

        TabMonth {
            id: monthView
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.bodyShown
            gridDays: root.gridDays
            byDay: root.byDay
            feeds: root.feedById
            nextId: root.nextRow?.id ?? ""
            today: root.today
            shownMonth: root.shownDay
            reducedMotion: root.reducedMotion
            onOpened: index => root.openDay(index)
            onPageRequested: step => root.page(step)
        }

        Item {
            Layout.fillHeight: !monthView.visible
        }

        ColumnLayout {
            id: addArea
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
                    objectName: "addLine"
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
                            show: Translation.tr("Show in calendar"),
                            open: Translation.tr("Open calendar")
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

    Snackbar {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: addArea.height + 8
        z: 2
    }

    DayPopover {
        id: dayPopover
        rows: day === "" ? [] : root.byDay[root.gridDays.indexOf(day)] ?? []
        feeds: root.feedById
        nextId: root.nextRow?.id ?? ""
        today: root.today
        opener: monthView.grid
        reducedMotion: root.reducedMotion
        onShowRequested: day => Calendar.openAt(day, -1)
        onRowOpenRequested: row => root._open(row)
        onTickRequested: row => root._tick(row)
        onReadOnlyRequested: row => root._readOnly(row)
    }
}
