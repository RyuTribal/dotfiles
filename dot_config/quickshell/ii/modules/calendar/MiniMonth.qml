import "../../services/calendar.js" as CalendarText
import "calendar_layout.js" as CalendarLayout
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Mini month (07 specs "Mini month"): the month of `shownMonth` as six weeks from the Monday on or
// before its 1st, with previous and next month buttons. The day grid is one tab stop: the arrows move
// `activeDay` by a day or a week inside the grid, and Enter, Space or a click picks it. `day` is the
// selected day, "" for none.
ColumnLayout {
    id: root

    property string day: ""
    property string shownMonth: day !== "" ? day : today
    property string today: Calendar.day
    property string activeDay: day !== "" ? day : today
    property string band: ""
    readonly property string _bandEnd: band === "" ? "" : CalendarText.dayOf(new Date(_civil(band).getFullYear(), _civil(band).getMonth(), _civil(band).getDate() + 6).getTime())
    readonly property alias grid: grid
    readonly property var cells: _cellsOf(shownMonth)

    signal picked(string day)

    function _civil(day) {
        const parts = day.split("-").map(Number);
        return new Date(parts[0], parts[1] - 1, parts[2]);
    }

    function _cellsOf(month) {
        if (month === "")
            return [];
        const first = _civil(month);
        first.setDate(1);
        const lead = (first.getDay() + 6) % 7;
        const cells = [];
        for (let index = 0; index < 42; index++)
            cells.push(CalendarText.dayOf(new Date(first.getFullYear(), first.getMonth(), 1 - lead + index).getTime()));
        return cells;
    }

    function showMonth(by) {
        const first = _civil(shownMonth);
        shownMonth = CalendarText.dayOf(new Date(first.getFullYear(), first.getMonth() + by, 1).getTime());
        if (!cells.includes(activeDay))
            activeDay = shownMonth;
    }

    function _move(by) {
        const index = cells.indexOf(activeDay) + by;
        if (index >= 0 && index < cells.length)
            activeDay = cells[index];
    }

    function _pick(cell) {
        activeDay = cell;
        picked(cell);
    }

    spacing: 4

    RowLayout {
        Layout.fillWidth: true
        spacing: 4

        StyledText {
            Layout.fillWidth: true
            text: root.shownMonth === "" ? "" : Qt.locale().toString(root._civil(root.shownMonth), "MMMM yyyy")
            font.pixelSize: Appearance.font.pixelSize.normal
        }
        RippleButton {
            implicitWidth: 30
            implicitHeight: 30
            buttonRadius: Appearance.rounding.full
            Accessible.name: Translation.tr("Previous month")
            onClicked: root.showMonth(-1)

            contentItem: MaterialSymbol {
                horizontalAlignment: Text.AlignHCenter
                text: "chevron_left"
                iconSize: 19
                color: Appearance.colors.colOnLayer1
                Accessible.ignored: true
            }
        }
        RippleButton {
            implicitWidth: 30
            implicitHeight: 30
            buttonRadius: Appearance.rounding.full
            Accessible.name: Translation.tr("Next month")
            onClicked: root.showMonth(1)

            contentItem: MaterialSymbol {
                horizontalAlignment: Text.AlignHCenter
                text: "chevron_right"
                iconSize: 19
                color: Appearance.colors.colOnLayer1
                Accessible.ignored: true
            }
        }
    }

    GridLayout {
        columns: 7
        columnSpacing: 0
        rowSpacing: 0

        Repeater {
            model: CalendarLayout.weekDays

            delegate: StyledText {
                required property var modelData

                Layout.preferredWidth: 30
                horizontalAlignment: Text.AlignHCenter
                text: modelData.day.charAt(0)
                color: Appearance.colors.colSubtext
                font.pixelSize: Appearance.font.pixelSize.smaller
                Accessible.ignored: true
            }
        }
    }

    GridLayout {
        id: grid

        columns: 7
        columnSpacing: 0
        rowSpacing: 0
        activeFocusOnTab: true
        Accessible.role: Accessible.Table
        Accessible.name: root.shownMonth === "" ? "" : Qt.locale().toString(root._civil(root.shownMonth), "MMMM yyyy")
        Keys.onLeftPressed: root._move(-1)
        Keys.onRightPressed: root._move(1)
        Keys.onUpPressed: root._move(-7)
        Keys.onDownPressed: root._move(7)
        Keys.onReturnPressed: root._pick(root.activeDay)
        Keys.onEnterPressed: root._pick(root.activeDay)
        Keys.onSpacePressed: root._pick(root.activeDay)

        Repeater {
            model: root.cells

            delegate: RippleButton {
                id: cell

                required property string modelData
                readonly property bool selected: modelData === root.day
                readonly property bool isToday: modelData === root.today
                readonly property bool other: modelData.slice(0, 7) !== root.shownMonth.slice(0, 7)
                readonly property bool active: modelData === root.activeDay
                readonly property bool banded: root.band !== "" && modelData >= root.band && modelData <= root._bandEnd

                implicitWidth: 30
                implicitHeight: 30
                padding: 0
                focusPolicy: Qt.NoFocus
                buttonRadius: Appearance.rounding.full
                toggled: selected
                colBackground: banded ? Appearance.colors.colLayer2 : "transparent"
                Accessible.role: Accessible.Cell
                Accessible.name: Number(modelData.slice(8)) + " " + CalendarText.dateText(modelData, Translation.tr)
                Accessible.selected: selected
                onClicked: {
                    grid.forceActiveFocus();
                    root._pick(modelData);
                }

                contentItem: StyledText {
                    horizontalAlignment: Text.AlignHCenter
                    text: Number(cell.modelData.slice(8))
                    font.weight: cell.selected || cell.isToday ? Font.Medium : Font.Normal
                    color: cell.selected ? Appearance.colors.colOnPrimary : cell.isToday ? Appearance.colors.colPrimary : cell.other ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
                    Accessible.ignored: true
                }

                Rectangle {
                    anchors.fill: parent
                    visible: cell.isToday && !cell.selected
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Appearance.colors.colPrimary
                }
                Rectangle {
                    anchors.fill: parent
                    visible: cell.active && grid.activeFocus
                    radius: width / 2
                    color: "transparent"
                    border.width: 2
                    border.color: Appearance.colors.colPrimary
                }
            }
        }
    }
}
