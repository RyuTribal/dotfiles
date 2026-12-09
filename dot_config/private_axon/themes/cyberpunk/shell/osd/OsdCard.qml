// The OSD readout (OsdMedia board .osd): a glyph and labels over a 25-cell meter on a tick scale, a rule,
// and the value in large figures, on a panel cut at the top right. `kind` picks the look: volume and
// brightness in red ink; muted with hollow cells, the label MUTED and the figure struck through; danger,
// a red plate with the protection's message under it. `up` plays the open (a 12 px rise and a fade, the
// meter stuttering on) and the close (a fast drop and fade). Stale it dims to half with the value's age,
// and the topic's warning or error glyph sits at the end of its labels.
pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

CutFrame {
    id: root

    property string kind: "volume" // volume, muted, brightness or danger
    property string device // the sink's description or the output's name
    property real value: 0 // 0 to 1, the meter's share
    property string number // the figure, or "--"
    property bool stale: false
    property string age // the stale value's age, "" when live
    property string glyph // "warning", "error" or ""
    property string message // the protection message on a danger plate
    property bool up: true

    readonly property bool danger: kind === "danger"
    readonly property bool muted: kind === "muted"
    readonly property int cells: 25
    readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * cells)
    readonly property color inkOnPlate: Neon.void0

    signal entered

    width: 304
    height: body.height + 24
    cut: 12
    fill: root.danger ? Neon.redHi : Neon.panel
    borderWidth: root.danger ? 0 : 1

    Component.onCompleted: open.start()
    onUpChanged: up ? open.start() : shut.start()

    ParallelAnimation {
        id: open
        NumberAnimation {
            target: root
            property: "y"
            from: Motion.panelTravel
            to: 0
            duration: Motion.panelIn
            easing.type: Motion.panelEasing
        }
        NumberAnimation {
            target: root
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.panelIn
            easing.type: Motion.panelFadeEasing
        }
        Stutter {
            target: meter
        }
    }

    ParallelAnimation {
        id: shut
        NumberAnimation {
            target: root
            property: "y"
            to: Motion.panelTravel
            duration: Motion.close
            easing.type: Motion.closeEasing
        }
        NumberAnimation {
            target: root
            property: "opacity"
            to: 0
            duration: Motion.close
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.entered()
    }

    Column {
        id: body
        x: 14
        y: 12
        width: parent.width - 28
        opacity: root.stale ? 0.5 : 1

        Row {
            spacing: 12

            Column {
                width: body.width - 1 - 76 - 24
                spacing: 9

                Row {
                    height: 16
                    width: parent.width
                    spacing: 8

                    Glyph {
                        objectName: "icon"
                        anchors.verticalCenter: parent.verticalCenter
                        name: root.danger ? "dangerous" : root.kind === "brightness" ? "light_mode" : root.muted ? "volume_off" : "volume_up"
                        font.pixelSize: 17
                        color: root.danger ? root.inkOnPlate : root.muted ? Neon.redHi : Neon.ink2
                    }

                    Lbl {
                        objectName: "kindLabel"
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.danger ? "VOL · PROTECTION" : root.kind === "brightness" ? "BRT" : "VOL"
                        onPlate: root.danger
                    }

                    Lbl {
                        objectName: "deviceLabel"
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !root.danger && text !== ""
                        width: Math.min(implicitWidth, parent.width - x - (ageLabel.visible ? ageLabel.width + 8 : 0) - (glyph.visible ? glyph.width + 8 : 0))
                        text: root.muted ? "MUTED" : root.device
                        tone: "ink"
                        color: root.muted ? Neon.redHi : Neon.label("ink")
                    }

                    Lbl {
                        id: ageLabel
                        objectName: "ageLabel"
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.age !== ""
                        text: `· ${root.age}`
                        onPlate: root.danger
                    }

                    Glyph {
                        id: glyph
                        objectName: "statusGlyph"
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.glyph !== ""
                        name: root.glyph
                        font.pixelSize: 14
                        color: root.danger ? root.inkOnPlate : root.glyph === "error" ? Neon.redHi : Neon.ink2
                    }
                }

                Item {
                    width: parent.width
                    height: 23

                    Item {
                        id: meter
                        objectName: "meter"
                        width: parent.width
                        height: 14

                        Repeater {
                            model: root.cells

                            Rectangle {
                                required property int index
                                readonly property bool on: index < root.lit

                                x: index * 7
                                width: 5
                                height: 14
                                color: root.muted ? "transparent" : root.danger ? (on ? root.inkOnPlate : Neon.plateOff) : (on ? Neon.red : Neon.redOff)
                                border.width: root.muted ? 1 : 0
                                border.color: on ? Neon.redMid : Neon.redOff
                            }
                        }
                    }

                    // A tick every 35 px, 4 px tall, 5 px under the meter (.oticks).
                    Repeater {
                        model: 6

                        Rectangle {
                            required property int index

                            x: index * 35
                            y: 19
                            width: 1
                            height: 4
                            color: root.danger ? Qt.alpha(root.inkOnPlate, 0.5) : Neon.line2
                        }
                    }
                }
            }

            VRule {
                height: 48
                anchors.verticalCenter: parent.verticalCenter
                color: root.danger ? Qt.alpha(root.inkOnPlate, 0.35) : Neon.line2
            }

            Row {
                width: 76
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: 4 // the board's figure box, line-height 0.9, sits lower
                layoutDirection: Qt.RightToLeft
                spacing: 3

                Line {
                    id: unit
                    anchors.baseline: figure.baseline
                    text: "%"
                    font.family: Type.mono
                    font.pixelSize: 13
                    color: root.danger ? root.inkOnPlate : Neon.ink3
                }

                Line {
                    id: figure
                    objectName: "figure"
                    text: root.number
                    font.family: Type.mono
                    font.pixelSize: 50
                    font.letterSpacing: Type.tracking(-0.01, 50)
                    color: root.danger ? root.inkOnPlate : root.muted ? Neon.ink3 : Neon.ink

                    Rectangle {
                        objectName: "strike"
                        visible: root.muted
                        x: -5
                        y: Math.round(parent.height * 0.52)
                        width: parent.width + 10
                        height: 2
                        color: Neon.redHi
                    }
                }
            }
        }

        // The protection's message under a rule of the plate's ink (.omsg).
        Column {
            visible: root.danger && root.message !== ""
            width: parent.width
            topPadding: 10
            spacing: 8

            Rectangle {
                width: parent.width
                height: 1
                color: Qt.alpha(root.inkOnPlate, 0.3)
            }

            Text {
                objectName: "message"
                width: parent.width
                text: root.message
                wrapMode: Text.Wrap
                font.family: Type.ui
                font.weight: Font.DemiBold
                font.pixelSize: 14
                lineHeight: 1.3
                color: root.inkOnPlate
            }
        }
    }
}
