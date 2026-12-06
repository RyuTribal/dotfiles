pragma ComponentBehavior: Bound

import "../../../services/calendar.js" as CalendarText
import "../../calendar/days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.calendar
import QtQuick

// The Calendar tab's month (layout.md "cal-b"): six weeks from the Monday on or before the 1st, each
// cell its number, its first event as a chip and "{n} more". The whole cell is the target: a click,
// or Enter on the active cell, asks to open that day. When the number and a chip do not both fit the
// cell's height, as at large text in the fixed frame, each cell counts its events instead.
Item {
    id: root

    property var gridDays: []
    property var byDay: []
    property var feeds: ({}) // feed id -> FeedRow
    property string nextId: ""
    property string today: ""
    property string shownMonth: ""
    property int activeIndex: 0
    property bool reducedMotion: false
    // The page showing the month; the other holds the month a page turn leaves behind.
    property int live: 0
    readonly property alias grid: grid
    readonly property Repeater cells: pages.count > live ? pages.itemAt(live).cells : null
    readonly property real cellWidth: width / 7
    readonly property real cellHeight: weeks.height / 6
    readonly property real numberHeight: Math.max(18, Math.ceil(numberMetrics.height) + 3)
    readonly property real chipHeight: Math.ceil(chipMetrics.height) + 3
    readonly property bool chips: cellHeight >= 1 + numberHeight + 1 + chipHeight + 1

    property real _todayScale: 1
    property bool _turning: false

    signal opened(int index)
    signal pageRequested(int step)

    // Turns the page `step` months (sign is enough): `change` moves the month while the current page holds
    // the one left behind, then the other page takes the new month and slides in from the side of travel.
    function turnPage(step, change) {
        turn.complete();
        if (reducedMotion || step === 0) {
            change();
            return;
        }
        const from = pages.itemAt(live);
        _turning = true;
        change();
        live = 1 - live;
        _turning = false;
        turn.from = from;
        turn.to = pages.itemAt(live);
        turn.distance = (step > 0 ? 1 : -1) * Math.min(40, width / 8);
        turn.restart();
    }

    // Ends a page turn at once, as a click on a cell does, so the day opens beside its cell at rest.
    function settle() {
        turn.complete();
    }

    // Today's number grows into place once, as the tab comes into view.
    function popToday() {
        if (!reducedMotion)
            todayPop.restart();
    }

    function countText(count) {
        return count === 1 ? Translation.tr("1 event") : Translation.tr("%1 events").arg(count);
    }

    function cellLabel(index) {
        const count = (byDay[index] ?? []).length;
        const date = CalendarText.dateText(gridDays[index] ?? "", Translation.tr);
        return count === 0 ? CalendarText.fill(Translation.tr("%1, free"), [date]) : CalendarText.fill(Translation.tr("%1 on %2"), [countText(count), date]);
    }

    FontMetrics {
        id: numberMetrics
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.smaller
    }

    FontMetrics {
        id: chipMetrics
        font.family: Appearance.font.family.main
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.weight: Font.Medium
    }

    Row {
        id: weekdays
        Repeater {
            model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            delegate: StyledText {
                required property string modelData
                width: root.cellWidth
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr(modelData)
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colSubtext
            }
        }
    }

    // Two pages of six weeks: the current one shows the month and takes the pointer; on a page turn the
    // other keeps the month left behind and slides out the far side while the new month slides in.
    Item {
        id: weeks
        anchors.top: weekdays.bottom
        anchors.topMargin: 4
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true

        Repeater {
            id: pages

            model: 2
            delegate: Item {
                id: page

                required property int index
                readonly property bool current: index === root.live
                property var days: []
                property var byDay: []
                property string month: ""
                readonly property alias cells: cells
                readonly property alias shift: shift

                width: weeks.width
                height: weeks.height
                z: current ? 1 : 0
                opacity: index === 0 ? 1 : 0
                visible: current || opacity > 0
                transform: Translate {
                    id: shift
                }

                Binding on days {
                    when: page.current && !root._turning
                    value: root.gridDays
                    restoreMode: Binding.RestoreNone
                }
                Binding on byDay {
                    when: page.current && !root._turning
                    value: root.byDay
                    restoreMode: Binding.RestoreNone
                }
                Binding on month {
                    when: page.current && !root._turning
                    value: root.shownMonth
                    restoreMode: Binding.RestoreNone
                }

                Repeater {
                    id: cells

                    model: page.days
                    delegate: Item {
                        id: cell

                        required property string modelData
                        required property int index
                        readonly property var rows: page.byDay[index] ?? []
                        readonly property bool isToday: modelData === root.today
                        readonly property alias chip: chip
                        readonly property alias corner: corner
                        readonly property alias number: number

                        // The page left behind takes no click: its cell is not the month's any more.
                        function open() {
                            if (!page.current)
                                return;
                            grid.pointed(index % 7, Math.floor(index / 7));
                            root.opened(index);
                        }

                        x: (index % 7) * root.cellWidth
                        y: Math.floor(index / 7) * root.cellHeight
                        width: root.cellWidth
                        height: root.cellHeight

                        // The whole cell is the target, with the shell's hover and press state layers.
                        RippleButton {
                            anchors.fill: parent
                            focusPolicy: Qt.NoFocus
                            buttonRadius: 0
                            colBackground: cell.isToday ? Appearance.colors.colLayer2 : ColorUtils.transparentize(Appearance.colors.colLayer1Hover, 1)
                            colBackgroundHover: cell.isToday ? Appearance.colors.colLayer2Hover : Appearance.colors.colLayer1Hover
                            colRipple: cell.isToday ? Appearance.colors.colLayer2Active : Appearance.colors.colLayer1Active
                            Accessible.ignored: true
                            onClicked: cell.open()
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            border.width: 1
                            border.color: Appearance.colors.colOutlineVariant
                        }

                        Rectangle {
                            id: number
                            x: 4
                            y: 1
                            width: Math.max(root.numberHeight, dayNumber.implicitWidth + 8)
                            height: root.numberHeight
                            radius: height / 2
                            scale: cell.isToday ? root._todayScale : 1
                            color: cell.isToday ? Appearance.colors.colPrimary : "transparent"

                            StyledText {
                                id: dayNumber
                                anchors.centerIn: parent
                                text: String(Days.dayNumber(cell.modelData))
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: cell.isToday ? Font.DemiBold : Font.Normal
                                color: cell.isToday ? Appearance.colors.colOnPrimary : Days.sameMonth(cell.modelData, page.month) ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
                            }
                        }

                        StyledText {
                            id: corner
                            anchors.left: number.right
                            anchors.leftMargin: 4
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: number.verticalCenter
                            horizontalAlignment: Text.AlignRight
                            visible: text !== ""
                            text: root.chips ? (cell.rows.length > 1 ? Translation.tr("%1 more").arg(cell.rows.length - 1) : "") : cell.rows.length > 0 ? root.countText(cell.rows.length) : ""
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            font.weight: Font.Medium
                            color: Appearance.colors.colPrimary
                        }

                        // A chip that arrives with the month's rows fades in; the page left behind keeps its own.
                        Loader {
                            id: chip
                            x: 3
                            y: number.y + number.height + 1
                            width: parent.width - 6
                            height: root.chipHeight
                            active: root.chips && cell.rows.length > 0
                            onLoaded: {
                                if (page.current && !root.reducedMotion)
                                    chipFade.restart();
                            }
                            sourceComponent: EventChip {
                                row: cell.rows[0]
                                variant: "month"
                                showStart: false
                                feed: cell.rows[0].feed === null ? null : root.feeds[cell.rows[0].feed] ?? null
                                next: cell.rows[0].id === root.nextId
                                button.focusPolicy: Qt.NoFocus
                                onActed: cell.open()
                            }
                        }

                        NumberAnimation {
                            id: chipFade
                            objectName: "chipFade"
                            target: chip.item
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: Appearance.animationCurves.expressiveFastSpatialDuration
                            easing.type: Appearance.animation.elementMoveFast.type
                            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: page.current && grid.outlined && root.activeIndex === cell.index
                            color: "transparent"
                            border.width: 2
                            border.color: Appearance.colors.colPrimary
                        }
                    }
                }
            }
        }
    }

    // The page turn, a region-sized move on the shell's spatial durations: the new month enters from the
    // side of travel over the default spatial duration on elementMoveEnter's curve and fades in over the
    // fast one; the month left behind slides out over the fast one on elementMoveExit's curve.
    ParallelAnimation {
        id: turn
        objectName: "turn"

        property Item from: null
        property Item to: null
        property real distance: 0

        // The month left behind is gone in the first half of the turn, so two grids never sit on top
        // of each other for long: elementMoveFast's curve, which starts fast, over half the entering slide.
        NumberAnimation {
            objectName: "leaveFade"
            target: turn.from
            property: "opacity"
            to: 0
            duration: Appearance.animationCurves.expressiveDefaultSpatialDuration / 2
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
        NumberAnimation {
            objectName: "leaveSlide"
            target: turn.from?.shift ?? null
            property: "x"
            to: -turn.distance
            duration: Appearance.animationCurves.expressiveFastSpatialDuration
            easing.type: Appearance.animation.elementMoveExit.type
            easing.bezierCurve: Appearance.animation.elementMoveExit.bezierCurve
        }
        NumberAnimation {
            objectName: "enterFade"
            target: turn.to
            property: "opacity"
            from: 0
            to: 1
            duration: Appearance.animationCurves.expressiveFastSpatialDuration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
        NumberAnimation {
            objectName: "enterSlide"
            target: turn.to?.shift ?? null
            property: "x"
            from: turn.distance
            to: 0
            duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
            easing.type: Appearance.animation.elementMoveEnter.type
            easing.bezierCurve: Appearance.animation.elementMoveEnter.bezierCurve
        }
    }

    // On clickBounce's curve, the fast spatial one, over its own duration.
    NumberAnimation {
        id: todayPop
        objectName: "todayPop"
        target: root
        property: "_todayScale"
        from: 0.6
        to: 1
        duration: Appearance.animationCurves.expressiveFastSpatialDuration
        easing.type: Appearance.animation.clickBounce.type
        easing.bezierCurve: Appearance.animation.clickBounce.bezierCurve
    }

    WheelHandler {
        property int pending: 0
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            pending += event.angleDelta.y;
            if (Math.abs(pending) < 120)
                return;
            root.pageRequested(pending < 0 ? 1 : -1);
            pending = 0;
        }
    }

    GridFocus {
        id: grid
        columns: 7
        firstRow: 0
        lastRow: 5
        column: root.activeIndex % 7
        row: Math.floor(root.activeIndex / 7)
        Accessible.name: root.cellLabel(root.activeIndex)
        onMoved: (column, row) => root.activeIndex = row * 7 + column
        onEntered: root.opened(root.activeIndex)
    }
}
