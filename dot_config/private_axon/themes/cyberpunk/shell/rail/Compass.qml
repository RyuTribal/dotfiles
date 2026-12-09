pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import qs.surfaces.bar as Base
import "rail.js" as Rail

// The workspace compass of this rail's monitor (Main board .compass): the shown group of workspaces as
// numbered cells with a glyph for the window each shows, the active one on a red fill cut at the top
// right, a caret above it that slides to the next active one [motion 14] and leaves a ghost where it was,
// a tick scale, and the target line naming the focused window. While Super is held each cell shows a pip
// per window and the line counts them. A click focuses a workspace, the wheel the next or the previous
// one, a right click toggles the overview and the back button the special workspace.
Item {
    id: root

    required property string monitorName

    readonly property int shown: Config.options.bar.workspaces.shown
    readonly property real cellWidth: width / shown
    readonly property var monitor: hypr.data?.monitors.find(row => row.id === root.monitorName) ?? null
    readonly property var windows: DomainScripts.hypr.indexBy(hypr.data?.windows ?? [], "id")
    readonly property var workspaces: DomainScripts.hypr.indexBy(hypr.data?.workspaces ?? [], "ws_id")
    readonly property int group: Base.BarScripts.bar.workspaceGroup(monitor?.active_workspace ?? null, shown)
    readonly property int activeIndex: ((monitor?.active_workspace ?? 1) - 1) % shown
    readonly property var lines: DomainScripts.hypr.barTitle(windows[hypr.data?.active_window] ?? null, monitor?.id, windows[workspaces[monitor?.active_workspace]?.icon_window] ?? null, "desktop", `Workspace ${monitor?.active_workspace ?? 1}`)
    readonly property var counts: Array.from({
        length: shown
    }, (_, index) => root.workspaces[root.group * root.shown + index + 1]?.windows ?? 0)
    readonly property int windowCount: counts.reduce((sum, count) => sum + count, 0)
    readonly property int occupiedCount: counts.filter(count => count > 0).length
    readonly property bool superHeld: Session.superHeld
    property int previousIndex: -1 // the cell the caret left, while its ghost shows
    property int caretIndex: -1 // the cell the caret was last sent to

    implicitWidth: 500
    implicitHeight: 40

    function caretX(index) {
        return index * cellWidth + cellWidth / 2 - 5;
    }

    // A switch while the caret is still on its way (more than a pixel from its cell; the ease's tail
    // under a pixel counts as arrived) keeps the ghost on the cell the run began from and takes the
    // short duration.
    onActiveIndexChanged: {
        const rapid = Math.abs(caret.x - caretX(caretIndex)) >= 1;
        previousIndex = rapid ? previousIndex : caretIndex;
        caretMove.duration = rapid ? Motion.underlineFloor : Motion.underline;
        caretIndex = activeIndex;
        caret.x = caretX(activeIndex);
        ghostFade.restart();
    }
    onCellWidthChanged: caret.x = caretX(activeIndex)
    Component.onCompleted: {
        caretIndex = activeIndex;
        caret.x = caretX(activeIndex);
    }

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (event.angleDelta.y !== 0)
                Axon.call("hypr.focus_workspace", {
                    relative: event.angleDelta.y < 0 ? 1 : -1
                });
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton | Qt.BackButton
        onPressed: event => {
            if (event.button === Qt.RightButton)
                Popups.toggle("overview");
            else
                Axon.call("hypr.toggle_special", {
                    name: ""
                });
        }
    }

    Row {
        id: cells
        y: 2 // the board's row, measured on its render: cells 2 to 21, ticks from 21, the line's caps from 29
        height: 19

        Repeater {
            objectName: "workspaceCells"
            model: root.shown

            MouseArea {
                id: cell

                required property int index
                readonly property int number: root.group * root.shown + index + 1
                readonly property var workspace: root.workspaces[number]
                readonly property string glyph: Rail.classGlyph(root.windows[workspace?.icon_window]?.class)
                readonly property bool isActive: index === root.activeIndex && root.monitor !== null
                readonly property bool occupied: workspace !== undefined
                readonly property bool wasActive: index === root.previousIndex && !isActive

                objectName: "workspaceCell"
                width: root.cellWidth
                height: parent.height
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPressed: Axon.call("hypr.focus_workspace", {
                    id: cell.number
                })

                CutFrame {
                    anchors.fill: parent
                    cut: 7
                    borderWidth: 0
                    fill: Neon.redFill
                    opacity: cell.isActive ? 1 : cell.wasActive ? 0.45 * ghost.opacity : 0
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 5

                    Line {
                        objectName: "workspaceNumber"
                        anchors.verticalCenter: parent.verticalCenter
                        text: Base.BarScripts.bar.workspaceLabel(cell.number, Config.options.bar.workspaces.numberMap)
                        font.family: Type.deco
                        font.weight: Font.DemiBold
                        font.pixelSize: 9
                        font.letterSpacing: Type.tracking(0.08, 9)
                        color: cell.isActive || cell.containsMouse ? Neon.redHi : cell.occupied ? Neon.redMid : Neon.ink3
                    }

                    Glyph {
                        objectName: "workspaceGlyph"
                        visible: cell.glyph !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        name: cell.glyph
                        font.pixelSize: 16
                        color: cell.isActive ? Neon.ink : Neon.ink2
                    }
                }
            }
        }
    }

    Ticks {
        x: 6
        y: 21
        width: root.width - 12
        visible: !root.superHeld
    }

    Row {
        objectName: "windowPips"
        y: 21
        visible: root.superHeld

        Repeater {
            model: root.shown

            Item {
                id: pipCell

                required property int index

                width: root.cellWidth
                height: 6

                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 2

                    Repeater {
                        model: Math.min(6, root.counts[pipCell.index])

                        Rectangle {
                            width: 3
                            height: 6
                            color: pipCell.index === root.activeIndex ? Neon.redHi : Neon.redMid
                        }
                    }
                }
            }
        }
    }

    Row {
        objectName: "targetLine"
        anchors.horizontalCenter: parent.horizontalCenter
        y: 27
        spacing: 8

        Lbl {
            anchors.baseline: target.baseline
            tone: "ink"
            text: root.superHeld ? "WIN" : "TGT"
        }

        Line {
            id: target
            objectName: "targetText"
            width: Math.min(implicitWidth, 440)
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.superHeld ? `${root.windowCount} windows on ${root.occupiedCount} of ${root.shown} workspaces` : `${root.lines.subtitle} · ${root.lines.title}`
            font.family: Type.ui
            font.weight: Font.Medium
            font.pixelSize: 12
            font.letterSpacing: Type.tracking(0.04, 12)
            color: Neon.ink2
        }
    }

    Item {
        id: ghost
        objectName: "caretGhost"
        x: root.caretX(Math.max(0, root.previousIndex))
        width: 10
        height: 6
        opacity: 0
        visible: root.previousIndex >= 0

        Canvas {
            anchors.fill: parent
            onPaint: {
                const context = getContext("2d");
                context.reset();
                context.strokeStyle = Neon.redMid;
                context.lineWidth = 1;
                context.beginPath();
                context.moveTo(0.7, 0.5);
                context.lineTo(9.3, 0.5);
                context.lineTo(5, 5.2);
                context.closePath();
                context.stroke();
            }
        }

        NumberAnimation on opacity {
            id: ghostFade
            running: false
            from: 1
            to: 0
            duration: Motion.underline * 2
        }
    }

    Rectangle {
        objectName: "caretTrail"
        y: 1
        x: Math.min(ghost.x + 10, caret.x)
        width: Math.abs(caret.x - ghost.x) - 10
        height: 1
        visible: ghost.visible && width > 0
        opacity: ghost.opacity
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: caret.x > ghost.x ? "transparent" : Neon.redMid
            }
            GradientStop {
                position: 1
                color: caret.x > ghost.x ? Neon.redMid : "transparent"
            }
        }
    }

    Item {
        id: caret
        objectName: "caret"
        width: 10
        height: 5
        visible: root.monitor !== null
        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Neon.redGlow
            shadowBlur: 0.5
            shadowHorizontalOffset: 0
            shadowVerticalOffset: 0
            blurMax: 12
        }

        Behavior on x {
            NumberAnimation {
                id: caretMove
                duration: Motion.underline
                easing.type: Motion.underlineEasing
            }
        }

        Canvas {
            anchors.fill: parent
            onPaint: {
                const context = getContext("2d");
                context.reset();
                context.fillStyle = Neon.redHi;
                context.beginPath();
                context.moveTo(0, 0);
                context.lineTo(10, 0);
                context.lineTo(5, 5);
                context.closePath();
                context.fill();
            }
        }
    }
}
