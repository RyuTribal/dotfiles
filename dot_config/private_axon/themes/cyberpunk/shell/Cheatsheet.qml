// The cyberpunk override of the cheatsheet slot (Cheatsheet board): every bind Hyprland loads, in one
// column per top-level section, each section a red heading on a rule with its count and the binds as
// keycaps beside what they do. The header has the kicker and title, the filter on the shared rule, the
// key legend, the count and a close button. SUPER+H (iris:cheatsheetToggle) or `qs -c iris ipc call
// cheatsheet toggle` opens it; Esc, a click outside, the close button or the shortcut again closes it.
// What is typed on open goes to the filter. It slides in and fades as a panel does, the title stuttering
// on [motion 4, 7].
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.shell
import qs.lib.ui
import qs.themes.cyberpunk.shell.cheatsheet
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.cheatsheet as Base

PopupSurface {
    slot: "cheatsheet"
    exclusiveZone: 0

    Item {
        id: card

        readonly property real margin: Motion.panelTravel
        readonly property var columns: Base.CheatsheetScripts.cheatsheet.columns(keybinds.data?.root, search.text)
        readonly property int total: Base.CheatsheetScripts.cheatsheet.rowCount(Base.CheatsheetScripts.cheatsheet.columns(keybinds.data?.root, ""))
        readonly property int shown: Base.CheatsheetScripts.cheatsheet.rowCount(columns)
        readonly property var look: Base.CheatsheetScripts.cheatsheet.state({
            status: keybinds.status,
            hasData: keybinds.hasData,
            live: keybinds.live,
            errorMessage: keybinds.errorMessage,
            errorReason: keybinds.errorReason,
            ageMs: keybinds.ageMs,
            downShown: Axon.downShown
        })
        // How the note under the header reads: a danger plate for a failed or erroring engine, LINK
        // DOWN while axon is, else a quiet label (loading, stale).
        readonly property string noteKind: keybinds.status === "failed" || keybinds.status === "error" ? "danger" : !keybinds.hasData && Axon.downShown ? "down" : "quiet"

        implicitWidth: page.implicitWidth + 2 * margin
        implicitHeight: page.implicitHeight + 2 * margin

        AxonTopic {
            id: keybinds
            name: "hypr.keybinds"
        }

        CutFrame {
            id: sheet

            x: card.margin
            y: card.margin
            width: card.width - 2 * card.margin
            height: card.height - 2 * card.margin
            opacity: 0
            cut: 16
            cutTopRight: true
            cutBottomLeft: true
            fill: Neon.panel
            border: Neon.line
            transform: Translate {
                id: shift
                y: -card.margin
            }

            Component.onCompleted: entrance.start()

            ParallelAnimation {
                id: entrance

                NumberAnimation {
                    target: shift
                    property: "y"
                    to: 0
                    duration: Motion.panelIn
                    easing.type: Motion.panelEasing
                }
                NumberAnimation {
                    target: sheet
                    property: "opacity"
                    to: 1
                    duration: Motion.panelIn
                    easing.type: Motion.panelFadeEasing
                }
                Stutter {
                    target: title
                }
            }

            Item {
                id: page

                readonly property size natural: Qt.size(layout.implicitWidth, layout.implicitHeight)
                property size largestWhileOpen: natural

                x: 28
                y: 20
                width: sheet.width - 56
                height: sheet.height - 42
                implicitWidth: largestWhileOpen.width + 56
                implicitHeight: largestWhileOpen.height + 42
                onNaturalChanged: largestWhileOpen = Qt.size(Math.max(largestWhileOpen.width, natural.width), Math.max(largestWhileOpen.height, natural.height))

                ColumnLayout {
                    id: layout
                    width: page.width
                    spacing: 20

                    // The header: kicker and title, the filter standing on the shared rule, the legend,
                    // the count and the close button.
                    Item {
                        Layout.fillWidth: true
                        implicitWidth: head.implicitWidth
                        implicitHeight: 58

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: Neon.line2
                        }

                        RowLayout {
                            id: head
                            anchors.fill: parent
                            spacing: 44

                            Column {
                                Layout.alignment: Qt.AlignBottom
                                Layout.bottomMargin: 13
                                spacing: 7

                                Lbl {
                                    text: "Super+H · Reference"
                                }

                                Line {
                                    id: title
                                    text: "Cheat sheet"
                                    font.family: Type.deco
                                    font.weight: Font.Bold
                                    font.pixelSize: 24
                                    font.letterSpacing: Type.tracking(0.16, 24)
                                    font.capitalization: Font.AllUppercase
                                    color: Neon.red
                                }
                            }

                            Item {
                                Layout.alignment: Qt.AlignBottom
                                implicitWidth: 300
                                implicitHeight: 40

                                Glyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "search"
                                    color: search.activeFocus ? Neon.redHi : Neon.ink3
                                }

                                SearchField {
                                    id: search
                                    objectName: "search"
                                    x: 26
                                    width: parent.width - x
                                    anchors.verticalCenter: parent.verticalCenter
                                    focus: true
                                    placeholderText: "Filter keybinds"
                                    leftPadding: 0
                                    rightPadding: 0
                                    color: Neon.ink
                                    placeholderTextColor: Neon.ink3
                                    selectionColor: Neon.redLo
                                    selectedTextColor: Neon.ink
                                    font.family: Type.ui
                                    font.weight: Font.DemiBold
                                    font.pixelSize: 14
                                    font.letterSpacing: Type.tracking(0.06, 14)
                                    background: null
                                }

                                // The marker under the field, as under the board's open tab.
                                Rectangle {
                                    objectName: "searchMarker"
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: -1
                                    width: parent.width
                                    height: 2
                                    color: search.activeFocus ? Neon.redHi : Neon.line2
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Row {
                                Layout.alignment: Qt.AlignBottom
                                Layout.bottomMargin: 12
                                spacing: 22

                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 7

                                    Lbl {
                                        anchors.verticalCenter: parent.verticalCenter
                                        rightPadding: 3
                                        text: "Key"
                                        tone: "ink"
                                    }

                                    SuperKey {
                                        anchors.verticalCenter: parent.verticalCenter
                                    }

                                    Words {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "Super"
                                        font.weight: Font.Medium
                                        color: Neon.ink3
                                    }
                                }

                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: !card.look.hidden && card.total > 0
                                    spacing: 7

                                    Lbl {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: search.text.trim() === "" ? "Binds" : "Match"
                                        tone: "ink"
                                    }

                                    Line {
                                        objectName: "count"
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: search.text.trim() === "" ? String(card.total) : `${card.shown} / ${card.total}`
                                        font.family: Type.mono
                                        font.pixelSize: 15
                                        color: Neon.ink
                                    }
                                }

                                GlyphButton {
                                    objectName: "close"
                                    anchors.verticalCenter: parent.verticalCenter
                                    look: ({
                                            tone: "quiet",
                                            cut: 7
                                        })
                                    symbol: "close"
                                    symbolSize: 16
                                    Accessible.name: "Close cheat sheet"
                                    onClicked: Popups.close("cheatsheet")
                                }
                            }
                        }
                    }

                    // What the sheet says of the topic: a danger plate, LINK DOWN, or a quiet label.
                    DangerPlate {
                        objectName: "notePlate"
                        Layout.maximumWidth: 520
                        visible: card.look.text !== "" && card.noteKind === "danger"
                        heading: keybinds.status === "failed" ? "Engine failed" : "Keybinds error"
                        detail: card.look.text
                    }

                    Row {
                        objectName: "noteDown"
                        visible: card.look.text !== "" && card.noteKind === "down"
                        spacing: 10

                        Lbl {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Link"
                        }

                        Glitch {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "DOWN"
                            font.family: Type.deco
                            font.weight: Font.Bold
                            font.pixelSize: 13
                            font.letterSpacing: Type.tracking(0.12, 13)
                        }

                        Words {
                            anchors.verticalCenter: parent.verticalCenter
                            text: card.look.text
                            color: Neon.ink3
                        }
                    }

                    Lbl {
                        objectName: "note"
                        visible: card.look.text !== "" && card.noteKind === "quiet"
                        size: 11
                        tone: "ink"
                        text: card.look.text
                    }

                    Words {
                        objectName: "empty"
                        Layout.alignment: Qt.AlignHCenter
                        visible: !card.look.hidden && keybinds.hasData && text !== ""
                        text: Base.CheatsheetScripts.cheatsheet.emptyText(card.shown, card.total, search.text)
                        size: 15
                        color: Neon.ink3
                    }

                    RowLayout {
                        objectName: "columns"
                        Layout.alignment: Qt.AlignLeft | Qt.AlignTop
                        visible: !card.look.hidden
                        opacity: card.look.dim ? 0.5 : 1
                        spacing: 34

                        Repeater {
                            model: card.columns

                            ColumnLayout {
                                id: column

                                required property var modelData

                                Layout.alignment: Qt.AlignTop
                                spacing: 24

                                Repeater {
                                    model: column.modelData.sections

                                    Section {}
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
