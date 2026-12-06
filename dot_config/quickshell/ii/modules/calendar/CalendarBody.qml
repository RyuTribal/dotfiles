import "../../services/calendar.js" as CalendarText
import "days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

FocusScope {
    id: root

    property bool shown: false
    property string view: "week"
    property string day: today
    property bool leftShown: !narrow
    property bool rightShown: !narrow
    property var hidden: ({})
    property bool reducedMotion: Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion
    property string flashText: ""
    property double _flashAt: -1
    property string flashKind: "info"
    property string said: ""

    readonly property string today: Calendar.day !== "" ? Calendar.day : CalendarText.dayOf(Backend.now)
    readonly property bool loading: !Calendar.hasData && Backend.up && (Calendar.status === "waiting" || Calendar.status === "starting")
    readonly property bool off: Calendar.topic.errorCode === "disabled"
    readonly property bool hasViews: !loading && !off
    readonly property real fontSize: Appearance.font.pixelSize.small
    readonly property real panelWidth: Math.max(30, 1.75 * fontSize) * 7
    readonly property real dayMinWidth: Math.max(94, 6.25 * fontSize)
    readonly property bool narrow: width - 40 < 2 * panelWidth + 24 + 48 + 7 * dayMinWidth
    readonly property var feedsById: Calendar.feeds.reduce((byId, feed) => {
        byId[feed.id] = feed;
        return byId;
    }, {})
    // The shown view's pages, each with a list of its own (Calendar.windowPages): their rows, and whether
    // they are their range's answer. A range asked for while axon is down, or whose reply has not come,
    // has none, which is not "nothing planned".
    readonly property var pageRows: Calendar.windowPages.map(list => list.items.filter(row => !hidden[row.feed ?? "local"]))
    readonly property var pageKnown: Calendar.windowPages.map(list => list.known)
    readonly property var noPages: [[], [], []]
    readonly property var nextRow: Days.nextRow(Calendar.today, Calendar.upcoming, Backend.now)
    readonly property string nextId: nextRow?.id ?? ""
    readonly property var statusLines: statusLinesOf()
    readonly property string title: titleOf()
    readonly property string unit: ({
            week: Translation.tr("week"),
            month: Translation.tr("month"),
            agenda: Translation.tr("page")
        })[view]
    readonly property Item currentView: ({
            week: weekView,
            month: monthView,
            agenda: agendaView
        })[view]

    readonly property alias weekView: weekView
    readonly property alias monthView: monthView
    readonly property alias agendaView: agendaView
    readonly property alias undatedPanel: undatedPanel
    readonly property alias feedLegend: feedLegend
    readonly property alias nextUp: nextUp
    readonly property alias snackbar: snackbar
    readonly property alias flashLine: flashLine
    readonly property alias statusRepeater: statusRepeater
    readonly property alias muteButton: muteButton
    readonly property alias todayButton: todayButton
    readonly property alias previousButton: previousButton
    readonly property alias nextButton: nextButton
    readonly property alias newEventButton: newEventButton
    readonly property alias closeButton: closeButton
    readonly property alias heading: heading
    readonly property alias viewButtons: viewButtons
    readonly property alias card: card
    readonly property alias eventDialog: eventDialog
    readonly property alias datePicker: datePicker
    readonly property alias miniMonth: miniMonth
    readonly property alias addCalendarDialog: addCalendarDialog
    readonly property alias calendarEditDialog: calendarEditDialog

    function titleOf() {
        switch (view) {
        case "week":
            return Translation.tr("Week %1").arg(CalendarText.weekNumber(day));
        case "month":
            return monthTitle(Number(day.slice(5, 7)) - 1, day.slice(0, 4));
        case "agenda":
            return Translation.tr("Agenda");
        }
        return "";
    }

    // The widest month title the year of `day` can show, in `font` (the heading's, which titleMetrics
    // measures in): below that the title slot takes a line of its own.
    function _titleWidth(font, day) {
        return Math.ceil(Math.max(...Array.from({
            length: 12
        }, (_, month) => titleMetrics.advanceWidth(monthTitle(month, day.slice(0, 4))))));
    }

    function monthTitle(month, year) {
        return CalendarText.fill(Translation.tr("%1 %2"), [Translation.tr(["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][month]), year]);
    }

    function periodOf() {
        if (view === "week")
            return CalendarText.fill(Translation.tr("%1 to %2"), [CalendarText.dateText(Days.mondayOf(day), Translation.tr), CalendarText.dateText(Days.shiftDay(Days.mondayOf(day), 6), Translation.tr)]);
        if (view === "agenda")
            return Translation.tr("from %1").arg(CalendarText.dateText(day, Translation.tr));
        return "";
    }

    function feedLine(feed) {
        const known = feed.fetched_at !== null;
        const time = known ? CalendarText.timeText(feed.fetched_at) : "";
        if (feed.status === "offline")
            return {
                kind: "warn",
                text: known ? CalendarText.fill(Translation.tr("%1 is offline. Its events are shown as of %2."), [feed.label, time]) : Translation.tr("%1 is offline.").arg(feed.label),
                action: Translation.tr("Check now"),
                feed: feed
            };
        const error = feed.error ?? {};
        const reason = CalendarText.refusalText(error.code ?? "", error.details?.reason ?? "", error.message ?? "", Translation.tr);
        return {
            kind: "error",
            text: known ? CalendarText.fill(Translation.tr("%1: %2. Its events are shown as of %3."), [feed.label, reason, time]) : CalendarText.fill(Translation.tr("%1: %2."), [feed.label, reason]),
            action: Translation.tr("Edit calendar"),
            feed: feed
        };
    }

    function statusLinesOf() {
        const lines = [];
        if (Calendar.statusLine !== "" && !loading)
            lines.push({
                kind: !Backend.up ? "warn" : off ? "info" : "error",
                text: Calendar.statusLine,
                action: "",
                feed: null
            });
        if (off)
            return lines;
        for (const feed of Calendar.feeds) {
            if (feed.status !== "ok")
                lines.push(feedLine(feed));
        }
        if (said !== "")
            lines.push({
                kind: "info",
                text: said,
                action: "",
                feed: null
            });
        if (Calendar.muted)
            lines.push({
                kind: "info",
                text: Translation.tr("All reminders are muted."),
                action: Translation.tr("Unmute all reminders"),
                feed: null
            });
        return lines;
    }

    function flash(text, kind) {
        flashText = text;
        flashKind = kind ?? "info";
        _flashAt = Backend.now;
    }

    function clearFlash() {
        _flashAt = -1;
        flashText = "";
    }

    function readOnly(row) {
        const feed = feedsById[row.feed];
        flash(Translation.tr("%1 events are read-only. Change them where they come from.").arg(feed?.label ?? ""));
    }

    // copy.md calendar-edit "Refused": the engine's reason inside the line, never alone.
    function refused(outcome, action) {
        if (!outcome.ok)
            flash(CalendarText.fill(Translation.tr("Could not %1: %2."), [action, outcome.text]), "error");
    }

    function arrive() {
        said = "";
        if (Calendar.openSeq !== handledSeq.value) {
            handledSeq.value = Calendar.openSeq;
            const day = Calendar.requestedDay !== "" ? Calendar.requestedDay : today;
            const hour = Calendar.requestedHour >= 0 ? Calendar.requestedHour : day === today ? new Date(Backend.now).getHours() : 9;
            show("week", day, hour);
            return;
        }
        show(view, today, new Date(Backend.now).getHours(), true);
    }

    // A move to another period of the view shown turns one page toward it, unless `still`, as on arriving.
    function show(view, day, hour, still) {
        clearFlash();
        const turn = !still && shown && view === root.view ? CalendarText.rangeOf(view, day).from - CalendarText.rangeOf(view, root.day).from : 0;
        root.view = view;
        if (turn !== 0)
            currentView.turnPage(turn, () => root.day = day);
        else
            root.day = day;
        if (view === "week")
            weekView.show(day, hour);
        else if (view === "month")
            monthView.show(day);
        focusView();
    }

    function reveal(item) {
        for (const box of [leftPanel, agendaView.list, undatedPanel.items]) {
            let inside = item;
            while (inside !== null && inside !== box)
                inside = inside.parent;
            if (inside === null)
                continue;
            const top = item.mapToItem(box.contentItem, 0, 0).y;
            if (top < box.contentY)
                box.contentY = top;
            else if (top + item.height > box.contentY + box.height)
                box.contentY = top + item.height - box.height;
            return;
        }
    }

    function focusView() {
        if (!hasViews)
            root.forceActiveFocus();
        else if (view === "week")
            weekView.grid.forceActiveFocus();
        else if (view === "month")
            monthView.grid.forceActiveFocus();
        else if (!agendaView.focusFirstRow())
            root.forceActiveFocus();
    }

    function switchTo(view) {
        show(view, root.day, weekView.activeHour);
    }

    // Focus in the Agenda's page goes with the page the turn brings.
    function page(step) {
        clearFlash();
        const to = Days.page(view, day, step);
        const agendaFocused = view === "agenda" && agendaView.focusedIndex() >= 0;
        currentView.turnPage(step, () => day = to);
        if (view === "week")
            weekView.show(Days.shiftDay(Days.mondayOf(day), weekView.activeIndex), weekView.activeHour);
        else if (view === "month")
            monthView.show(Days.shiftDay(Days.firstDayOf("month", day), monthView.activeIndex));
        else if (agendaFocused && !agendaView.focusFirstRow())
            root.forceActiveFocus();
    }

    function toggleMuted() {
        const muting = !Calendar.muted;
        Calendar.setMuted(muting, outcome => {
            if (!outcome.ok)
                root.refused(outcome, muting ? Translation.tr("mute all reminders") : Translation.tr("unmute all reminders"));
            else if (!muting)
                root.flash(Translation.tr("Reminders are on."));
        });
    }

    function newEventAtFocus() {
        if (view === "month") {
            monthViewSlot(monthView.activeIndex);
            return;
        }
        const focused = view === "week" && weekView.grid.activeFocus;
        if (view !== "week")
            show("week", today, Days.nextFullHour(Backend.now));
        const index = focused ? weekView.activeIndex : weekView.weekDays.indexOf(today);
        const hour = focused ? weekView.activeHour : Days.nextFullHour(Backend.now);
        if (!focused)
            weekView.show(today, hour);
        openCard(weekView.slot(Math.max(0, index), hour), weekView.grid);
    }

    function monthViewSlot(index) {
        openCard(monthView.slot(index), monthView.grid);
    }

    function mapSlot(slot, from) {
        const rect = from.mapToItem(root, slot.rect.x, slot.rect.y, slot.rect.width, slot.rect.height);
        return Object.assign({}, slot, {
            rect: Qt.rect(rect.x, rect.y, rect.width, rect.height)
        });
    }

    function slotAt(point) {
        const view = currentView;
        if (view === agendaView)
            return null;
        const at = view.mapFromItem(root, point.x, point.y);
        const slot = view.slotAt(at.x, at.y);
        return slot === null ? null : mapSlot(slot, view);
    }

    function openCard(slot, opener) {
        clearFlash();
        card.openAt(slot, opener);
    }

    function openEvent(row, opener, editing) {
        clearFlash();
        eventDialog.openEvent(row, opener, editing);
    }

    function deleteRow(row, opener) {
        if (row.repeats) {
            openDelete(row, opener);
            return;
        }
        Calendar.remove(row, "event", outcome => {
            if (!outcome.ok) {
                root.refused(outcome, Translation.tr("delete it"));
                return;
            }
            if (snackbar.shown)
                snackbar.undoButton.forceActiveFocus();
        });
    }

    function openDelete(row, opener) {
        eventDialog.openDelete(row, opener);
    }

    function openDatePicker(opener) {
        clearFlash();
        datePicker.open(day, opener);
    }

    // A hidden window keeps nothing open: an outside click, the clock or IPC hides it under its dialogs.
    function closeDialogs() {
        for (const dialog of [card.datePicker, card, eventDialog.datePicker, eventDialog, datePicker, addCalendarDialog, calendarEditDialog])
            dialog.close();
    }

    function refocus(opener) {
        if (!(opener?.visible ?? false))
            focusView();
    }

    function openAddCalendar(opener) {
        clearFlash();
        addCalendarDialog.open(opener);
    }

    function openEditCalendar(feed, opener) {
        clearFlash();
        calendarEditDialog.open(feed, opener);
    }

    function act(kind, row, opener) {
        clearFlash();
        if (row.source !== "local" && kind !== "open") {
            readOnly(row);
            return;
        }
        switch (kind) {
        case "open":
            openEvent(row, opener, false);
            break;
        case "edit":
            openEvent(row, opener, true);
            break;
        case "tick":
            Calendar.tick(row, outcome => root.refused(outcome, row.done_at === null ? Translation.tr("mark it done") : Translation.tr("mark it not done")));
            break;
        case "delete":
            deleteRow(row, opener);
            break;
        }
    }

    function focusedRow() {
        let item = Window.activeFocusItem;
        while (item !== null && item !== root && (item.row === undefined || item.row === null || item.row.id === undefined))
            item = item.parent;
        return item === null || item === root ? null : item.row;
    }

    function windowKey(event) {
        const shift = event.modifiers & Qt.ShiftModifier;
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return false;
        if (event.key === Qt.Key_Escape) {
            GlobalStates.calendarOpen = false;
            return true;
        }
        if (shift) {
            if (event.key !== Qt.Key_M)
                return false;
            toggleMuted();
            return true;
        }
        const row = focusedRow();
        if (row !== null && (event.key === Qt.Key_E || event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace)) {
            act(event.key === Qt.Key_E ? "edit" : "delete", row, Window.activeFocusItem);
            return true;
        }
        switch (event.key) {
        case Qt.Key_T:
            show(view, today, new Date(Backend.now).getHours());
            return true;
        case Qt.Key_N:
        case Qt.Key_PageDown:
            page(1);
            return true;
        case Qt.Key_P:
        case Qt.Key_PageUp:
            page(-1);
            return true;
        case Qt.Key_W:
            switchTo("week");
            return true;
        case Qt.Key_M:
            switchTo("month");
            return true;
        case Qt.Key_A:
            switchTo("agenda");
            return true;
        case Qt.Key_BracketLeft:
            leftShown = !leftShown;
            return true;
        case Qt.Key_BracketRight:
            rightShown = !rightShown;
            return true;
        case Qt.Key_C:
            if (hasViews)
                newEventAtFocus();
            return true;
        case Qt.Key_G:
            openDatePicker(Window.activeFocusItem);
            return true;
        case Qt.Key_U:
            if (!snackbar.shown)
                return false;
            Calendar.undo(outcome => root.refused(outcome, Translation.tr("undo it")));
            focusView();
            return true;
        }
        return false;
    }

    onViewChanged: _askPages()

    // The shown view's pages while the window shows: the period shown and the periods either side, asked
    // ahead. The view is named, not read from currentView: on a switch this runs before that follows.
    function _askPages() {
        const days = ({
                week: weekView,
                month: monthView,
                agenda: agendaView
            })[view]?.pageDays ?? ["", "", ""];
        Calendar.windowPagesWhole = view !== "agenda";
        Calendar.windowPageRanges = days.map(day => shown && hasViews && day !== "" ? CalendarText.rangeOf(view, day) : null);
    }
    onShownChanged: {
        _askPages();
        Calendar.undatedShown = shown && hasViews && (rightShown || narrow);
        if (!shown)
            closeDialogs();
    }
    onRightShownChanged: Calendar.undatedShown = shown && hasViews && (rightShown || narrow)
    onHasViewsChanged: {
        _askPages();
        Calendar.undatedShown = shown && hasViews && (rightShown || narrow);
    }
    onNarrowChanged: {
        leftShown = !narrow;
        rightShown = !narrow;
    }
    Component.onCompleted: {
        handledSeq.value = Calendar.openSeq;
        _askPages();
    }
    Component.onDestruction: {
        Calendar.windowPageRanges = [null, null, null];
        Calendar.undatedShown = false;
    }

    Keys.onPressed: event => {
        if (windowKey(event))
            event.accepted = true;
    }
    Accessible.role: Accessible.Pane
    Accessible.name: CalendarText.fill(Translation.tr("%1 | Calendar"), [periodOf() === "" ? title : CalendarText.fill(Translation.tr("%1, %2"), [title, periodOf()])])

    QtObject {
        id: handledSeq
        property int value: 0
    }

    Connections {
        target: Backend
        function onNowChanged() {
            if (root._flashAt >= 0 && Backend.now - root._flashAt >= 5000)
                root.clearFlash();
        }
    }

    Connections {
        target: root.Window.window
        function onActiveFocusItemChanged() {
            root.clearFlash();
            root.reveal(root.Window.activeFocusItem);
        }
    }

    Connections {
        target: Calendar
        function onOpenSeqChanged() {
            if (root.shown)
                root.arrive();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 12

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Flow {
                id: header
                Layout.fillWidth: true
                spacing: 8

                RippleButtonWithIcon {
                    id: todayButton
                    materialIcon: "today"
                    mainText: Translation.tr("Today")
                    Accessible.name: mainText
                    onClicked: root.show(root.view, root.today, new Date(Backend.now).getHours())
                }
                RippleButton {
                    id: previousButton
                    implicitWidth: 35
                    implicitHeight: 35
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: Translation.tr("Previous %1").arg(root.unit)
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
                    Accessible.name: Translation.tr("Next %1").arg(root.unit)
                    onClicked: root.page(1)
                    contentItem: MaterialSymbol {
                        text: "chevron_right"
                        iconSize: 19
                        horizontalAlignment: Text.AlignHCenter
                        Accessible.ignored: true
                    }
                }

                FontMetrics {
                    id: titleMetrics
                    font: heading.font
                }

                // The title after Today and the arrows (Google Calendar's order), in a slot whose width
                // comes from the header and its controls, never from the title: the slot takes the room the
                // controls leave, or a line of its own when that is less than the year's longest month
                // title, so no title or period moves a control. A title longer than its slot elides.
                Item {
                    id: titleSlot
                    readonly property real room: Math.floor(header.width - header.children.reduce((taken, item) => item === titleSlot || !item.visible ? taken : taken + item.width + header.spacing, 0))
                    width: room >= root._titleWidth(heading.font, root.day) ? room : header.width
                    height: todayButton.height

                    Row {
                        spacing: 8
                        height: parent.height

                        StyledText {
                            id: heading
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, titleSlot.width)
                            text: root.title
                            elide: Text.ElideRight
                            font.pixelSize: 17
                            font.weight: Font.Medium
                            Accessible.role: Accessible.Heading
                            TapHandler {
                                onTapped: root.show(root.view, root.today, new Date(Backend.now).getHours())
                            }
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, titleSlot.width - heading.width - parent.spacing)
                            visible: text !== ""
                            text: root.periodOf()
                            elide: Text.ElideRight
                            color: Appearance.colors.colSubtext
                        }
                    }
                }

                Row {
                    id: viewButtons
                    spacing: 2
                    Accessible.role: Accessible.Grouping
                    Accessible.name: Translation.tr("View")

                    Repeater {
                        model: [["week", Translation.tr("Week")], ["month", Translation.tr("Month")], ["agenda", Translation.tr("Agenda")]]
                        delegate: SelectionGroupButton {
                            required property var modelData
                            required property int index
                            leftmost: index === 0
                            rightmost: index === 2
                            toggled: root.view === modelData[0]
                            buttonText: modelData[1]
                            Accessible.role: Accessible.RadioButton
                            Accessible.checked: toggled
                            Accessible.name: buttonText
                            onClicked: root.switchTo(modelData[0])
                        }
                    }
                }

                RippleButtonWithIcon {
                    visible: root.narrow && root.hasViews
                    materialIcon: "event_list"
                    mainText: Translation.tr("Calendars")
                    Accessible.name: mainText
                    Accessible.expandable: true
                    Accessible.expanded: root.leftShown
                    onClicked: root.leftShown = !root.leftShown
                }
                RippleButtonWithIcon {
                    visible: root.narrow && root.hasViews
                    materialIcon: "checklist"
                    mainText: Translation.tr("Undated")
                    Accessible.name: mainText
                    Accessible.expandable: true
                    Accessible.expanded: root.rightShown
                    onClicked: root.rightShown = !root.rightShown
                }
                RippleButtonWithIcon {
                    id: newEventButton
                    visible: root.hasViews
                    materialIcon: "add"
                    Accessible.name: Translation.tr("New event")
                    mainContentComponent: Component {
                        Row {
                            spacing: 6
                            StyledText {
                                text: Translation.tr("New event")
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colOnSecondaryContainer
                            }
                            StyledText {
                                text: "c"
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colSubtext
                            }
                        }
                    }
                    onClicked: root.newEventAtFocus()
                }
                // As wide as its longer label, so muting moves nothing beside it.
                RippleButtonWithIcon {
                    id: muteButton
                    materialIcon: Calendar.muted ? "notifications_off" : "notifications"
                    mainText: Calendar.muted ? Translation.tr("Unmute all reminders") : Translation.tr("Mute all reminders")
                    Accessible.name: mainText
                    onClicked: root.toggleMuted()
                    mainContentComponent: Component {
                        Item {
                            implicitWidth: Math.ceil(Math.max(muteLabel.width, unmuteLabel.width))
                            implicitHeight: muteText.implicitHeight

                            StyledText {
                                id: muteText
                                anchors.verticalCenter: parent.verticalCenter
                                text: muteButton.mainText
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colOnSecondaryContainer
                            }
                            TextMetrics {
                                id: muteLabel
                                font: muteText.font
                                text: Translation.tr("Mute all reminders")
                            }
                            TextMetrics {
                                id: unmuteLabel
                                font: muteText.font
                                text: Translation.tr("Unmute all reminders")
                            }
                        }
                    }
                }
                RippleButton {
                    id: closeButton
                    implicitWidth: 35
                    implicitHeight: 35
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colLayer2
                    Accessible.name: Translation.tr("Close")
                    onClicked: GlobalStates.calendarOpen = false
                    contentItem: MaterialSymbol {
                        text: "close"
                        iconSize: 19
                        horizontalAlignment: Text.AlignHCenter
                        Accessible.ignored: true
                    }
                }
            }

            NextUpCard {
                id: nextUp
                Layout.fillWidth: true
                visible: root.hasViews
                strip: true
                row: root.nextRow
            }

            Repeater {
                id: statusRepeater
                model: root.statusLines
                delegate: StatusLine {
                    id: statusLine
                    required property var modelData
                    Layout.fillWidth: true
                    kind: modelData.kind
                    text: modelData.text
                    actionText: modelData.action
                    onAction: {
                        if (modelData.feed === null)
                            root.toggleMuted();
                        else if (modelData.kind === "warn")
                            Calendar.refresh(modelData.feed.id, outcome => root.refused(outcome, Translation.tr("check %1").arg(modelData.feed.label)));
                        else
                            root.openEditCalendar(modelData.feed, statusLine);
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: root.loading
            spacing: 8
            Accessible.role: Accessible.StatusBar
            Accessible.name: Translation.tr("Calendar is starting…")

            MaterialSymbol {
                Layout.alignment: Qt.AlignTop
                text: "hourglass_top"
                iconSize: 19
                color: Appearance.colors.colSubtext
                Accessible.ignored: true
            }
            StyledText {
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: true
                text: Translation.tr("Calendar is starting…")
                color: Appearance.colors.colSubtext
                Accessible.ignored: true
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.loading || root.off
        }

        Flickable {
            id: bodyFlick
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.hasViews
            clip: true
            interactive: root.narrow
            contentWidth: width
            contentHeight: root.narrow ? columns.implicitHeight : height

            GridLayout {
                id: columns
                width: bodyFlick.width
                height: root.narrow ? implicitHeight : bodyFlick.height
                columns: root.narrow ? 1 : 3
                columnSpacing: 12
                rowSpacing: 12

                Flickable {
                    id: leftPanel
                    Layout.fillWidth: root.narrow
                    Layout.preferredWidth: root.panelWidth
                    Layout.fillHeight: !root.narrow
                    Layout.preferredHeight: root.narrow ? leftColumn.implicitHeight : -1
                    Layout.alignment: Qt.AlignTop
                    visible: root.leftShown
                    clip: true
                    contentWidth: width
                    contentHeight: leftColumn.implicitHeight
                    interactive: !root.narrow && contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: leftColumn
                        width: leftPanel.width
                        spacing: 12

                        MiniMonth {
                            id: miniMonth
                            Layout.fillWidth: true
                            day: root.day
                            today: root.today
                            band: root.view === "week" ? Days.mondayOf(root.day) : ""
                            onPicked: day => root.show(root.view, day, root.weekView.activeHour)
                        }
                        FeedLegend {
                            id: feedLegend
                            Layout.fillWidth: true
                            hidden: root.hidden
                            onToggled: (key, shown) => {
                                const next = Object.assign({}, root.hidden);
                                next[key] = !shown;
                                root.hidden = next;
                            }
                            onEditRequested: (feed, opener) => root.openEditCalendar(feed, opener)
                            onAddRequested: opener => root.openAddCalendar(opener)
                        }
                    }
                }

                StackLayout {
                    id: views
                    Layout.fillWidth: true
                    Layout.fillHeight: !root.narrow
                    Layout.preferredHeight: root.narrow ? Math.max(480, bodyFlick.height) : -1
                    currentIndex: ["week", "month", "agenda"].indexOf(root.view)

                    WeekView {
                        id: weekView
                        day: root.day
                        pageRows: root.view === "week" ? root.pageRows : root.noPages
                        pageKnown: root.pageKnown
                        reducedMotion: root.reducedMotion
                        onPageDaysChanged: root._askPages()
                        feeds: root.feedsById
                        nextId: root.nextId
                        today: root.today
                        onSlotRequested: (slot, opener) => root.openCard(root.mapSlot(slot, weekView), opener)
                        onChipActed: (kind, row, opener) => root.act(kind, row, opener)
                    }
                    MonthView {
                        id: monthView
                        day: root.day
                        pageRows: root.view === "month" ? root.pageRows : root.noPages
                        pageKnown: root.pageKnown
                        reducedMotion: root.reducedMotion
                        onPageDaysChanged: root._askPages()
                        feeds: root.feedsById
                        nextId: root.nextId
                        today: root.today
                        onSlotRequested: (slot, opener) => root.openCard(root.mapSlot(slot, monthView), opener)
                        onAgendaRequested: day => root.show("agenda", day, -1)
                        onChipActed: (kind, row, opener) => root.act(kind, row, opener)
                        onPageRequested: step => root.page(step)
                    }
                    AgendaView {
                        id: agendaView
                        day: root.day
                        pageRows: root.view === "agenda" ? root.pageRows : root.noPages
                        pageKnown: root.pageKnown
                        pageTotals: Calendar.windowPages.map(list => list.total)
                        reducedMotion: root.reducedMotion
                        onPageDaysChanged: root._askPages()
                        feeds: root.feedsById
                        nextId: root.nextId
                        today: root.today
                        onMoreRequested: page => Calendar.windowPages[page].fetchMore()
                        onRowOpened: (row, opener) => root.act("open", row, opener)
                        onRowTicked: row => root.act("tick", row, null)
                        onRowReadOnly: row => root.readOnly(row)
                    }
                }

                UndatedPanel {
                    id: undatedPanel
                    Layout.fillWidth: root.narrow
                    Layout.preferredWidth: root.panelWidth
                    Layout.fillHeight: !root.narrow
                    Layout.preferredHeight: root.narrow ? 360 : -1
                    visible: root.rightShown
                    onRowOpened: (row, opener) => root.openEvent(row, opener, true)
                    onRowReadOnly: row => root.readOnly(row)
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            text: Translation.tr("n next, p previous, t today, w week, m month, a agenda, c new event, [ and ] panels, Esc close")
            wrapMode: Text.Wrap
            color: Appearance.colors.colSubtext
            font.pixelSize: Appearance.font.pixelSize.smaller
        }
    }

    Item {
        anchors.fill: parent
        z: 100

        PointHandler {
            onActiveChanged: {
                if (active)
                    root.clearFlash();
            }
        }
    }

    StatusLine {
        id: flashLine
        x: 20
        y: 20
        z: 10
        width: root.width - 40
        kind: root.flashKind
        text: root.flashText
    }

    NewEventCard {
        id: card
        slotAt: point => root.slotAt(point)
        onEditDetailsRequested: fields => root.eventDialog.openNew(fields, card.opener)
        onClosed: root.refocus(opener)
    }

    EventDialog {
        id: eventDialog
        onClosed: root.refocus(opener)
    }

    DatePickerDialog {
        id: datePicker
        onPicked: day => root.show(root.view, day, root.weekView.activeHour)
        onClosed: root.refocus(opener)
    }

    AddCalendarDialog {
        id: addCalendarDialog
        onAdded: name => root.said = Translation.tr("Added %1.").arg(name)
        onClosed: root.refocus(opener)
    }

    CalendarEditDialog {
        id: calendarEditDialog
        onClosed: root.refocus(opener)
    }

    Snackbar {
        id: snackbar
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 56
        z: 10
        onShownChanged: {
            if (!shown && (undoButton.activeFocus || root.Window.activeFocusItem === null))
                root.focusView();
        }
        onUndone: root.focusView()
    }
}
