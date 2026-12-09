pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.surfaces.top_menu as Base
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// A day of the Calendar tab's month (drawn on the base DayPopoverState, as a rail hover card): a panel cut at the
// top right and bottom left with a DAY kicker, the date in Orbitron, a rule, its rows, then Close and Show
// in calendar; beside the day's cell over the month and inside the tab. Esc, Close or a click outside
// closes it, and the Popup gives focus back to the grid. Rows that do not fit its height scroll inside it.
// It slides in from its cell's side and fades [motion 4]; it closes fast [motion 9].
Base.DayPopoverState {
    id: root

    readonly property alias rowColumn: rowColumn
    property real _shift: 0
    // The card's slide, shared by its plate and its content.
    readonly property Translate _slide: Translate {
        x: root._shift
    }
    // The side it slides in from: away from its cell.
    readonly property real _travel: -side * Motion.panelTravel

    rowRepeater: dayRows
    closeButton: closeAction
    cellGap: 6
    width: Math.min(460, _areaWidth - 16)
    padding: 0
    topPadding: 12
    bottomPadding: 14
    leftPadding: 14
    rightPadding: 14
    onAboutToShow: {
        if (reducedMotion) {
            opacity = 1;
            _shift = 0;
        }
    }

    // No transition at all under reduced motion or a page turn: a disabled one still runs in a Popup.
    enter: reducedMotion ? null : slideIn
    exit: reducedMotion || _snap ? null : fadeOut

    Transition {
        id: slideIn
        NumberAnimation {
            objectName: "slideShift"
            property: "_shift"
            from: root._travel
            to: 0
            duration: Motion.panelIn
            easing.type: Motion.panelEasing
        }
        NumberAnimation {
            objectName: "slideFade"
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.rowFade
        }
    }
    Transition {
        id: fadeOut
        NumberAnimation {
            objectName: "closeFade"
            property: "opacity"
            to: 0
            duration: Motion.close
            easing.type: Motion.closeEasing
        }
    }

    background: CutFrame {
        cut: 14
        cutTopRight: true
        cutBottomLeft: true
        fill: Neon.void1
        border: Neon.line
        transform: root._slide
    }

    contentItem: ColumnLayout {
        spacing: 0
        transform: root._slide

        Lbl {
            text: "Day"
        }
        Line {
            Layout.fillWidth: true
            Layout.topMargin: 6
            text: root.heading
            textFormat: Text.PlainText
            font.family: Type.deco
            font.weight: Font.Bold
            font.pixelSize: 14
            font.letterSpacing: Type.tracking(0.16, 14)
            font.capitalization: Font.AllUppercase
            color: Neon.red
            elide: Text.ElideRight
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 9
            Layout.bottomMargin: 10
            implicitHeight: 1
            color: Neon.line
        }

        Flickable {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.preferredHeight: rowColumn.implicitHeight + 8
            contentHeight: rowColumn.implicitHeight + 8
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            interactive: contentHeight > height

            Column {
                id: rowColumn
                // Inset by the focus brackets, which a row draws 3 px outside itself.
                x: 4
                y: 4
                width: parent.width - 8
                spacing: 6

                Repeater {
                    id: dayRows
                    model: RowModel {
                        rows: root.rows
                    }
                    delegate: DayRow {
                        id: dayRow
                        required property var modelData
                        width: rowColumn.width
                        row: dayRow.modelData
                        feed: root.feedOf(dayRow.modelData)
                        next: root.isNext(dayRow.modelData)
                        onOpenRequested: row => root.rowOpenRequested(row)
                        onTickRequested: row => root.tickRequested(row)
                        onReadOnlyRequested: row => root.readOnlyRequested(row)
                    }
                }

                Prose {
                    width: rowColumn.width
                    visible: root.rows.length === 0
                    text: root.emptyText
                    wrapMode: Text.Wrap
                    color: Neon.ink3
                }
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            Layout.topMargin: 12
            spacing: 8

            TextButton {
                id: closeAction
                look: ({
                        tone: "quiet"
                    })
                symbol: "close"
                text: "Close"
                onClicked: root.close()
            }
            TextButton {
                look: ({
                        tone: "hot"
                    })
                symbol: "calendar_month"
                text: "Show in calendar"
                onClicked: root.showInCalendar()
            }
        }
    }
}
