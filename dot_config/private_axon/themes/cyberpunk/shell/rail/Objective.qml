import QtQuick
import qs.lib.axon
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import "rail.js" as Rail

// The objective tracker (Main board .obj), the one yellow thing on the rail: the next event of today
// within the hour with its countdown, else the first open undated item. With neither it collapses in
// 0.2 s [motion 9] and takes no room. A click toggles the calendar window; hovering shows its card.
Item {
    id: root

    property var screen: null
    readonly property var objective: Rail.objective(calendar.data, Axon.now)
    property var shownObjective: null // the last objective, kept while the box collapses

    objectName: "objective"
    implicitWidth: objective !== null ? box.implicitWidth : 0
    implicitHeight: 32
    visible: width > 0
    clip: true
    onObjectiveChanged: {
        if (objective !== null)
            shownObjective = objective;
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Motion.close
            easing.type: Motion.closeEasing
        }
    }

    AxonTopic {
        id: calendar
        name: "calendar"
    }

    CutFrame {
        id: box
        width: Math.max(40, implicitWidth)
        height: 32
        implicitWidth: column.implicitWidth + 24
        cut: 10
        fill: Neon.yelFill
        border: Neon.yelMid

        Readout {
            id: column
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            opacity: root.objective !== null ? 1 : 0
            onClicked: Popups.toggle("calendar_window")

            Lbl {
                objectName: "objectiveLabel"
                tone: "yel"
                text: root.shownObjective?.label ?? ""
            }

            Row {
                spacing: 8

                Line {
                    id: objectiveTitle
                    objectName: "objectiveTitle"
                    width: Math.min(implicitWidth, 200)
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: root.shownObjective?.title ?? ""
                    font.family: Type.ui
                    font.weight: Font.DemiBold
                    font.pixelSize: 13
                    font.letterSpacing: Type.tracking(0.08, 13)
                    font.capitalization: Font.AllUppercase
                    color: Neon.ink
                }

                Line {
                    objectName: "objectiveValue"
                    visible: text !== ""
                    anchors.baseline: objectiveTitle.baseline
                    text: root.shownObjective?.value ?? ""
                    font.family: Type.mono
                    font.pixelSize: 13
                    color: Neon.yel
                }
            }
        }
    }

    HoverCard {
        target: box
        screen: root.screen
        wanted: column.hovered && root.objective !== null
        kicker: root.shownObjective?.label ?? ""
        kickerTone: "yel"
        title: root.shownObjective?.title ?? ""
        hint: "Open calendar"

        CardRow {
            visible: root.shownObjective?.kind === "event"
            key: "Starts"
            value: root.shownObjective?.kind === "event" ? DomainScripts.calendar.timeText(root.shownObjective.row.start_at) : ""
        }

        CardRow {
            visible: root.shownObjective?.kind === "event"
            key: "In"
            value: root.shownObjective?.value ?? ""
            tone: "ink"
        }

        CardRow {
            visible: root.shownObjective?.kind === "todo"
            key: "Open items"
            value: `${calendar.data?.undated_head?.open ?? 0}`
        }
    }
}
