pragma ComponentBehavior: Bound

import "../../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.calendar
import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts

// A day of the Calendar tab's month (layout.md "cal-b", region `day`): its rows as list rows, Close and
// Show in calendar, beside the day's cell over the month and inside the tab, which is inside the top
// menu's frame. Esc, Close or a click outside closes it, and focus goes back to `opener`. Rows that do
// not fit its height scroll inside it.
Controls.Popup {
    id: root

    property string day: ""
    property var rows: []
    property var feeds: ({}) // feed id -> FeedRow
    property string nextId: ""
    property string today: ""
    property GridFocus opener: null
    readonly property string heading: day === "" ? "" : day === today ? CalendarText.fill(Translation.tr("Today, %1"), [CalendarText.dateText(day, Translation.tr)]) : CalendarText.dateText(day, Translation.tr)
    readonly property alias closeButton: closeAction
    readonly property alias rowColumn: rowColumn

    signal showRequested(string day)
    signal rowOpenRequested(var row)
    signal tickRequested(var row)
    signal readOnlyRequested(var row)

    // Beside `cell` (an item of the month) within the popover's parent (the tab): to its right where it
    // fits, else to its left, else over it; top-aligned with `top`, moved up so it ends inside the parent.
    function openBeside(day, cell, top) {
        root.day = day;
        _fromKeys = opener !== null && opener.outlined;
        _cellBox = cell.mapToItem(parent, 0, 0, cell.width, cell.height);
        _top = top;
        open();
    }

    property rect _cellBox: Qt.rect(0, 0, 0, 0)
    property real _top: 0
    property bool _fromKeys: false
    readonly property real _areaWidth: parent?.width ?? 0
    readonly property real _areaHeight: parent?.height ?? 0

    x: _cellBox.x + _cellBox.width + 4 + width <= _areaWidth ? _cellBox.x + _cellBox.width + 4 : _cellBox.x - width - 4 >= 0 ? _cellBox.x - width - 4 : Math.max(0, Math.min(_cellBox.x, _areaWidth - width))
    y: Math.max(0, Math.min(_top, _areaHeight - height))
    width: Math.min(480, _areaWidth - 16)
    height: Math.min(implicitHeight, _areaHeight)
    padding: 20
    modal: false
    focus: true
    closePolicy: Controls.Popup.CloseOnEscape | Controls.Popup.CloseOnReleaseOutside
    // Focus goes to the first row, its ring shown only when the day was opened from the keyboard.
    onOpened: ((rowRepeater.itemAt(0) as CalendarRow)?.titleButton ?? closeAction).forceActiveFocus(root._fromKeys ? Qt.TabFocusReason : Qt.OtherFocusReason)
    onClosed: root.opener?.forceActiveFocus(Qt.OtherFocusReason)

    background: Rectangle {
        color: Appearance.colors.colSurfaceContainerHigh
        radius: Appearance.rounding.normal
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
    }

    contentItem: ColumnLayout {
        spacing: 12

        StyledText {
            Layout.fillWidth: true
            text: root.heading
            font.pixelSize: Appearance.font.pixelSize.large
            font.weight: Font.Medium
            wrapMode: Text.Wrap
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: rowColumn.implicitHeight + 8
            contentHeight: rowColumn.implicitHeight + 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height
            Controls.ScrollBar.vertical: Controls.ScrollBar {}

            Column {
                id: rowColumn
                // Inset by the Next row's ring, which a row draws 4 px outside itself.
                x: 4
                y: 4
                width: parent.width - 8
                spacing: 10

                Repeater {
                    id: rowRepeater
                    model: RowModel {
                        rows: root.rows
                    }
                    delegate: CalendarRow {
                        required property var modelData
                        width: rowColumn.width
                        row: modelData
                        feed: modelData.feed === null ? null : root.feeds[modelData.feed] ?? null
                        next: modelData.id === root.nextId
                        onOpenRequested: row => root.rowOpenRequested(row)
                        onTickRequested: row => root.tickRequested(row)
                        onReadOnlyRequested: row => root.readOnlyRequested(row)
                    }
                }

                StyledText {
                    width: rowColumn.width
                    visible: root.rows.length === 0
                    text: CalendarText.fill(Translation.tr("Nothing planned on %1."), [CalendarText.dateText(root.day, Translation.tr)])
                    wrapMode: Text.Wrap
                    color: Appearance.colors.colSubtext
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: 8

            CalendarButton {
                id: closeAction
                buttonText: Translation.tr("Close")
                onClicked: root.close()
            }
            CalendarButton {
                variant: "primary"
                buttonText: Translation.tr("Show in calendar")
                onClicked: {
                    root.close();
                    root.showRequested(root.day);
                }
            }
        }
    }
}
