pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.config
import qs.lib.shell
import qs.surfaces.bar as Base
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import "rail.js" as Rail

// The clock beside the compass (Main board .clock): the time in time.format in Orbitron over the weekday
// and date, after a rule. A click toggles the calendar window. Hovering shows the date, the uptime, what
// is left of today and the open undated items. The minute, the uptime and the calendar's rows come from
// the base bar's own Clock and ClockPopup, held unseen, so the ticking on resume and clock steps and the
// choice of rows stay theirs.
Item {
    id: root

    property var screen: null
    readonly property date minute: tick.minute

    implicitWidth: readout.implicitWidth + 22
    implicitHeight: 40

    Base.Clock {
        id: tick
        visible: false
    }

    Base.ClockPopup {
        id: plan
        visible: false
        minute: tick.minute
        uptime: tick.uptime
    }

    Rectangle {
        width: 1
        height: parent.height
        color: Neon.line2
    }

    Readout {
        id: readout
        objectName: "clockReadout"
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        onClicked: Popups.toggle("calendar_window")

        Line {
            objectName: "clockTime"
            text: Qt.locale().toString(root.minute, Config.options.time.format)
            font.family: Type.deco
            font.weight: Font.DemiBold
            font.pixelSize: 17
            font.letterSpacing: Type.tracking(0.1, 17)
            color: Neon.ink
        }

        Lbl {
            objectName: "clockDate"
            tone: "ink"
            text: Qt.locale().toString(root.minute, "ddd · dd.MM")
        }
    }

    HoverCard {
        target: readout
        screen: root.screen
        wanted: readout.hovered
        kicker: Qt.locale().toString(root.minute, "MMMM dd · yyyy")
        title: Qt.locale().toString(root.minute, "dddd")
        hint: "Open calendar"
        minWidth: 250

        CardRow {
            key: "Uptime"
            value: tick.uptime
        }

        CardSection {
            visible: plan.restOfToday.length > 0
            label: "Today"
        }

        Repeater {
            model: plan.restOfToday.slice(0, plan.shownMax)

            RowLayout {
                id: event

                required property var modelData

                Layout.fillWidth: true
                spacing: 9

                Line {
                    text: event.modelData.all_day ? "ALL DAY" : DomainScripts.calendar.timeText(event.modelData.start_at)
                    font.family: Type.mono
                    font.pixelSize: 12
                    color: Neon.redMid
                }

                Words {
                    Layout.fillWidth: true
                    Layout.maximumWidth: 300
                    text: event.modelData.title
                }
            }
        }

        Words {
            visible: plan.restOfToday.length > 0 && plan.todayMore > 0
            text: `… and ${plan.todayMore} more`
            color: Neon.ink3
        }

        CardSection {
            visible: plan.statusLine === "" || plan.undatedFirst.length > 0
            label: `To do · ${Math.max(0, plan.undatedFirst.length + plan.undatedMore)}`
        }

        Repeater {
            objectName: "todoRows"
            model: plan.undatedFirst.slice(0, plan.shownMax)

            RowLayout {
                id: todo

                required property var modelData
                required property int index

                Layout.fillWidth: true
                spacing: 9

                Line {
                    text: Rail.pad(todo.index + 1)
                    font.family: Type.mono
                    font.pixelSize: 12
                    color: Neon.redMid
                }

                Words {
                    Layout.fillWidth: true
                    Layout.maximumWidth: 300
                    text: todo.modelData.title
                }
            }
        }

        Words {
            visible: plan.undatedMore > 0
            text: `… and ${plan.undatedMore} more`
            color: Neon.ink3
        }

        CardNote {
            visible: plan.undatedFirst.length === 0 && plan.statusLine === ""
            text: "No pending tasks"
        }

        CardNote {
            objectName: "calendarStatus"
            visible: text !== ""
            text: plan.statusLine
        }
    }
}
