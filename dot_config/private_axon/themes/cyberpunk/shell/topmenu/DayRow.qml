pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.lib.theme
import qs.lib.ui as Ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// One row of a day's list (drawn on the base CalendarRowState, as the Timer board's lap rows): a square tick of
// my own row, filled red with a check once done; the time in mono; the title; NEXT in cyan; the
// calendar's glyph and name for a feed row; the reminder bell. The row opens on a click or Enter; Space
// or X ticks it, or on a read-only row asks the host to say so. The row a press began on is the one acted
// on, though a new frame may replace it before the release.
Ui.CalendarRowState {
    id: root

    readonly property alias tickButton: tick

    titleButton: tile
    implicitHeight: Math.max(34, content.implicitHeight + 10)
    implicitWidth: content.implicitWidth + 20

    Controls.AbstractButton {
        id: tile
        anchors.fill: parent
        focusPolicy: Qt.TabFocus
        hoverEnabled: true
        padding: 0
        Accessible.name: root.accessibleName
        onPressedChanged: root.press(pressed)
        onClicked: root.open()
        Keys.onPressed: event => root.key(event)

        background: CutFrame {
            cut: 6
            cutTopRight: false
            cutBottomRight: true
            fill: tile.down ? Neon.redFill : Theme.faded(Neon.void2, 0.55)
            border: root.next ? Neon.cy : tile.hovered ? Neon.line : "transparent"
        }

        Brackets {
            x: -3
            y: -3
            width: tile.width + 6
            height: tile.height + 6
            arm: 5
            shown: tile.visualFocus
            colour: Neon.cy
        }

        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }
    }

    RowLayout {
        id: content
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        // The tick of one of my own rows: a click or Space is the tick; the row acts on it.
        Controls.AbstractButton {
            id: tick
            visible: root.own
            implicitWidth: 18
            implicitHeight: 18
            focusPolicy: Qt.TabFocus
            hoverEnabled: true
            padding: 0
            Accessible.role: Accessible.CheckBox
            Accessible.checkable: true
            Accessible.checked: root.done
            Accessible.name: root.tickName
            onPressedChanged: root.press(pressed)
            onClicked: root.tick()

            background: CutFrame {
                cut: 5
                cutTopRight: false
                cutBottomRight: true
                fill: root.done ? Neon.red : Neon.void1
                border: root.done ? Neon.red : tick.hovered ? Neon.red : Neon.line2
            }
            contentItem: Item {
                Glyph {
                    anchors.centerIn: parent
                    visible: root.done
                    name: "check"
                    font.pixelSize: 14
                    color: Neon.void0
                }
            }

            Brackets {
                x: -3
                y: -3
                width: tick.width + 6
                height: tick.height + 6
                arm: 4
                shown: tick.visualFocus
                colour: Neon.cy
            }
        }
        Line {
            Layout.preferredWidth: 104
            visible: root.row.start_at !== null
            text: root.row.all_day ? "ALL DAY" : root.row.start_at === null ? "" : DomainScripts.calendar.timeText(root.row.start_at) + "–" + DomainScripts.calendar.timeText(root.row.end_at)
            font.family: Type.mono
            font.pixelSize: 13
            color: Neon.ink2
            Accessible.ignored: true
        }
        Text {
            Layout.fillWidth: true
            text: root.row.title
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.family: Type.ui
            font.weight: Font.DemiBold
            font.pixelSize: 14
            font.strikeout: root.done && root.own
            color: root.done || root.past ? Neon.ink3 : Neon.ink
            Accessible.ignored: true
        }
        Lbl {
            visible: root.next
            text: "Next"
            tone: "cy"
            Accessible.ignored: true
        }
        RowLayout {
            visible: root.feed !== null
            spacing: 4

            Glyph {
                name: root.style?.glyph ?? ""
                fill: 1
                font.pixelSize: 14
                color: Neon.ink3
                Accessible.ignored: true
            }
            Words {
                text: root.feed?.label ?? ""
                color: Neon.ink3
                Accessible.ignored: true
            }
        }
        Glyph {
            visible: root.row.reminder
            name: "notifications"
            font.pixelSize: 15
            color: Neon.ink3
            Accessible.ignored: true
        }
    }
}
