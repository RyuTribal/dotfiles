// The cyberpunk override of the calendar_window slot (TopMenuCalendar board, as a window): iris's own
// calendar window, its views, data and every action, with this theme's pieces (iris CalendarWindow.qml
// says what each piece is made with). The window is the top menu's frame, cut at its top right and
// bottom left on the red edge, translucent over the wallpaper; its view's title is Orbitron in ink, the
// next event is the yellow objective plate (Main board .obj), the side panel's month is Orbitron too, the
// New event card carries a cyan kicker, and its foot is the board's key legend with the window's state at
// its end, glitched while axon is unreachable and the events are stale.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.ui
import qs.surfaces.calendar_window as Base
import qs.themes.cyberpunk.shell.kit

Base.CalendarWindow {
    ground: Component {
        CutFrame {
            required property Base.CalendarBody control

            anchors.fill: parent
            cut: 14
            cutBottomLeft: true
            fill: Neon.panel
            border: Neon.red
        }
    }

    viewTitle: Component {
        Item {
            id: title

            required property Base.CalendarBody control
            readonly property Text heading: headingText

            anchors.fill: parent

            Row {
                x: 10
                height: parent.height
                spacing: 12

                Label {
                    id: headingText
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, title.width - 10)
                    text: title.control.title
                    elide: Text.ElideRight
                    role: "title"
                    font.pixelSize: 18
                    font.weight: Font.Bold
                    font.letterSpacing: Type.tracking(0.16, 18)
                    font.capitalization: Font.AllUppercase
                    color: Neon.ink
                    Accessible.role: Accessible.Heading
                    TapHandler {
                        onTapped: title.control.showToday()
                    }
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, title.width - 10 - headingText.width - parent.spacing)
                    visible: text !== ""
                    text: title.control.periodOf()
                    elide: Text.ElideRight
                    role: "monospace"
                    font.pixelSize: 13
                    color: Neon.ink3
                }
            }
        }
    }

    // The next event is the one objective the window has, so it is the yellow objective plate (Main board
    // .obj, frame-yel cut-tr on the yellow fill); with nothing planned the plate goes quiet.
    nextUpStrip: Component {
        Base.NextUpState {
            id: next

            required property Base.CalendarBody control

            anchors.fill: parent
            strip: true
            row: control.nextRow
            implicitHeight: body.implicitHeight + 12

            CutFrame {
                anchors.fill: parent
                cut: 10
                fill: next.row === null ? "transparent" : Neon.yelFill
                border: next.row === null ? Neon.line2 : Neon.yelMid
            }

            Flow {
                id: body
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 12
                anchors.topMargin: 6
                anchors.bottomMargin: 6
                spacing: 14

                // As wide as the widest countdown, so a tick of the countdown moves nothing after it.
                ColumnLayout {
                    width: Math.max(implicitWidth, Math.ceil(Math.max(...next.countdownForms.map(form => Measure.advance(countdownMetrics, form)))))
                    spacing: 4

                    FontMetrics {
                        id: countdownMetrics
                        font: countdownText.font
                    }

                    Lbl {
                        text: "Obj · Next up"
                        tone: next.row === null ? "ink" : "yel"
                    }
                    Label {
                        id: countdownText
                        visible: next.countdown !== ""
                        text: next.countdown
                        role: "monospace"
                        color: Neon.yel
                        font.pixelSize: 17
                        font.capitalization: Font.AllUppercase
                    }
                }

                ColumnLayout {
                    spacing: 2

                    Label {
                        visible: next.row === null
                        text: "Nothing planned in the next days."
                        color: Neon.ink3
                        font.weight: Font.DemiBold
                    }
                    Label {
                        visible: next.row !== null
                        text: next.row?.title ?? ""
                        color: Neon.ink
                        font.weight: Font.DemiBold
                        font.pixelSize: 17
                    }
                    Label {
                        visible: next.row !== null
                        text: next.timeLine
                        role: "monospace"
                        font.pixelSize: 13
                        color: Neon.ink2
                    }
                    Label {
                        visible: next.reminderLine !== ""
                        text: next.reminderLine
                        font.pixelSize: 13
                        color: Neon.ink3
                    }
                    Label {
                        visible: next.mutedLine !== "" && next.row !== null
                        text: next.mutedLine
                        font.pixelSize: 13
                        color: Neon.ink3
                    }
                    TextButton {
                        visible: next.snoozable
                        Layout.topMargin: 4
                        symbol: "snooze"
                        text: "Snooze %1 min".arg(next.snoozeMinutes)
                        ink: Neon.yel
                        look: ({
                                edge: Neon.yelMid,
                                hoverEdge: Neon.yel
                            })
                        Accessible.name: "Snooze %1 min".arg(next.snoozeMinutes)
                        onPressedChanged: {
                            if (pressed)
                                next.pressSnooze();
                        }
                        onClicked: next.snooze()
                    }
                }
            }
        }
    }

    // The keys (TopMenuCalendar board .foot): a quiet rule across the window, each shortcut as its key caps
    // and a label, and the window's state at the end, glitched while axon is unreachable.
    legend: Component {
        Item {
            id: legend

            required property Base.CalendarBody control

            width: parent.width
            implicitHeight: 34

            Rectangle {
                x: -20
                width: parent.width + 40
                height: 1
                color: Neon.line2
            }

            Flow {
                x: -2
                y: 7
                width: parent.width - stateLine.width - 16
                height: 20
                clip: true
                spacing: 16

                Repeater {
                    model: [[["n", "p"], "Next, previous"], [["t"], "Today"], [["w", "m", "a"], "Week, month, agenda"], [["c"], "New event"], [["e", "del"], "Edit, delete"], [["g"], "Go to date"], [["[", "]"], "Panels"], [["shift", "m"], "Mute"], [["esc"], "Close"]]

                    delegate: Row {
                        id: hint
                        required property var modelData
                        spacing: 4

                        Repeater {
                            model: hint.modelData[0]
                            delegate: KeyCap {
                                required property string modelData
                                text: modelData
                            }
                        }
                        Lbl {
                            anchors.verticalCenter: parent.verticalCenter
                            leftPadding: 5
                            text: hint.modelData[1]
                            tone: "ink"
                        }
                    }
                }
            }

            Item {
                id: stateLine
                anchors.right: parent.right
                anchors.rightMargin: -2
                y: 7
                width: Axon.up ? stateLabel.implicitWidth : linkDown.implicitWidth
                height: 20

                Lbl {
                    id: stateLabel
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Axon.up
                    text: "State · %1".arg(legend.control.loading ? "starting" : legend.control.off ? "off" : legend.control.view)
                    tone: "ink"
                }
                Glitch {
                    id: linkDown
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !Axon.up
                    text: "LINK DOWN · STALE"
                    font.family: Type.deco
                    font.weight: Font.DemiBold
                    font.pixelSize: 10
                    font.letterSpacing: Type.tracking(0.22, 10)
                }
            }
        }
    }

    // The New event card's kicker (the board's .kick over a dialog title): the calendar the event goes
    // to, in the cyan label tone.
    newEventKicker: Component {
        Lbl {
            required property Item control

            text: "Calendar · Mine"
            size: 10
            tone: "cy"
        }
    }

    // The side panel's month as the board sets a month (TopMenuCalendar .month): Orbitron 700, upper
    // case, in ink, tracked half as wide as the board's, since iris's side panel is narrower.
    miniMonthTitle: Component {
        Label {
            required property Base.MiniMonth control

            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            text: control.monthName
            role: "title"
            font.pixelSize: 13
            font.weight: Font.Bold
            font.letterSpacing: Type.tracking(0.08, 13)
            font.capitalization: Font.AllUppercase
            color: Neon.ink
        }
    }
}
