import "../../services/calendar.js" as CalendarText
import "days.js" as Days
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root

    property var gridDays: []
    property var byDay: []
    property var feeds: ({})
    property string nextId: ""
    property string today: ""
    property string shownMonth: ""
    property int activeIndex: 0
    property bool outlined: false
    readonly property real cellWidth: width / 7
    readonly property real cellHeight: Math.max(128, height / 6)
    readonly property bool counts: cellWidth < 56
    readonly property bool showStart: cellWidth >= 150
    readonly property alias cells: cells

    signal cellClicked(int index)
    signal agendaRequested(string day, Item opener)
    signal chipActed(string kind, var row, Item opener)

    implicitHeight: 6 * 128

    function chipAt(x, y) {
        for (let index = 0; index < cells.count; index++) {
            const cell = cells.itemAt(index);
            const point = mapToItem(cell, x, y);
            if (cell.contains(point))
                return cell.controlAt(point.x, point.y);
        }
        return null;
    }

    Repeater {
        id: cells

        model: root.gridDays
        delegate: Item {
            id: cell

            required property string modelData
            required property int index
            readonly property var rows: root.byDay[index] ?? []
            readonly property bool folds: rows.length > 3
            readonly property bool isToday: modelData === root.today
            readonly property string dateName: CalendarText.dateText(modelData, Translation.tr)
            readonly property string countText: rows.length === 1 ? Translation.tr("1 event") : Translation.tr("%1 events").arg(rows.length)
            readonly property alias countButton: countButton
            readonly property alias moreButton: moreButton

            function controlAt(x, y) {
                for (const control of [countButton, moreButton]) {
                    if (control.visible && control.contains(mapToItem(control, x, y)))
                        return control;
                }
                for (let at = 0; at < chipList.count; at++) {
                    const chip = chipList.itemAt(at);
                    if (chip !== null && chip.visible && chip.contains(mapToItem(chip, x, y)))
                        return chip;
                }
                return null;
            }

            x: (index % 7) * root.cellWidth
            y: Math.floor(index / 7) * root.cellHeight
            width: root.cellWidth
            height: root.cellHeight

            Rectangle {
                anchors.fill: parent
                color: cell.isToday ? Appearance.colors.colLayer2 : "transparent"
                border.width: 1
                border.color: Appearance.colors.colOutlineVariant
            }

            MouseArea {
                anchors.fill: parent
                onClicked: root.cellClicked(cell.index)
            }

            Rectangle {
                x: 4
                y: 4
                width: 24
                height: 24
                radius: 12
                color: cell.isToday ? Appearance.colors.colPrimary : "transparent"

                StyledText {
                    anchors.centerIn: parent
                    text: String(Days.dayNumber(cell.modelData))
                    font.weight: cell.isToday ? Font.Bold : Font.Normal
                    color: cell.isToday ? Appearance.colors.colOnPrimary : Days.sameMonth(cell.modelData, root.shownMonth) ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
                }
            }

            Column {
                x: 2
                y: 30
                width: parent.width - 4
                spacing: 2

                Repeater {
                    id: chipList
                    model: RowModel {
                        rows: cell.rows
                    }
                    delegate: EventChip {
                        required property var modelData
                        required property int index
                        row: modelData
                        variant: "month"
                        feed: modelData.feed === null ? null : root.feeds[modelData.feed] ?? null
                        next: modelData.id === root.nextId
                        showStart: root.showStart
                        visible: !root.counts && (!cell.folds || index < 2)
                        width: parent.width
                        onActed: (kind, row, opener) => root.chipActed(kind, row, opener)
                    }
                }
                RippleButton {
                    id: moreButton
                    visible: !root.counts && cell.folds
                    Accessible.name: Translation.tr("%1 more").arg(cell.rows.length - 2)
                    onClicked: root.agendaRequested(cell.modelData, moreButton)
                    contentItem: StyledText {
                        text: moreButton.Accessible.name
                        color: Appearance.colors.colPrimary
                        font.underline: true
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                }
                RippleButton {
                    id: countButton
                    visible: root.counts && cell.rows.length > 0
                    width: parent.width
                    Accessible.name: CalendarText.fill(Translation.tr("%1 on %2"), [cell.countText, cell.dateName])
                    onClicked: root.agendaRequested(cell.modelData, countButton)
                    contentItem: StyledText {
                        text: cell.countText
                        wrapMode: Text.WordWrap
                        color: Appearance.colors.colPrimary
                        font.underline: true
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: root.outlined && root.activeIndex === cell.index
                color: "transparent"
                border.width: 2
                border.color: Appearance.colors.colPrimary
            }
        }
    }
}
