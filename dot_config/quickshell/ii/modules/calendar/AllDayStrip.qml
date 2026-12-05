import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root

    property var byDay: [] // seven lists of rows
    property var feeds: ({})
    property string nextId: ""
    property int todayIndex: -1
    property real gutter: 48
    property int activeIndex: 0
    property bool active: false
    property bool outlined: false
    readonly property real dayWidth: (width - gutter) / 7
    readonly property real tallest: {
        let most = 0;
        for (let index = 0; index < cells.count; index++)
            most = Math.max(most, cells.itemAt(index)?.implicitHeight ?? 0);
        return most;
    }

    signal cellClicked(int index)
    signal chipActed(string kind, var row, Item opener)

    implicitHeight: Math.max(28, tallest)

    function chipAt(x, y) {
        for (let index = 0; index < cells.count; index++) {
            const cell = cells.itemAt(index);
            const point = mapToItem(cell, x, y);
            if (cell.contains(point))
                return cell.chipAt(point.x, point.y);
        }
        return null;
    }

    Rectangle {
        visible: root.todayIndex >= 0
        x: root.gutter + root.todayIndex * root.dayWidth
        width: root.dayWidth
        height: root.height
        color: Appearance.colors.colLayer2
    }

    StyledText {
        width: root.gutter - 4
        y: 6
        text: Translation.tr("All day")
        color: Appearance.colors.colSubtext
        font.pixelSize: Appearance.font.pixelSize.smaller
        horizontalAlignment: Text.AlignRight
    }

    Repeater {
        id: cells

        model: 7
        delegate: Item {
            id: cell

            required property int index
            readonly property var rows: root.byDay[index] ?? []
            property bool expanded: false
            readonly property bool folds: rows.length >= 3

            function chipAt(x, y) {
                for (let at = 0; at < chipList.count; at++) {
                    const chip = chipList.itemAt(at);
                    if (chip !== null && chip.visible && chip.contains(mapToItem(chip, x, y)))
                        return chip;
                }
                return null;
            }

            x: root.gutter + index * root.dayWidth
            width: root.dayWidth
            height: root.height
            implicitHeight: column.implicitHeight + 4

            MouseArea {
                anchors.fill: parent
                onClicked: root.cellClicked(cell.index)
            }

            Column {
                id: column
                x: 1
                y: 2
                width: parent.width - 2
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
                        variant: "allday"
                        feed: modelData.feed === null ? null : root.feeds[modelData.feed] ?? null
                        next: modelData.id === root.nextId
                        visible: !cell.folds || cell.expanded || index < 2
                        width: column.width
                        onActed: (kind, row, opener) => root.chipActed(kind, row, opener)
                    }
                }
                RippleButton {
                    id: more
                    visible: cell.folds
                    Accessible.name: cell.expanded ? Translation.tr("Show fewer") : Translation.tr("%1 more").arg(cell.rows.length - 2)
                    Accessible.expandable: true
                    Accessible.expanded: cell.expanded
                    onClicked: cell.expanded = !cell.expanded
                    contentItem: StyledText {
                        text: more.Accessible.name
                        color: Appearance.colors.colPrimary
                        font.underline: true
                        font.pixelSize: Appearance.font.pixelSize.smaller
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                visible: root.outlined && root.active && root.activeIndex === cell.index
                color: "transparent"
                border.width: 2
                border.color: Appearance.colors.colPrimary
            }
        }
    }
}
