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
import QtQuick.Controls

// The Calendar tab's month (layout.md "cal-b"): six weeks from the Monday on or before the 1st, each
// cell its number, its first event as a chip and "{n} more". The whole cell is the target: a click,
// or Enter on the active cell, asks to open that day. When the number and a chip do not both fit the
// cell's height, as at large text in the fixed frame, each cell counts its events instead.
Item {
    id: root

    property var feeds: ({}) // feed id -> FeedRow
    property string nextId: ""
    property string today: ""
    // A day of the month shown; "" while there is none.
    property string shownMonth: ""
    // The rows of each page's month, by page (Calendar.tabMonths' items).
    property var pageRows: [[], [], []]
    property int activeIndex: 0
    property bool reducedMotion: false
    readonly property alias pageDays: pager.pageDays
    readonly property alias shownPage: pager.shownPage
    readonly property alias grid: grid
    readonly property Repeater cells: pager.shownContent?.cells ?? null
    readonly property real cellWidth: width / 7
    readonly property real cellHeight: pager.height / 6
    readonly property real numberHeight: Math.max(18, Math.ceil(numberMetrics.height) + 3)
    readonly property real chipHeight: Math.ceil(chipMetrics.height) + 3
    readonly property bool chips: cellHeight >= 1 + numberHeight + 1 + chipHeight + 1

    property real _todayScale: 1

    signal opened(int index)
    signal pageRequested(int step)

    // Turns one page toward the month `change` moves to (PeriodPager.turnPage).
    function turnPage(step, change) {
        pager.turnPage(step, change);
    }

    // Ends a page turn at once, as a click on a cell does, so the day opens beside its cell at rest.
    function settle() {
        pager.settle();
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
        const page = pager.shownContent;
        const count = (page?.byDay[index] ?? []).length;
        const date = CalendarText.dateText(page?.days[index] ?? "", Translation.tr);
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

    // The month's pages, on the top menu's own paging, so a turn is its tab switch. The arrows, the wheel
    // and Today turn it.
    PeriodPager {
        id: pager
        period: "month"
        anchors.top: weekdays.bottom
        anchors.topMargin: 4
        anchors.bottom: parent.bottom
        width: parent.width
        shownDay: root.shownMonth
        pageRows: root.pageRows
        reducedMotion: root.reducedMotion
        pageDelegate: tabPage
    }

    // A page: six weeks of cells. Only the current page's cells take the pointer.
    Component {
        id: tabPage

        Item {
            id: page

            required property PeriodPager.PeriodPage periodPage
            readonly property bool current: periodPage.current
            readonly property string month: periodPage.day
            readonly property var days: periodPage.range === null ? [] : Days.daysFrom(CalendarText.dayOf(periodPage.range.from), 42)
            readonly property var byDay: periodPage.range === null ? [] : Days.rowsByDay(days, periodPage.rows, periodPage.range.from, periodPage.range.to)
            readonly property alias cells: cells

            anchors.fill: parent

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

                    // A chip that arrives with the shown month's rows fades in; one a page already holds as it
                    // comes into view is simply there.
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
