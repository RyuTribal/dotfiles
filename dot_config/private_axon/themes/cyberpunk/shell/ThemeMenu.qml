// The cyberpunk override of the theme_menu slot (ThemeMenu board): the themes axon knows as cut cards
// under a THEME head with the registry count and key hints, the active one tagged CURRENT, and what a
// switch touches; then, once a switch is under way, the board's state frame: each target group filling as
// it gets on, a danger plate with RETRY when one failed, APPLIED when done. It does what the base menu
// does, through the base ThemeSwitch: CTRL+SUPER+Y or IPC open it, Esc or a click outside close it and
// leave a switch running, the arrows move, Enter applies the selected card or retries a partial switch.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.lib.ui
import qs.surfaces.theme_menu as Base
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.pickers

PopupSurface {
    id: surface

    readonly property Base.ThemeSwitch themeSwitch: Base.ThemeSwitch {}

    slot: "theme_menu"
    exclusiveZone: 0
    anchors.top: true
    // Quickshell's _Window qmltypes give `margins` an opaque type, so qmllint cannot see its fields.
    margins.top: 46 // qmllint disable missing-property
    onOpenChanged: if (open)
        themeSwitch.opened()

    Item {
        id: root

        readonly property Base.ThemeSwitch themeSwitch: surface.themeSwitch
        readonly property var progress: themeSwitch.progress
        readonly property var focused: themeSwitch.themes[selected] ?? null
        property int selected: Math.max(0, themeSwitch.themes.findIndex(row => row.id === themeSwitch.activeId))

        implicitWidth: progress === null ? 848 : 404
        implicitHeight: progress === null ? browse.implicitHeight + 32 : 242 + applying.extra
        focus: true

        function move(delta) {
            selected = Math.max(0, Math.min(themeSwitch.themes.length - 1, selected + delta));
            cards.positionViewAtIndex(selected, ListView.Contain);
        }

        // Enter applies the selected card, or retries a switch that left a target behind.
        function enter() {
            if (progress === null)
                themeSwitch.choose(themeSwitch.themes[selected]);
            else if (progress.state === "partial")
                themeSwitch.retry();
        }

        Keys.onLeftPressed: if (progress === null)
            move(-1)
        Keys.onRightPressed: if (progress === null)
            move(1)
        Keys.onReturnPressed: enter()
        Keys.onEnterPressed: enter()

        // The panel slides down and fades in; the title stutters on [motion 4, 7]. A switch's frame comes
        // in the same way when the menu turns into it.
        CutFrame {
            id: panel
            objectName: "panel"
            width: parent.width
            height: parent.height
            cut: root.progress === null ? 14 : 12
            cutTopRight: true
            cutBottomLeft: true
            fill: Neon.panel
            border: root.progress !== null && (root.progress.state === "partial" || root.progress.state === "failed") ? Neon.red : Neon.line

            Component.onCompleted: entrance.start()

            ParallelAnimation {
                id: entrance
                NumberAnimation {
                    target: panel
                    property: "y"
                    from: -Motion.panelTravel
                    to: 0
                    duration: Motion.panelIn
                    easing.type: Motion.panelEasing
                }
                NumberAnimation {
                    target: panel
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Motion.panelIn
                    easing.type: Motion.panelFadeEasing
                }
                Stutter {
                    target: title
                }
            }

            // Browsing: the cards and what a switch touches.
            ColumnLayout {
                id: browse
                objectName: "browse"
                visible: root.progress === null
                x: 20
                y: 16
                width: parent.width - 40
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 30
                    spacing: 14

                    Line {
                        id: title
                        text: "THEME"
                        font.family: Type.deco
                        font.weight: Font.Bold
                        font.pixelSize: 24
                        font.letterSpacing: Type.tracking(0.16, 24)
                        color: Neon.red
                    }

                    Row {
                        spacing: 4
                        KeyCap {
                            text: "Ctrl"
                        }
                        KeyCap {
                            text: "Super"
                        }
                        KeyCap {
                            text: "Y"
                        }
                    }

                    VRule {
                        Layout.preferredHeight: 24
                    }

                    Column {
                        spacing: 4

                        Lbl {
                            tone: "ink"
                            text: "REGISTRY"
                        }

                        Words {
                            objectName: "registry"
                            text: !root.themeSwitch.topic.hasData ? "WAITING FOR AXON" : `${cards.count} ${cards.count === 1 ? "THEME" : "THEMES"}`
                            font.family: Type.mono
                            font.weight: Font.Normal
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    Hint {
                        keys: ["arrow_back", "arrow_forward"]
                        what: "MOVE"
                    }

                    Hint {
                        keys: ["Enter"]
                        what: "APPLY"
                    }

                    Hint {
                        keys: ["Esc"]
                        what: "CLOSE"
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 10
                    implicitHeight: 1
                    color: Neon.line
                }

                ListView {
                    id: cards
                    objectName: "cards"
                    Layout.fillWidth: true
                    Layout.leftMargin: -6
                    Layout.rightMargin: -6
                    Layout.preferredHeight: 280
                    orientation: ListView.Horizontal
                    spacing: 8
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: ScriptModel {
                        values: root.themeSwitch.themes
                        objectProp: "id"
                    }
                    delegate: ThemeTile {
                        required property var modelData
                        theme: modelData
                        height: cards.height
                        current: index === root.selected
                        active: modelData.id === root.themeSwitch.activeId
                        onHovered: root.selected = index
                        onChosen: root.themeSwitch.choose(modelData)
                    }

                    // The next tier, open: where a theme folder added later appears.
                    footer: Item {
                        width: 268 + (cards.count > 0 ? cards.spacing : 0)
                        height: cards.height

                        CutFrame {
                            objectName: "openSlot"
                            x: 6 + (cards.count > 0 ? cards.spacing : 0)
                            y: 6
                            width: 256
                            height: parent.height - 12
                            cut: 12
                            fill: Theme.faded(Neon.void1, 0.35)
                            border: Neon.line2

                            Brackets {
                                x: 28
                                y: 25
                                width: 200
                                height: 110
                                arm: 12
                                colour: Neon.line2

                                Line {
                                    anchors.centerIn: parent
                                    text: "EMPTY"
                                    font.family: Type.mono
                                    font.pixelSize: 11
                                    font.letterSpacing: Type.tracking(0.12, 11)
                                    color: Neon.ink3
                                }
                            }

                            Lbl {
                                x: 12
                                y: 171
                                tone: "ink"
                                text: `T${cards.count + 1} · OPEN`
                            }

                            Text {
                                x: 12
                                y: 193
                                width: 232
                                wrapMode: Text.Wrap
                                text: "A theme folder added under ~/.config/axon/themes appears here."
                                lineHeight: 16
                                lineHeightMode: Text.FixedHeight
                                font.family: Type.ui
                                font.weight: Font.Medium
                                font.pixelSize: 13
                                color: Neon.ink3
                            }
                        }
                    }
                }

                Words {
                    objectName: "status"
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    visible: text !== ""
                    text: !Axon.up ? "AXON IS NOT ANSWERING: THE THEME CANNOT CHANGE RIGHT NOW" : root.themeSwitch.refusal !== "" ? `REFUSED · ${root.themeSwitch.refusal}` : root.themeSwitch.topic.status === "error" ? root.themeSwitch.topic.errorMessage : ""
                    color: Neon.redHi
                }

                Row {
                    Layout.topMargin: 12
                    spacing: 10

                    Lbl {
                        text: "WHAT SWITCHES"
                    }

                    Lbl {
                        objectName: "switchesTo"
                        tone: "ink"
                        visible: root.focused !== null
                        text: root.focused === null ? "" : root.focused.id === root.themeSwitch.activeId ? "· CURRENT THEME" : `· TO ${root.focused.name}` + (root.focused.wallpaper ? ` · WALLPAPER ${Base.ThemeMenuScripts.themeMenu.wallpaperTitle(root.focused.wallpaper)}` : "")
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    columns: 4
                    columnSpacing: 16
                    rowSpacing: 0

                    Repeater {
                        model: root.themeSwitch.readiness
                        TargetLine {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                        }
                    }
                }
            }

            // A switch under way (the board's state frames): its rows, the plate when a group failed.
            Item {
                id: applying
                objectName: "applying"
                visible: root.progress !== null
                anchors.fill: parent

                readonly property var progress: root.progress ?? {
                    state: "queued",
                    groups: [],
                    done: 0,
                    total: 0,
                    failing: [],
                    error: null
                }
                readonly property bool bad: progress.state === "partial" || progress.state === "failed"
                readonly property string toName: root.themeSwitch.nameOf(root.themeSwitch.to !== "" ? root.themeSwitch.to : root.themeSwitch.activeId)
                readonly property real extra: bad ? plate.height - 12 : 0

                // The danger plate: the one inversion, its title in a frozen glitch [motion 19-21].
                Rectangle {
                    id: plate
                    objectName: "plate"
                    visible: applying.bad
                    x: 1
                    y: 1
                    width: parent.width - 2
                    height: visible ? plateRow.implicitHeight + 17 : 0
                    color: Neon.redHi

                    RowLayout {
                        id: plateRow
                        x: 14
                        y: 9
                        width: parent.width - 28
                        spacing: 10

                        Column {
                            Layout.fillWidth: true
                            spacing: 5

                            Lbl {
                                onPlate: true
                                text: applying.progress.state === "failed" ? "FAILED · NOTHING SWITCHED" : `PARTIAL · ${applying.progress.done - applying.progress.failing.length} OF ${applying.progress.total} SWITCHED`
                            }

                            Glitch {
                                objectName: "plateTitle"
                                width: parent.width
                                colour: Neon.void0
                                text: applying.progress.state === "failed" ? `${applying.toName} did not apply`.toUpperCase() : `${Base.ThemeMenuScripts.themeMenu.except(applying.progress.failing)} ${applying.progress.failing.length === 1 && applying.progress.failing[0].state === "setup" ? "needs setup" : "failed"}`.toUpperCase()
                                font.family: Type.deco
                                font.weight: Font.ExtraBold
                                font.pixelSize: 16
                                font.letterSpacing: Type.tracking(0.1, 16)
                            }

                            Text {
                                objectName: "plateText"
                                width: parent.width
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                                text: applying.progress.state === "failed" ? (applying.progress.error?.message ?? "") : applying.progress.failing.map(row => row.detail).filter(detail => detail !== "").join("\n") || "Retry applies the theme to every target again."
                                lineHeight: 15
                                lineHeightMode: Text.FixedHeight
                                font.family: Type.ui
                                font.weight: Font.DemiBold
                                font.pixelSize: 13
                                color: Neon.void0
                                textFormat: Text.PlainText
                            }
                        }

                        // RETRY, inverted on the plate (the board's .btn-inv).
                        TextButton {
                            objectName: "retry"
                            Layout.alignment: Qt.AlignVCenter
                            visible: applying.progress.state === "partial"
                            look: ({
                                    tone: "plate"
                                })
                            text: "Retry"
                            focusable: false
                            needsAxon: true
                            onClicked: root.themeSwitch.retry()
                        }
                    }
                }

                ColumnLayout {
                    x: 14
                    y: applying.bad ? plate.height + 8 : 12
                    width: parent.width - 28
                    height: parent.height - y - 12
                    spacing: 0

                    // The head, in place of the plate's: the state, the theme, where it came from, the count.
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 30
                        visible: !applying.bad
                        spacing: 10

                        Column {
                            Layout.alignment: Qt.AlignBottom
                            spacing: 6

                            Lbl {
                                objectName: "stateLabel"
                                tone: applying.progress.state === "ok" ? "cy" : "red"
                                text: applying.progress.state === "queued" ? "WAITING" : applying.progress.state === "ok" ? "APPLIED" : "APPLYING"
                            }

                            Line {
                                objectName: "title"
                                text: applying.toName
                                font.family: Type.deco
                                font.weight: Font.Bold
                                font.pixelSize: 15
                                font.letterSpacing: Type.tracking(0.14, 15)
                                color: Neon.red
                            }
                        }

                        Line {
                            Layout.alignment: Qt.AlignBottom
                            visible: root.themeSwitch.from !== ""
                            text: `${root.themeSwitch.nameOf(root.themeSwitch.from)} → ${applying.toName}`.toUpperCase()
                            font.family: Type.mono
                            font.pixelSize: 11
                            font.letterSpacing: Type.tracking(0.04, 11)
                            color: Neon.ink3
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Column {
                            Layout.alignment: Qt.AlignBottom
                            spacing: 5

                            Line {
                                objectName: "progressCount"
                                anchors.right: parent.right
                                text: `${applying.progress.done} / ${applying.progress.total}`
                                font.family: Type.mono
                                font.pixelSize: 11
                                color: Neon.ink2
                            }

                            // One cell per group: lit when done, hot while running.
                            Row {
                                spacing: 2

                                Repeater {
                                    model: applying.progress.groups

                                    Rectangle {
                                        required property var modelData
                                        width: 9
                                        height: 7
                                        color: modelData.state === "done" ? Neon.red : modelData.state === "running" ? Neon.redHi : Neon.redOff
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: applying.bad ? 0 : 9
                        spacing: 0

                        Repeater {
                            model: applying.progress.groups
                            TargetLine {
                                Layout.fillWidth: true
                                listed: true
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    Row {
                        spacing: 8

                        Lbl {
                            anchors.verticalCenter: parent.verticalCenter
                            tone: "ink"
                            text: "ESC"
                        }

                        Words {
                            anchors.verticalCenter: parent.verticalCenter
                            size: 11
                            color: Neon.ink3
                            text: root.themeSwitch.refusal !== "" ? `refused: ${root.themeSwitch.refusal}` : applying.progress.state === "queued" || applying.progress.state === "applying" ? "closes the menu; the switch keeps running" : "close"
                        }
                    }
                }
            }
        }
    }
}
