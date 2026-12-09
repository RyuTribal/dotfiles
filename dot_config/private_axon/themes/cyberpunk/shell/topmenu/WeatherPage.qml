pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.theme
import qs.surfaces.top_menu as Base
import qs.themes.cyberpunk.shell.kit

// The Weather tab, drawn on the base WeatherTabState. No board draws it, so it takes the Timer board's
// frame: a wide left column, a rule, and a 300 px side that a framed panel fills from top to bottom.
// The left column is the reading in three bands spread over its height: the kicker with the relocate
// crosshair and the place under it; the condition, the temperature in the board's big mono numerals and
// what it feels like; the daylight as a segmented bar between sunrise and sunset. The side holds the six
// conditions as the Timer board's lap rows, which share the panel's height, so neither column has a hole.
// The credit Open-Meteo's licence and Nominatim's policy ask for sits in the foot. While the data is not
// fresh one status row sits over the last values; while the weather is off or has not started, that row
// is all the tab shows. Coming into view the reading slides in, the rows follow one at a time and the
// daylight bar fills to the hour; a value that changes flickers in.
Base.WeatherTabState {
    id: root

    // How much of the daylight bar's value is drawn: 1 at rest, from 0 while it fills.
    property real _fill: 1
    readonly property var foot: hasBody ? [
        {
            keys: [],
            label: credit
        }
    ] : []

    onEntering: {
        if (!reducedMotion)
            daylightFill.restart();
    }

    NumberAnimation {
        id: daylightFill
        objectName: "daylightFillMotion"
        target: root
        property: "_fill"
        from: 0
        to: 1
        duration: Motion.panelIn
        easing.type: Motion.panelEasing
    }

    // One condition, as a lap row of the Timer board: its symbol and title, the value at the right end.
    component Condition: CutFrame {
        id: row

        required property int index
        readonly property var entry: root.conditions[index]
        readonly property alias valueItem: rowValue

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 30
        cut: 6
        cutTopRight: false
        cutBottomRight: true
        fill: Theme.faded(Neon.void2, 0.55)
        transform: rowIn.shift

        SlideIn {
            id: rowIn
            objectName: "tileIn"
            target: row
            delay: Motion.rowStagger * row.index
            duration: Motion.rowIn
            fade: Motion.rowFade
            reduced: root.reducedMotion
        }
        Flicker {
            id: valueFlicker
            objectName: "valueFlicker"
            target: rowValue
            reduced: root.reducedMotion
        }
        Connections {
            target: root
            function onEntering() {
                rowIn.play();
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 11

            Glyph {
                name: row.entry.symbol
                color: Neon.ink3
                Accessible.ignored: true
            }
            Lbl {
                Layout.fillWidth: true
                text: row.entry.title
                tone: "ink"
            }
            Fig {
                id: rowValue
                objectName: "tileValue"
                Layout.maximumWidth: row.width / 2
                text: row.entry.value
                elide: Text.ElideRight
                onTextChanged: valueFlicker.play()
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            objectName: "loading"
            Layout.fillWidth: true
            visible: root.loading
            spacing: 10

            Busy {}
            Words {
                Layout.fillWidth: true
                text: root.statusLine
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
        }

        StatusRow {
            objectName: "statusLine"
            Layout.fillWidth: true
            text: root.statusText
            kind: root.statusKind
        }

        StatusRow {
            objectName: "relocateError"
            Layout.fillWidth: true
            text: root.hasBody ? root.relocateError : ""
            kind: "error"
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.hasBody
            spacing: 20

            ColumnLayout {
                id: now
                objectName: "now"
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0
                transform: nowIn.shift

                SlideIn {
                    id: nowIn
                    objectName: "nowIn"
                    target: now
                    reduced: root.reducedMotion
                }
                Connections {
                    target: root
                    function onEntering() {
                        nowIn.play();
                    }
                }

                // The kicker, with the crosshair at the row's end, so the place's name never moves it.
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 18

                    Lbl {
                        Layout.fillWidth: true
                        text: "Weather · current"
                    }
                    GlyphButton {
                        id: relocateButton
                        objectName: "relocateButton"
                        visible: root.canRelocate
                        enabled: !root.relocating
                        needsAxon: true
                        symbol: "my_location"
                        look: ({
                                tone: root.relocating ? "frameHot" : "quiet"
                            })
                        Accessible.name: "Find my location again"
                        onClicked: root.relocate()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 6

                    Glyph {
                        name: "location_on"
                        color: Neon.cy
                        Accessible.ignored: true
                    }
                    Line {
                        id: city
                        objectName: "city"
                        Layout.maximumWidth: 320
                        text: root.values.city
                        textFormat: Text.PlainText
                        font.family: Type.ui
                        font.weight: Font.Bold
                        font.pixelSize: 19
                        font.letterSpacing: Type.tracking(0.02, 19)
                        color: Neon.ink
                        elide: Text.ElideRight
                        onTextChanged: cityFlicker.play()

                        Flicker {
                            id: cityFlicker
                            target: city
                            reduced: root.reducedMotion
                        }
                    }
                    Busy {
                        Layout.leftMargin: 6
                        visible: root.relocating
                        count: 6
                    }
                    Words {
                        objectName: "relocating"
                        Layout.fillWidth: true
                        visible: root.relocating
                        text: "Finding your location…"
                    }
                    Item {
                        Layout.fillWidth: true
                        visible: !root.relocating
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                RowLayout {
                    objectName: "reading"
                    Layout.fillWidth: true
                    spacing: 18

                    Glyph {
                        id: conditionIcon
                        objectName: "conditionIcon"
                        name: root.values.icon ?? "question_mark"
                        font.pixelSize: 64
                        color: Neon.ink2
                        Accessible.ignored: true
                        onTextChanged: iconFlicker.play()

                        Flicker {
                            id: iconFlicker
                            target: conditionIcon
                            reduced: root.reducedMotion
                        }
                    }
                    Fig {
                        id: temp
                        objectName: "temp"
                        size: 104
                        text: root.values.temp
                        font.letterSpacing: 0
                        onTextChanged: tempFlicker.play()

                        Flicker {
                            id: tempFlicker
                            objectName: "tempFlicker"
                            target: temp
                            reduced: root.reducedMotion
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 8

                        Lbl {
                            text: "Feels like"
                            tone: "ink"
                        }
                        Fig {
                            id: feelsLike
                            objectName: "feelsLike"
                            big: true
                            text: root.values.tempFeelsLike
                            onTextChanged: feelsLikeFlicker.play()

                            Flicker {
                                id: feelsLikeFlicker
                                target: feelsLike
                                reduced: root.reducedMotion
                            }
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                RowLayout {
                    Layout.fillWidth: true

                    Lbl {
                        text: "Daylight"
                        Accessible.role: Accessible.Heading
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Words {
                        objectName: "daylightText"
                        text: root.daylight?.text ?? ""
                        color: Neon.ink
                    }
                }
                Sgm {
                    objectName: "daylightBar"
                    Layout.fillWidth: true
                    Layout.topMargin: 10
                    Layout.preferredHeight: 14
                    cell: 16
                    pitch: 19
                    partial: root.daylight !== null
                    value: (root.daylight?.at ?? 0) * root._fill
                    Accessible.role: Accessible.Indicator
                    Accessible.name: root.daylight === null ? "No daylight times" : root.daylight.text
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    spacing: 8

                    Lbl {
                        text: "Sunrise"
                        tone: "ink"
                    }
                    Line {
                        objectName: "sunrise"
                        text: root.values.sunrise
                        font.family: Type.mono
                        font.pixelSize: 13
                        color: Neon.ink
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Lbl {
                        text: "Sunset"
                        tone: "ink"
                    }
                    Line {
                        objectName: "sunset"
                        text: root.values.sunset
                        font.family: Type.mono
                        font.pixelSize: 13
                        color: Neon.ink
                    }
                }
            }

            VRule {
                Layout.fillHeight: true
            }

            // The side: the conditions as rows that share the framed panel's height.
            ColumnLayout {
                objectName: "conditions"
                Layout.fillWidth: false
                Layout.preferredWidth: 300
                Layout.fillHeight: true
                spacing: 8

                Lbl {
                    Layout.preferredHeight: 18
                    verticalAlignment: Text.AlignVCenter
                    text: "Conditions"
                    tone: "ink"
                    Accessible.role: Accessible.Heading
                }
                CutFrame {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cut: 10
                    cutTopRight: false
                    cutBottomRight: true
                    fill: Theme.faded(Neon.void1, 0.5)
                    border: Neon.line2

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 4

                        // The rows stay while their values change, so a new value flickers in on its row.
                        Repeater {
                            model: root.conditions.length

                            Condition {}
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillHeight: true
            visible: !root.hasBody
        }
    }
}
