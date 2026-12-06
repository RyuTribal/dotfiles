import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// The next event (06 and 07 specs "Next up card"): on the tab a tonal card; under the window's header
// a `strip` in one line. `row` null hides the card, and the strip says nothing is planned.
Rectangle {
    id: root

    property var row: null
    property bool strip: false
    // The event's first reminder from calendar.get, asked once per row id; -1 until it answers or refused.
    readonly property int reminderMin: row !== null && _reminder.id === row.id ? _reminder.min : -1
    property double now: Backend.now
    // The engine's NOTICE_SNOOZE_MINUTES, which its own notice snoozes by too.
    readonly property int snoozeMinutes: 10

    readonly property bool snoozable: row !== null && row.reminded && !Calendar.muted
    readonly property bool laterDay: !strip && row !== null && CalendarText.dayOf(row.start_at) !== Calendar.day
    readonly property string countdown: row === null ? "" : CalendarText.countdownText(row.start_at, now, Translation.tr, row.all_day)
    readonly property string timeLine: row === null ? "" : row.all_day ? Translation.tr("All day, %1").arg(CalendarText.dateText(row.start_at, Translation.tr)) : CalendarText.fill(Translation.tr("%1 to %2"), [CalendarText.timeText(row.start_at), CalendarText.timeText(row.end_at)])
    readonly property string reminderLine: row === null || Calendar.muted ? "" : !(row.reminder || row.reminded) ? Translation.tr("No reminder") : reminderMin >= 0 ? Translation.tr("Reminder %1 min before").arg(reminderMin) : ""
    readonly property string mutedLine: !Calendar.muted ? "" : strip ? Translation.tr("All reminders are muted.") : Translation.tr("All reminders are muted. Snooze %1 min is off.").arg(snoozeMinutes)
    readonly property string laterLine: !laterDay ? "" : CalendarText.fill(Translation.tr("Nothing more today. Next is %1, %2 at %3, in %4 h %5 min."), [row.title, CalendarText.dateText(row.start_at, Translation.tr), CalendarText.timeText(row.start_at), Math.floor(Math.max(0, row.start_at - now) / 3600000), Math.floor(Math.max(0, row.start_at - now) / 60000) % 60])

    property var _rowAtPress: null
    property string _askedId: ""
    property var _reminder: ({
            id: "",
            min: -1
        })

    function _askReminder() {
        if (row === null || !(row.reminder || row.reminded) || row.id === _askedId)
            return;
        const id = row.id;
        _askedId = id;
        Calendar.get(id, outcome => {
            if (outcome.ok && root._askedId === id)
                root._reminder = {
                    id: id,
                    min: outcome.result.reminders[0] ?? -1
                };
        });
    }

    // The widest countdown the card can show, in `font` (countdownMetrics measures in it): every form
    // countdownText gives, at its widest numbers and on each weekday.
    function _countdownWidth(font) {
        const tr = Translation.tr;
        const forms = [tr("now"), tr("tomorrow"), tr("in %1 min").arg(59), CalendarText.fill(tr("in %1 h %2 min"), [23, 59])];
        for (let day = 0; day < 7; day++) {
            const at = new Date(2026, 11, 28 + day, 23, 59).getTime();
            forms.push(CalendarText.dateText(at, tr), tr("tomorrow, %1").arg(CalendarText.timeText(at)), CalendarText.fill(tr("%1, %2"), [CalendarText.dateText(at, tr), CalendarText.timeText(at)]));
        }
        return Math.ceil(Math.max(...forms.map(form => countdownMetrics.advanceWidth(form))));
    }

    function _snooze() {
        const pressed = _rowAtPress ?? row;
        _rowAtPress = null;
        Calendar.snooze(pressed.id, snoozeMinutes, null);
    }

    onRowChanged: _askReminder()
    Component.onCompleted: _askReminder()

    visible: strip || row !== null
    implicitHeight: body.implicitHeight + (strip ? 10 : 32)
    implicitWidth: body.implicitWidth + (strip ? 29 : 37)
    radius: strip ? 8 : Appearance.rounding.normal
    color: strip ? "transparent" : Appearance.colors.colPrimaryContainer

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 5
        radius: 2
        color: Appearance.colors.colPrimary
    }

    Flow {
        id: body
        anchors.fill: parent
        anchors.leftMargin: root.strip ? 17 : 21
        anchors.rightMargin: root.strip ? 12 : 16
        anchors.topMargin: root.strip ? 5 : 16
        anchors.bottomMargin: root.strip ? 5 : 16
        spacing: root.strip ? 8 : 16

        // As wide as the widest countdown, so a tick of the countdown moves nothing after it.
        ColumnLayout {
            width: Math.max(implicitWidth, root._countdownWidth(countdownMetrics.font))
            spacing: 2

            FontMetrics {
                id: countdownMetrics
                font: countdownText.font
            }

            StyledText {
                text: Translation.tr("Next up")
                color: root.strip ? Appearance.colors.colSubtext : Appearance.colors.colOnPrimaryContainer
                font.pixelSize: Appearance.font.pixelSize.smaller
            }
            StyledText {
                id: countdownText
                visible: root.countdown !== "" && !root.laterDay
                text: root.countdown
                color: root.strip ? Appearance.colors.colOnLayer1 : Appearance.colors.colOnPrimaryContainer
                font.family: Appearance.font.family.title
                font.pixelSize: root.strip ? 17 : Appearance.font.pixelSize.huge
            }
        }

        ColumnLayout {
            width: root.strip ? implicitWidth : Math.min(implicitWidth, body.width)
            spacing: 2

            StyledText {
                visible: root.row === null
                text: Translation.tr("Nothing planned in the next days.")
                color: Appearance.colors.colSubtext
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.laterDay
                text: root.laterLine
                wrapMode: Text.Wrap
                color: Appearance.colors.colOnPrimaryContainer
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.row !== null && !root.laterDay
                text: root.row?.title ?? ""
                wrapMode: Text.Wrap
                color: root.strip ? Appearance.colors.colOnLayer1 : Appearance.colors.colOnPrimaryContainer
                font.pixelSize: Appearance.font.pixelSize.larger
            }
            StyledText {
                visible: root.row !== null && !root.laterDay
                text: root.timeLine
                color: Appearance.colors.colSubtext
            }
            StyledText {
                visible: root.reminderLine !== "" && !root.laterDay
                text: root.reminderLine
                color: Appearance.colors.colSubtext
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.mutedLine !== "" && root.row !== null
                text: root.mutedLine
                wrapMode: Text.Wrap
                color: Appearance.colors.colSubtext
            }
            RippleButton {
                id: snooze
                visible: root.snoozable && !root.laterDay
                colBackground: Appearance.colors.colPrimary
                colBackgroundHover: Appearance.colors.colPrimaryHover
                colRipple: Appearance.colors.colPrimaryActive
                Accessible.name: Translation.tr("Snooze %1 min").arg(root.snoozeMinutes)
                downAction: () => root._rowAtPress = root.row
                onClicked: root._snooze()
                contentItem: StyledText {
                    text: Translation.tr("Snooze %1 min").arg(root.snoozeMinutes)
                    color: Appearance.colors.colOnPrimary
                    font.underline: snooze.visualFocus
                }
            }
        }
    }
}
