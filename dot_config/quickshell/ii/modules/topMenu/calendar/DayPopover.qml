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
// menu's frame. Esc, Close or a click outside closes it, and the Popup gives focus back to the grid.
// Rows that do not fit its height scroll inside it.
Controls.Popup {
    id: root

    property string day: ""
    property var rows: []
    property var feeds: ({}) // feed id -> FeedRow
    property string nextId: ""
    property string today: ""
    property GridFocus opener: null
    property bool reducedMotion: false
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

    // Closes without the exit motion, for a page turn that takes the day's cell away.
    function closeNow() {
        _snap = true;
        close();
    }

    property rect _cellBox: Qt.rect(0, 0, 0, 0)
    property real _top: 0
    property bool _fromKeys: false
    property bool _snap: false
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
    // It grows from the side of its cell: from its left edge when it opens to the cell's right.
    transformOrigin: x >= _cellBox.x + _cellBox.width ? Item.Left : x + width <= _cellBox.x ? Item.Right : Item.Center
    onAboutToShow: {
        _snap = false;
        if (reducedMotion) {
            opacity = 1;
            scale = 1;
        }
    }
    // Focus goes to the first row as the popover appears, not when its motion ends, its ring shown only
    // when the day was opened from the keyboard.
    onVisibleChanged: {
        if (visible)
            ((rowRepeater.itemAt(0) as CalendarRow)?.titleButton ?? closeAction).forceActiveFocus(root._fromKeys ? Qt.TabFocusReason : Qt.OtherFocusReason);
    }

    // No transition at all under reduced motion or a page turn: a disabled one still runs in a Popup.
    enter: reducedMotion ? null : growIn
    exit: reducedMotion || _snap ? null : shrinkOut

    // Growing in is a region-sized move: the default spatial duration, its fade the fast one; leaving
    // takes the fast one for both.
    Transition {
        id: growIn
        NumberAnimation {
            objectName: "growScale"
            property: "scale"
            from: 0.92
            to: 1
            duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
            easing.type: Appearance.animation.elementMoveEnter.type
            easing.bezierCurve: Appearance.animation.elementMoveEnter.bezierCurve
        }
        NumberAnimation {
            objectName: "growFade"
            property: "opacity"
            from: 0
            to: 1
            duration: Appearance.animationCurves.expressiveFastSpatialDuration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
    }
    Transition {
        id: shrinkOut
        NumberAnimation {
            objectName: "shrinkScale"
            property: "scale"
            to: 0.92
            duration: Appearance.animationCurves.expressiveFastSpatialDuration
            easing.type: Appearance.animation.elementMoveExit.type
            easing.bezierCurve: Appearance.animation.elementMoveExit.bezierCurve
        }
        NumberAnimation {
            objectName: "shrinkFade"
            property: "opacity"
            to: 0
            duration: Appearance.animationCurves.expressiveFastSpatialDuration
            easing.type: Appearance.animation.elementMoveExit.type
            easing.bezierCurve: Appearance.animation.elementMoveExit.bezierCurve
        }
    }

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
