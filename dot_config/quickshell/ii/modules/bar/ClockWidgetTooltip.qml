import "../../services/calendar.js" as CalendarText
import qs
import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

StyledPopup {
    id: root
    property string formattedDate: Qt.locale().toString(DateTime.clock.date, "dddd, MMMM dd, yyyy")
    property string formattedTime: DateTime.time
    property string formattedUptime: DateTime.uptime

    readonly property int shownMax: 5
    readonly property var restOfToday: Calendar.today.filter(row => row.done_at === null && (row.all_day || row.end_at === null || row.end_at > Backend.now))
    readonly property int todayMore: restOfToday.length - Math.min(restOfToday.length, shownMax) + Calendar.todayMore
    readonly property int undatedMore: Calendar.undatedHead.open - Math.min(Calendar.undatedHead.first.length, shownMax)
    readonly property var todayLines: restOfToday.slice(0, shownMax).map(row => CalendarText.fill(Translation.tr("%1 %2"), [row.all_day ? Translation.tr("All day") : CalendarText.timeText(row.start_at), row.title])).concat(todayMore > 0 ? [Translation.tr("... and %1 more").arg(todayMore)] : [])
    readonly property var undatedLines: Calendar.undatedHead.first.slice(0, shownMax).map((item, index) => `${index + 1}. ${item.title}`).concat(undatedMore > 0 ? [Translation.tr("... and %1 more").arg(undatedMore)] : [])

    component Section: ColumnLayout {
        id: section
        property string icon
        property string heading
        property var lines

        spacing: 0
        Layout.fillWidth: true

        RowLayout {
            spacing: 4
            Layout.fillWidth: true
            MaterialSymbol {
                text: section.icon
                color: Appearance.colors.colOnSurfaceVariant
                font.pixelSize: Appearance.font.pixelSize.large
            }
            StyledText {
                text: section.heading
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        Repeater {
            model: section.lines
            delegate: StyledText {
                required property string modelData
                Layout.fillWidth: true
                Layout.maximumWidth: 420
                elide: Text.ElideRight
                color: Appearance.colors.colOnSurfaceVariant
                text: modelData
            }
        }
    }

    ColumnLayout {
        id: columnLayout
        anchors.centerIn: parent
        spacing: 4

        // Date + Time row
        RowLayout {
            spacing: 5

            MaterialSymbol {
                fill: 0
                font.weight: Font.Medium
                text: "calendar_month"
                iconSize: Appearance.font.pixelSize.large
                color: Appearance.colors.colOnSurfaceVariant
            }
            StyledText {
                horizontalAlignment: Text.AlignLeft
                color: Appearance.colors.colOnSurfaceVariant
                text: `${root.formattedDate}`
                font.weight: Font.Medium
            }
        }

        // Uptime row
        RowLayout {
            spacing: 5
            Layout.fillWidth: true
            MaterialSymbol {
                text: "timelapse"
                color: Appearance.colors.colOnSurfaceVariant
                font.pixelSize: Appearance.font.pixelSize.large
            }
            StyledText {
                text: Translation.tr("System uptime:")
                color: Appearance.colors.colOnSurfaceVariant
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignRight
                color: Appearance.colors.colOnSurfaceVariant
                text: root.formattedUptime
            }
        }

        Section {
            visible: Calendar.hasData
            icon: "event"
            heading: Translation.tr("Today:")
            lines: root.todayLines.length > 0 ? root.todayLines : [Translation.tr("Nothing more today")]
        }

        Section {
            visible: Calendar.hasData
            icon: "checklist"
            heading: Translation.tr("Undated:")
            lines: root.undatedLines.length > 0 ? root.undatedLines : [Translation.tr("No undated items")]
        }

        StyledText {
            visible: text !== ""
            Layout.fillWidth: true
            Layout.maximumWidth: 420
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnSurfaceVariant
            text: Calendar.statusLine
        }
    }
}
