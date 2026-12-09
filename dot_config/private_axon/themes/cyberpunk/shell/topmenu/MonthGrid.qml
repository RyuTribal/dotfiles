pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.theme
import qs.surfaces.top_menu as Base
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// The Calendar tab's month (Calendar board .grid, with the chips of Ivan's mockup B): six weeks from the
// Monday on or before the 1st, as cells 4 px apart on void, the other months' days bare in the third ink,
// today a red plate cut at the bottom right. Each cell holds its number, its first event as a chip and
// "+{n}" for the rest. The whole cell is the target: a click, or Enter on the active cell, asks to open
// that day. When the number and a chip do not both fit the cell's height, each cell counts its events
// instead. It is drawn on the base MonthPages, so its pages, the active cell the arrow keys move (marked
// by cyan brackets), the wheel and what a cell opens are the base tab's.
Base.MonthPages {
    id: root

    readonly property real numberHeight: Math.ceil(numberMetrics.height)
    readonly property real chipHeight: Math.ceil(chipMetrics.height) + 2
    // The number's line, a 2px gap and the chip between 2px insets: the menu's 40px cells hold them at
    // the theme's sizes, so the month shows its first rows.
    readonly property bool chips: cellHeight >= 2 + numberHeight + 2 + chipHeight + 2

    gap: 4
    pagesTop: weekdays.height + 8

    FontMetrics {
        id: numberMetrics
        font.family: Type.mono
        font.pixelSize: 13
    }

    FontMetrics {
        id: chipMetrics
        font.family: Type.ui
        font.pixelSize: 11
        font.weight: Font.DemiBold
    }

    Stutter {
        id: todayStutter
        objectName: "todayStutter"
        target: root
    }

    Row {
        id: weekdays
        spacing: root.gap

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            delegate: Lbl {
                required property string modelData
                width: root.cellWidth
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                tone: "ink"
            }
        }
    }

    cell: Component {
        Base.MonthDay {
            id: cell

            readonly property alias chip: chip
            readonly property alias corner: corner
            readonly property alias number: number
            readonly property alias plate: plate

            // Today's plate stutters on once, as the tab comes into view: the page's one accent [motion 7].
            Connections {
                target: root
                enabled: cell.isToday && (cell.page?.current ?? false)
                function onTodayPops() {
                    todayStutter.target = plate;
                    todayStutter.restart();
                }
            }

            CutFrame {
                id: plate
                objectName: "plate"
                anchors.fill: parent
                cut: 8
                cutTopRight: false
                cutBottomRight: cell.isToday
                fill: {
                    if (cell.isToday)
                        return pointer.pressed ? Neon.redHi : Neon.red;
                    if (pointer.pressed)
                        return Neon.redFill;
                    return cell.inMonth || pointer.containsMouse ? Theme.faded(Neon.void2, 0.5) : "transparent";
                }
                border: pointer.containsMouse && !cell.isToday ? Neon.line : "transparent"
            }

            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: cell.open()
            }

            Line {
                id: number
                x: cell.rows.length > 0 ? 8 : (parent.width - width) / 2
                y: cell.rows.length > 0 ? 2 : (parent.height - height) / 2
                height: root.numberHeight
                verticalAlignment: Text.AlignVCenter
                text: String(DomainScripts.days.dayNumber(cell.modelData))
                font.family: Type.mono
                font.pixelSize: 13
                color: cell.isToday ? Neon.void0 : cell.inMonth ? Neon.ink : Neon.ink3
            }

            Line {
                id: corner
                objectName: "corner"
                anchors.left: number.right
                anchors.leftMargin: 6
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: number.verticalCenter
                horizontalAlignment: Text.AlignRight
                visible: text !== ""
                text: root.chips ? (cell.rows.length > 1 ? "+%1".arg(cell.rows.length - 1) : "") : cell.rows.length > 0 ? root.countText(cell.rows.length) : ""
                elide: Text.ElideRight
                font.family: root.chips ? Type.mono : Type.ui
                font.weight: Font.DemiBold
                font.pixelSize: 11
                color: cell.isToday ? Neon.void0 : Neon.redMid
            }

            // A chip that arrives with the shown month's rows fades in; one a page already holds as it
            // comes into view is simply there.
            Loader {
                id: chip
                x: 4
                y: parent.height - height - 2
                width: parent.width - 8
                height: root.chipHeight
                active: root.chips && cell.rows.length > 0
                onLoaded: {
                    if ((cell.page?.current ?? false) && !root.reducedMotion)
                        chipFade.restart();
                }
                sourceComponent: MonthChip {
                    row: cell.rows[0]
                    feed: root.tab.feedOf(cell.rows[0])
                    next: cell.rows[0].id === root.nextId
                    onToday: cell.isToday
                }
            }

            NumberAnimation {
                id: chipFade
                objectName: "chipFade"
                target: chip.item
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.rowFade
            }

            Brackets {
                x: -3
                y: -3
                width: parent.width + 6
                height: parent.height + 6
                arm: 6
                shown: (cell.page?.current ?? false) && root.grid.outlined && root.activeIndex === cell.index
                colour: Neon.cy
            }
        }
    }
}
