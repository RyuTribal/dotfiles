pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.surfaces.top_menu as Base
import qs.lib.topics
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// The Calendar tab (Calendar board's month column, full width, with Ivan's mockup B: chips in the cells
// and Next up on one line in the head). The head: the month's title in the width of the year's longest,
// the Next up strip, Current month (cyan while another month shows, dim on this one), the arrows, Mute
// all reminders and Open calendar; the status rows; the month grid, whose cells open a day's card; the
// add field and its line. Undated items live in the calendar window (Open calendar). It is drawn on the
// base CalendarTabState, so it does what the base tab does: C focuses the add field, T goes to today,
// Shift+M mutes, the wheel turns the month.
Base.CalendarTabState {
    id: root

    readonly property bool onCurrentMonth: today === "" || DomainScripts.calendar.rangeOf("month", today).from === range?.from
    readonly property var foot: [
        {
            keys: ["C"],
            label: "Add"
        },
        {
            keys: ["T"],
            label: "Today"
        },
        {
            keys: ["SHIFT", "+", "M"],
            label: "Mute"
        },
        {
            keys: ["WHEEL"],
            label: "Month"
        }
    ]

    monthView: monthGrid
    dayPopover: dayCard
    addField: field
    onShowingChanged: {
        if (showing)
            entrance.play();
    }

    // Opening the tab: its content slides and fades into place [motion 4].
    SlideIn {
        id: entrance
        objectName: "entrance"
        target: area
        reduced: root.reducedMotion
    }

    ColumnLayout {
        id: area
        objectName: "content"
        anchors.fill: parent
        spacing: 8
        transform: entrance.shift

        Item {
            Layout.fillWidth: true
            implicitHeight: head.implicitHeight

            // The board's order: the title first in the width of the year's longest month name, so nothing
            // after it moves; then Next up; then the buttons. One line when Next up keeps at least 240 px
            // beside the rest; else it takes a line of its own and the buttons after it wrap under it, so
            // nothing is ever cut.
            Flow {
                id: head
                width: parent.width
                spacing: 6

                readonly property real titleWidth: root.titleWidth(titleMetrics, root.shownDay)
                readonly property real fixedWidth: titleWidth + todayButton.implicitWidth + previousButton.implicitWidth + nextButton.implicitWidth + muteButton.implicitWidth + openButton.implicitWidth + 6 * spacing + 8

                FontMetrics {
                    id: titleMetrics
                    font: heading.font
                }

                Line {
                    id: heading
                    objectName: "heading"
                    width: head.titleWidth + 8
                    height: todayButton.implicitHeight
                    verticalAlignment: Text.AlignVCenter
                    text: root.heading
                    textFormat: Text.PlainText
                    font.family: Type.deco
                    font.weight: Font.Bold
                    font.pixelSize: 18
                    font.letterSpacing: Type.tracking(0.16, 18)
                    font.capitalization: Font.AllUppercase
                    color: Neon.ink
                    Accessible.role: Accessible.Heading
                    Accessible.name: text
                }

                Item {
                    id: nextSlot
                    readonly property real room: head.width - head.fixedWidth
                    width: room >= 240 ? room : head.width
                    height: todayButton.implicitHeight

                    CutFrame {
                        id: nextLine
                        objectName: "nextLine"
                        anchors.fill: parent
                        visible: root.hasBody && (root.nextRow !== null || root.monthEmpty)
                        cut: 8
                        cutTopRight: false
                        cutBottomRight: true
                        fill: root.nextRow !== null ? Theme.faded(Neon.redFill, 0.6) : "transparent"
                        border: root.nextRow !== null ? Neon.line : "transparent"
                        Accessible.role: Accessible.StaticText
                        Accessible.name: [nextText.text, countdown.text, mutedNote.text].filter(part => part !== "" && part !== undefined).join(" ")

                        // A new event in the line flickers in; the countdown's tick changes it in place.
                        readonly property string event: root.nextRow?.id ?? ""
                        onEventChanged: nextFlicker.play()

                        Flicker {
                            id: nextFlicker
                            objectName: "nextFlicker"
                            target: nextContent
                            reduced: root.reducedMotion
                        }

                        RowLayout {
                            id: nextContent
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 8

                            Lbl {
                                visible: root.nextRow !== null
                                text: "Next up"
                                Accessible.ignored: true
                            }
                            Words {
                                id: nextText
                                objectName: "nextText"
                                Layout.fillWidth: true
                                text: root.nextText
                                color: root.nextRow !== null ? Neon.ink : Neon.ink3
                                Accessible.ignored: true
                            }
                            Fig {
                                id: countdown
                                objectName: "countdown"
                                visible: root.nextRow !== null && !root.nextLaterDay
                                size: 13
                                live: true
                                color: Neon.redHi
                                text: root.countdown
                                Accessible.ignored: true
                            }
                            Lbl {
                                id: mutedNote
                                visible: root.nextRow !== null && root.muted
                                text: visible ? "Muted" : ""
                                tone: "ink"
                                Accessible.ignored: true
                            }
                            TextButton {
                                id: snoozeButton
                                visible: root.snoozable
                                variant: "link"
                                text: `Snooze ${root.snoozeMinutes} min`
                                onClicked: root.snooze()
                            }
                        }
                    }
                }

                TextButton {
                    id: todayButton
                    objectName: "todayButton"
                    symbol: "today"
                    text: "Current month"
                    look: ({
                            tone: root.onCurrentMonth ? "quiet" : "cy"
                        })
                    opacity: root.onCurrentMonth ? 0.45 : 1
                    onClicked: root.goToday(true)
                }
                GlyphButton {
                    id: previousButton
                    symbol: "chevron_left"
                    symbolSize: 20
                    Accessible.name: "Previous month"
                    onClicked: root.page(-1)
                }
                GlyphButton {
                    id: nextButton
                    symbol: "chevron_right"
                    symbolSize: 20
                    Accessible.name: "Next month"
                    onClicked: root.page(1)
                }
                GlyphButton {
                    id: muteButton
                    objectName: "muteButton"
                    symbol: root.muted ? "notifications_off" : "notifications"
                    look: ({
                            tone: root.muted ? "frameHot" : "quiet"
                        })
                    Accessible.name: root.muted ? "Unmute all reminders" : "Mute all reminders"
                    onClicked: root.toggleMute()
                }
                GlyphButton {
                    id: openButton
                    objectName: "openButton"
                    symbol: "open_in_new"
                    Accessible.name: "Open calendar"
                    onClicked: root.openWindow("", -1)
                }
            }

            StatusRow {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                z: 1
                text: root.readOnlyText
                kind: "info"
            }
        }

        RowLayout {
            objectName: "loading"
            Layout.fillWidth: true
            visible: root.loading
            spacing: 10

            Busy {}
            Prose {
                Layout.fillWidth: true
                text: Calendar.statusLine
                wrapMode: Text.Wrap
                maximumLineCount: 3
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
        }

        StatusRow {
            Layout.fillWidth: true
            text: root.loading ? "" : Calendar.statusLine
            kind: root.statusKind
        }

        StatusRow {
            Layout.fillWidth: true
            text: root.callRefusal
            kind: "error"
        }

        StatusRow {
            Layout.fillWidth: true
            text: root.mutedLine
            kind: "info"
            actionText: "Unmute all reminders"
            onAction: root.toggleMute()
        }

        Repeater {
            model: RowModel {
                rows: root.hasBody ? root.troubledFeeds : []
            }
            delegate: StatusRow {
                id: feedLine
                required property var modelData
                readonly property bool offline: feedLine.modelData.status === "offline"
                Layout.fillWidth: true
                text: root.feedText(feedLine.modelData)
                kind: offline ? "warn" : "error"
                actionText: offline ? "Check now" : "Edit calendar"
                onAction: root.feedAction(feedLine.modelData)
            }
        }

        MonthGrid {
            id: monthGrid
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 6
            visible: root.hasBody
            tab: root
        }

        Item {
            Layout.fillHeight: !monthGrid.visible
        }

        ColumnLayout {
            id: addArea
            Layout.fillWidth: true
            Layout.topMargin: 4
            visible: root.hasBody
            spacing: 5

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Field {
                    id: field
                    Layout.fillWidth: true
                    placeholderText: "Add an item"
                    wrapMode: TextInput.NoWrap
                    Accessible.name: "Add an item"
                    Accessible.description: root.addLine.text
                    onTextChanged: root._textEdited()
                    onAccepted: root._add()
                    Keys.onEscapePressed: event => event.accepted = root.clearField()
                }
                TextButton {
                    id: addButton
                    objectName: "addButton"
                    look: ({
                            tone: "hot"
                        })
                    symbol: "add"
                    text: "Add item"
                    needsAxon: true
                    onClicked: root._add()
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Glyph {
                    Layout.alignment: Qt.AlignTop
                    visible: root.addLine.error
                    name: "error"
                    font.pixelSize: 14
                    color: Neon.redHi
                    Accessible.ignored: true
                }
                Prose {
                    objectName: "addLine"
                    Layout.fillWidth: true
                    text: root.addLine.text
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    size: 12
                    color: root.addLine.error ? Neon.redHi : Neon.ink3
                    Accessible.role: Accessible.StaticText
                    Accessible.name: text
                }
                TextButton {
                    id: lineButton
                    variant: "link"
                    text: root.lineActionText
                    visible: text !== ""
                    onClicked: root._lineAction()
                }
            }
        }
    }

    UndoBar {
        offer: Calendar.undoOffer
        remaining: offer => root.undoRemaining(offer)
        onUndone: Calendar.undo(null)
        onExpired: offer => root.undoExpired(offer)
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: addArea.height + 8
        z: 2
    }

    DayCard {
        id: dayCard
        tab: root
    }
}
