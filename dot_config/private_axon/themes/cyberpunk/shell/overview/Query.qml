pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.lib.ui
import qs.surfaces.overview as Base
import qs.themes.cyberpunk.shell.kit

// The query (Overview board): its label and the search's mode over a hot field cut at the top right, the
// prefixes under it while nothing is typed, and once something is, the rows in the same card under the
// field. The notice line sits under the field. Up and Down move the selection, Enter runs the selected
// row, Left and Right with an empty field go to the neighbouring workspace, as the base search card.
FocusScope {
    id: root

    required property Base.Search search
    required property Base.Overview overview
    readonly property bool searching: search !== null && search.query !== ""
    readonly property var prefix: Config.options.search.prefix
    readonly property var legend: [[prefix.clipboard, "CLIPBOARD"], [prefix.emojis, "EMOJI"], [prefix.glyphs, "GLYPHS"], [prefix.tools, "TOOLS"], [prefix.math, "MATH"], [prefix.shellCommand, "RUN"], [prefix.webSearch, "WEB"], [prefix.action, "ACTIONS"], [prefix.calendar, "CALENDAR"]].filter(pair => pair[0] !== "")
    readonly property string modeName: ({
            search: "SEARCH",
            calendar: "CALENDAR",
            clipboard: "CLIPBOARD",
            emoji: "EMOJI",
            glyph: "GLYPHS",
            tools: "TOOLS"
        })[search?.mode.mode ?? "search"] ?? ""

    width: 760
    implicitHeight: column.implicitHeight

    function runRow(row) {
        if (row?.run === undefined || !Base.OverviewScripts.overview.usable(row.run, Axon.up))
            return;
        Popups.close("overview");
        root.overview.run(row.run);
    }

    // Left and Right with nothing typed go to the neighbouring workspace.
    function step(event, offset) {
        if (field.text !== "") {
            event.accepted = false;
            return;
        }
        Axon.call("hypr.focus_workspace", {
            relative: offset
        });
    }

    // Each open slides the query down into place and fades it in; its label stutters on.
    onSearchChanged: {
        if (search !== null)
            arrive.restart();
    }

    ParallelAnimation {
        id: arrive
        NumberAnimation {
            target: slide
            property: "y"
            from: -Motion.panelTravel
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
            target: label
        }
    }

    transform: Translate {
        id: slide
    }

    Column {
        id: column
        width: parent.width
        spacing: 0

        Item {
            width: parent.width
            implicitHeight: 9

            Lbl {
                id: label
                objectName: "queryLabel"
                text: "QUERY"
                color: Neon.redHi
            }

            Lbl {
                objectName: "mode"
                anchors.right: parent.right
                tone: "ink"
                text: root.modeName
            }
        }

        Item {
            width: 1
            height: 8
        }

        CutFrame {
            id: card
            objectName: "card"
            width: parent.width
            implicitHeight: inside.implicitHeight + (root.searching ? 8 : 0)
            cut: 10
            fill: Neon.panel
            border: Neon.red

            Column {
                id: inside
                width: parent.width

                Item {
                    width: parent.width
                    height: 52

                    Glyph {
                        id: lens
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        name: root.search?.mode.mode === "clipboard" ? "content_paste_search" : "search"
                        font.pixelSize: 22
                    }

                    SearchField {
                        id: field
                        objectName: "field"
                        anchors.left: lens.right
                        anchors.leftMargin: 10
                        anchors.right: esc.left
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        focus: true
                        escapeClears: false
                        leftPadding: 2
                        rightPadding: 0
                        placeholderText: "Search, calculate or run"
                        placeholderTextColor: Neon.ink3
                        color: Neon.ink
                        selectionColor: Neon.redLo
                        selectedTextColor: Neon.ink
                        font.family: Type.ui
                        font.weight: text === "" ? Font.Medium : Font.DemiBold
                        font.pixelSize: 19
                        font.letterSpacing: Type.tracking(0.02, 19)
                        background: null
                        cursorDelegate: Rectangle {
                            objectName: "caret"
                            width: 2
                            height: 24
                            color: Neon.cy
                            visible: field.activeFocus
                        }
                        text: root.search?.text ?? ""
                        onTextChanged: {
                            if (root.search !== null && text !== root.search.text)
                                root.search.text = text;
                        }
                        onAccepted: root.runRow(root.search?.rows[list.currentIndex])
                        Keys.onUpPressed: list.decrementCurrentIndex()
                        Keys.onDownPressed: list.incrementCurrentIndex()
                        Keys.onLeftPressed: event => root.step(event, -1)
                        Keys.onRightPressed: event => root.step(event, 1)
                    }

                    KeyCap {
                        id: esc
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "ESC"
                    }
                }

                Notice {
                    objectName: "notice"
                    width: parent.width
                    text: root.search?.notice ?? ""
                }

                Rectangle {
                    visible: root.searching
                    width: parent.width
                    height: 1
                    color: Neon.line2
                }

                ListView {
                    id: list
                    objectName: "rows"
                    visible: root.searching
                    width: parent.width
                    height: Math.min(600, contentHeight + topMargin)
                    clip: true
                    topMargin: 8
                    leftMargin: 8
                    rightMargin: 8
                    spacing: 2
                    model: root.search?.rows ?? []
                    onModelChanged: currentIndex = 0
                    highlightMoveDuration: 100
                    highlightResizeDuration: 0
                    // The selected row's frame in the red glow (the board's .foc): it moves from row to row
                    // as the selection does.
                    highlight: CutFrame {
                        objectName: "selection"
                        z: 0
                        cut: 8
                        cutTopRight: false
                        cutBottomRight: true
                        fill: Theme.faded(Neon.redFill, 0.8)
                        border: Neon.red
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: Neon.redGlow
                            shadowBlur: 0.5
                            shadowHorizontalOffset: 0
                            shadowVerticalOffset: 0
                            blurMax: 14
                        }
                    }
                    // The next page once the list reaches its end; the rows start at originY, not at 0.
                    onContentYChanged: {
                        if (contentY - originY + height >= contentHeight * 0.85)
                            root.search?.more();
                    }

                    delegate: ResultRow {
                        required property var modelData
                        required property int index
                        width: list.width - list.leftMargin - list.rightMargin
                        row: modelData
                        search: root.search
                        overview: root.overview
                        selected: index === list.currentIndex
                        onActivated: root.runRow(modelData)
                    }

                    Rectangle {
                        objectName: "scrollbar"
                        visible: list.contentHeight + list.topMargin > list.height
                        x: list.width - 6
                        y: list.height * list.visibleArea.yPosition
                        width: 3
                        height: list.height * list.visibleArea.heightRatio
                        color: Neon.ink3
                    }
                }
            }
        }

        Item {
            width: 1
            height: 10
            visible: !root.searching
        }

        RowLayout {
            objectName: "prefixes"
            visible: !root.searching
            x: (parent.width - width) / 2
            width: Math.max(parent.width, implicitWidth)
            spacing: 14

            // Spread across the field's width, as the board's space-between: every entry but the last
            // takes an equal share of the room left. With more prefixes than fit, it outgrows the field.
            Repeater {
                model: root.legend

                RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: index < root.legend.length - 1
                    spacing: 7

                    KeyCap {
                        look: ({
                                size: 14,
                                minWidth: 24,
                                ink: Neon.ink
                            })
                        text: parent.modelData[0]
                    }

                    Lbl {
                        tone: "ink"
                        text: parent.modelData[1]
                    }

                    Item {
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
