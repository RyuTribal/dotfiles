import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

Item {
    id: root

    property var parts: [] // Days.overlap(Days.timedParts(...)) for the week
    property var weekDays: []
    property var feeds: ({})
    property string nextId: ""
    property int todayIndex: -1
    property real nowMinutes: 0
    property int activeIndex: 0
    property int activeHour: 8
    property bool outlined: false
    property bool showAdd: false
    readonly property real hourHeight: 48
    readonly property real dayWidth: width / 7
    readonly property real cascadeIndent: 24
    readonly property alias chips: chipRepeater
    readonly property alias addButton: addButton

    signal cellClicked(int index, int hour)
    signal addRequested
    signal chipActed(string kind, var row, Item opener)

    implicitHeight: 24 * hourHeight

    function chipAt(x, y) {
        for (let index = 0; index < chipRepeater.count; index++) {
            const chip = chipRepeater.itemAt(index);
            if (chip !== null && x >= chip.x && x < chip.x + chip.width && y >= chip.y && y < chip.y + chip.height)
                return chip;
        }
        return null;
    }

    function chipsIn(index, hour) {
        const list = [];
        for (let at = 0; at < chipRepeater.count; at++) {
            const chip = chipRepeater.itemAt(at);
            if (chip !== null && chip.part.day === weekDays[index] && Math.floor(chip.part.startMin / 60) === hour)
                list.push(chip);
        }
        return list;
    }

    Rectangle {
        visible: root.todayIndex >= 0
        x: root.todayIndex * root.dayWidth
        width: root.dayWidth
        height: root.height
        color: Appearance.colors.colLayer2
    }

    Repeater {
        model: 24
        delegate: Rectangle {
            required property int index
            y: index * root.hourHeight
            width: root.width
            height: 1
            color: Appearance.colors.colOutlineVariant
        }
    }

    Repeater {
        model: 6
        delegate: Rectangle {
            required property int index
            x: (index + 1) * root.dayWidth
            width: 1
            height: root.height
            color: Appearance.colors.colOutlineVariant
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mouse => root.cellClicked(Math.min(6, Math.floor(mouse.x / root.dayWidth)), Math.min(23, Math.floor(mouse.y / root.hourHeight)))
    }

    Repeater {
        id: chipRepeater
        model: RowModel {
            rows: root.parts
        }
        delegate: EventChip {
            required property var modelData
            readonly property var part: modelData
            readonly property real slotWidth: (root.dayWidth - 2 - modelData.indent * root.cascadeIndent) / modelData.cols

            row: modelData.row
            feed: modelData.row.feed === null ? null : root.feeds[modelData.row.feed] ?? null
            narrow: modelData.cols > 1 || modelData.indent > 0 || timeWidth.advanceWidth + 16 > slotWidth
            next: modelData.row.id === root.nextId
            x: root.weekDays.indexOf(modelData.day) * root.dayWidth + 1 + modelData.indent * root.cascadeIndent + modelData.col * slotWidth
            y: modelData.startMin / 60 * root.hourHeight + 1
            width: slotWidth - 1
            height: Math.max(implicitHeight, (modelData.endMin - modelData.startMin) / 60 * root.hourHeight - 2)
            z: 1 + modelData.indent
            onActed: (kind, row, opener) => root.chipActed(kind, row, opener)

            TextMetrics {
                id: timeWidth
                font.pixelSize: Appearance.font.pixelSize.smaller
                text: "00:00 to 00:00"
            }
        }
    }

    Rectangle {
        objectName: "nowLine"
        visible: root.todayIndex >= 0
        x: root.todayIndex * root.dayWidth
        y: root.nowMinutes / 60 * root.hourHeight - 1
        z: 20
        width: root.dayWidth
        height: 2
        color: Appearance.colors.colPrimary

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: -4
            width: 8
            height: 8
            radius: 4
            color: Appearance.colors.colPrimary
        }
    }

    RippleButton {
        id: addButton
        visible: root.showAdd && root.todayIndex >= 0
        x: root.todayIndex * root.dayWidth + 4
        y: Math.floor(root.nowMinutes / 60) * root.hourHeight + 4
        z: 21
        Accessible.name: Translation.tr("Add")
        onClicked: root.addRequested()
        contentItem: StyledText {
            text: Translation.tr("Add")
            color: Appearance.colors.colPrimary
            font.underline: true
        }
    }

    Rectangle {
        visible: root.outlined && root.activeHour >= 0
        x: root.activeIndex * root.dayWidth
        y: root.activeHour * root.hourHeight
        z: 30
        width: root.dayWidth
        height: root.hourHeight
        color: "transparent"
        border.width: 2
        border.color: Appearance.colors.colPrimary
    }
}
