pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import "scan.js" as ScanJs

// One screen's workspace scan (Overview board): a quiet panel cut at two corners holding overview.rows by
// overview.columns workspaces of the group that holds the screen's active workspace, each captioned with
// its number and how many windows it holds, each window a live picture at overview.scale. The active
// workspace is framed red. A click on a workspace goes there, a click on a window focuses it, a middle
// click closes it, and a window dragged onto another workspace moves there. The hints under the grid name
// those. Without good hypr data the scan says why: acquiring, axon down or the topic's trouble, glitched
// when it is down or failed, the grid dimmed under the line when what it shows is stale.
CutFrame {
    id: root

    required property string screenName
    readonly property int rows: Config.options.overview.rows
    readonly property int columns: Config.options.overview.columns
    readonly property int shown: rows * columns
    readonly property real zoom: Config.options.overview.scale
    readonly property var monitors: hypr.data?.monitors ?? []
    readonly property var monitor: monitors.find(row => row.id === screenName) ?? null
    // A named workspace has no number (active_workspace null): the scan shows group 0 then.
    readonly property int group: Math.floor(((monitor?.active_workspace ?? 1) - 1) / shown)
    readonly property real monitorScale: monitor?.scale ?? 1
    readonly property var reserved: monitor?.reserved ?? [0, 0, 0, 0]
    readonly property bool turned: (monitor?.transform ?? 0) % 2 === 1
    readonly property real cellWidth: ((turned ? monitor?.height : monitor?.width) ?? 0) - reserved[0] - reserved[2]
    readonly property real cellHeight: ((turned ? monitor?.width : monitor?.height) ?? 0) - reserved[1] - reserved[3]
    // Without a monitor row the tiles keep the size of this screen's, so the panel holds its shape.
    readonly property real tileWidth: monitor ? cellWidth * zoom / monitorScale : 1920 * zoom
    readonly property real tileHeight: monitor ? cellHeight * zoom / monitorScale : 1160 * zoom
    readonly property real columnGap: 18
    readonly property real caption: 20 // a tile's caption over it
    readonly property real rowGap: 20
    readonly property real padding: 16
    readonly property var groupWindows: (hypr.data?.windows ?? []).filter(row => DomainScripts.hypr.inGroup(row.workspace, group, shown))
    readonly property var scanState: ScanJs.state(Axon.up, hypr.status, hypr.errorMessage, hypr.hasData && monitor !== null, hypr.knownAt, ms => Qt.formatTime(new Date(ms), "hh:mm"))
    // The previews' Wayland toplevels by Hyprland address. Hyprland's toplevel `address` lacks the "0x" of
    // a window row's `address`, and its `wayland` is null until Hyprland names the toplevel.
    cut: 14
    cutBottomLeft: true
    fill: Neon.panel
    border: Neon.line2
    readonly property var toplevels: {
        const byAddress = {};
        for (const toplevel of Hyprland.toplevels.values)
            byAddress[`0x${toplevel.address}`] = toplevel.wayland;
        return byAddress;
    }
    property int dragFrom: -1
    property int dragTarget: -1

    implicitWidth: grid.width + 2 * padding
    implicitHeight: hints.y + hints.height + 14

    function slotX(slot) {
        return (tileWidth + columnGap) * (slot % columns);
    }

    function slotY(slot) {
        return (caption + tileHeight + rowGap) * Math.floor(slot / columns) + caption;
    }

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    // Window rows carry `at` and `size` only while some client subscribes to this topic (axon 30).
    AxonTopic {
        name: "hypr.geometry"
    }

    // The panel slides up into place and fades in as the overview opens.
    ParallelAnimation {
        running: true
        NumberAnimation {
            target: slide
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
    }

    transform: Translate {
        id: slide
    }

    RowLayout {
        id: header
        x: root.padding
        y: root.padding
        width: grid.width
        spacing: 16

        Lbl {
            text: "SCAN · WORKSPACES"
        }

        Ticks {
            Layout.fillWidth: true
        }

        Line {
            objectName: "summary"
            visible: root.scanState.kind !== "stale"
            text: ScanJs.summary(root.groupWindows, root.shown)
            font.family: Type.mono
            font.pixelSize: 13
            font.letterSpacing: Type.tracking(0.02, 13)
            color: Neon.ink2
        }

        Lbl {
            objectName: "staleLine"
            visible: root.scanState.kind === "stale"
            text: root.scanState.line
            color: Neon.redHi
        }
    }

    Item {
        id: grid
        objectName: "workspaces"
        x: root.padding
        y: header.y + 34
        width: root.columns * root.tileWidth + (root.columns - 1) * root.columnGap
        height: root.rows * (root.caption + root.tileHeight) + (root.rows - 1) * root.rowGap
        opacity: root.scanState.kind === "stale" ? 0.5 : 1
        visible: root.scanState.kind === "ok" || root.scanState.kind === "stale"

        Repeater {
            model: root.shown

            Item {
                id: cell
                required property int index
                readonly property int number: root.group * root.shown + index + 1
                readonly property bool active: number === root.monitor?.active_workspace
                readonly property int windows: root.groupWindows.filter(row => row.workspace === number).length
                x: root.slotX(index)
                y: root.slotY(index) - root.caption
                width: root.tileWidth
                height: root.caption + root.tileHeight

                Line {
                    objectName: "number"
                    text: `WS ${ScanJs.two(cell.number)}${cell.active ? " · ACTIVE" : ""}`
                    font.family: Type.deco
                    font.weight: Font.DemiBold
                    font.pixelSize: 11
                    font.letterSpacing: Type.tracking(0.18, 11)
                    color: cell.active ? Neon.redHi : Neon.ink2
                }

                Lbl {
                    objectName: "count"
                    anchors.right: parent.right
                    tone: "ink"
                    text: ScanJs.count(cell.windows)
                }

                Rectangle {
                    id: tile
                    objectName: "workspace"
                    readonly property int number: cell.number
                    property bool dropping: false
                    y: root.caption
                    width: root.tileWidth
                    height: root.tileHeight
                    color: dropping ? Theme.faded(Neon.redFill, 0.8) : Theme.faded(Neon.void1, 0.7)
                    border.width: 1
                    border.color: dropping ? Neon.redHi : Neon.line2

                    Column {
                        anchors.centerIn: parent
                        visible: cell.windows === 0
                        spacing: 10

                        Line {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: ScanJs.two(cell.number)
                            font.family: Type.deco
                            font.weight: Font.Bold
                            font.pixelSize: 44
                            font.letterSpacing: Type.tracking(0.06, 44)
                            color: Theme.faded(Neon.ink3, 0.28)
                        }

                        Lbl {
                            anchors.horizontalCenter: parent.horizontalCenter
                            tone: "ink"
                            text: "NO TARGETS"
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (root.dragTarget !== -1)
                                return;
                            Popups.close("overview");
                            Axon.call("hypr.focus_workspace", {
                                id: cell.number
                            });
                        }
                    }

                    DropArea {
                        anchors.fill: parent
                        onEntered: {
                            root.dragTarget = cell.number;
                            tile.dropping = root.dragFrom !== cell.number;
                        }
                        onExited: {
                            tile.dropping = false;
                            if (root.dragTarget === cell.number)
                                root.dragTarget = -1;
                        }
                    }
                }
            }
        }

        // The active workspace's red frame and its glow; it slides to the next active workspace as the
        // compass caret does, and stutters on as the scan opens.
        Item {
            id: active
            objectName: "active"
            readonly property int slotIndex: (root.monitor?.active_workspace ?? 1) - 1 - root.group * root.shown
            visible: root.monitor?.active_workspace != null
            x: root.slotX(slotIndex)
            y: root.slotY(slotIndex)
            z: 2
            width: root.tileWidth
            height: root.tileHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                color: "transparent"
                border.width: 3
                border.color: Theme.faded(Neon.redGlow, 0.5)
            }

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.width: 1
                border.color: Neon.red
            }

            Behavior on x {
                NumberAnimation {
                    duration: Motion.underlineFloor
                    easing.type: Motion.underlineEasing
                }
            }

            Behavior on y {
                NumberAnimation {
                    duration: Motion.underlineFloor
                    easing.type: Motion.underlineEasing
                }
            }

            Stutter {
                running: true
                target: active
            }
        }

        Item {
            id: windows
            anchors.fill: parent
            z: 1

            Repeater {
                // The windows on the shown group's workspaces; a scratchpad window has no workspace number
                // and is in no group. Rows are matched by id, so a changed row keeps its preview.
                model: ScriptModel {
                    values: root.groupWindows
                    objectProp: "id"
                }

                Target {
                    id: target
                    required property var modelData
                    readonly property int slotIndex: (modelData.workspace - 1) % root.shown
                    window: modelData
                    toplevel: root.toplevels[modelData.address] ?? null
                    monitor: root.monitors.find(row => row.id === modelData.monitor) ?? null
                    zoom: root.zoom
                    onThisScreen: modelData.monitor === root.screenName
                    focused: hypr.data?.active_window === modelData.id
                    xOffset: root.slotX(slotIndex)
                    yOffset: root.slotY(slotIndex)
                    onPicked: root.dragFrom = modelData.workspace
                    onDropped: {
                        const goal = root.dragTarget;
                        root.dragFrom = -1;
                        if (goal !== -1 && goal !== modelData.workspace) {
                            Axon.call("hypr.move_window", {
                                window: modelData.id,
                                workspace: goal
                            });
                            return;
                        }
                        target.goHome();
                    }
                    onClicked: {
                        Popups.close("overview");
                        Axon.call("hypr.focus_window", {
                            window: modelData.id
                        });
                    }
                    onMiddleClicked: Axon.call("hypr.close_window", {
                        window: modelData.id
                    })
                }
            }
        }
    }

    // What stands in for the grid: acquiring, axon down, or the topic's trouble.
    Column {
        objectName: "standIn"
        anchors.centerIn: grid
        visible: !grid.visible
        spacing: 12

        Glitch {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.scanState.kind === "down" || root.scanState.kind === "error"
            text: "NO SIGNAL"
            font.family: Type.deco
            font.weight: Font.Bold
            font.pixelSize: 28
            font.letterSpacing: Type.tracking(0.12, 28)
        }

        Lbl {
            objectName: "stateLine"
            anchors.horizontalCenter: parent.horizontalCenter
            size: 11
            text: root.scanState.line
            tone: root.scanState.kind === "loading" ? "ink" : "red"
            color: root.scanState.kind === "loading" ? Neon.ink3 : Neon.redHi
        }
    }

    RowLayout {
        id: hints
        objectName: "hints"
        x: root.padding
        y: grid.y + grid.height + 18
        width: grid.width
        spacing: 20

        Hint {
            keys: ["←", "→"]
            label: "WORKSPACE"
        }
        Hint {
            keys: ["LMB"]
            label: "FOCUS"
        }
        Hint {
            keys: ["MMB"]
            label: "CLOSE WINDOW"
        }
        Hint {
            keys: ["DRAG"]
            label: "MOVE TO WORKSPACE"
        }
        Hint {
            keys: ["ESC"]
            label: "CLOSE"
        }

        Item {
            Layout.fillWidth: true
        }

        Lbl {
            text: "■ FOCUSED"
            color: Neon.yelMid
        }

        Lbl {
            text: "■ POINTER"
            color: Neon.redHi
        }
    }

    component Hint: RowLayout {
        id: hint
        property var keys
        property string label
        spacing: 7

        Repeater {
            model: hint.keys

            KeyCap {
                required property string modelData
                look: ({
                        size: 12
                    })
                text: modelData
            }
        }

        Lbl {
            tone: "ink"
            text: hint.label
        }
    }
}
