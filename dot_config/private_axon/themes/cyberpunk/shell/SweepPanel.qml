// The cyberpunk override of the sweep_panel slot (Sweep board): the disk usage inspector in a floating
// window titled "sweep", on the base's SweepState. A header with the listed path and its total, a row of
// frame buttons (up, rescan, restore all, and the hot delete), the entries by size, and a footer that
// counts what is staged. A running scan is a sweeping meter with its count; axon down or a failed engine
// is the danger plate. Delete asks first on a red-framed card over the scrim. SUPER+U or the overview's
// `>` sweep entry opens it through Session.sweepOpen; Esc closes the confirmation, then the window, and a
// click outside does not.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.lib.axon
import qs.lib.shell
import qs.lib.ui as UI
import qs.surfaces.sweep_panel
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.sweep

Scope {
    id: root

    readonly property QtObject window: loader.item
    property bool confirming: false
    // The danger plate's heading and command while axon or the engine cannot serve, else "".
    readonly property var outage: {
        if (!Axon.up)
            return {
                heading: "Can't reach axon",
                detail: "systemctl --user status axond.socket axond"
            };
        const status = root.sweep.topic.status;
        if (status === "failed")
            return {
                heading: "Sweep engine failed",
                detail: "axon engine.restart name=sweep"
            };
        if (status === "error" || status === "unconfigured")
            return {
                heading: "Sweep engine error",
                detail: root.sweep.topic.errorMessage
            };
        return null;
    }

    // A window of the panel drew a frame. Frames arrive queued from the render thread, so one the closed
    // window drew can arrive after the close: only a frame of the window shown now counts.
    function frameDrawn(window) {
        if (loader.item === window)
            Session.sweepShown = true;
    }

    readonly property SweepState sweep: SweepState {
        active: Session.sweepOpen
    }

    Connections {
        target: Session

        function onSweepOpenChanged() {
            if (Session.sweepOpen)
                return;
            Session.sweepShown = false;
            root.confirming = false;
        }
    }

    Loader {
        id: loader
        active: Session.sweepOpen

        sourceComponent: FloatingWindow {
            id: panel

            title: "sweep"
            implicitWidth: 760
            implicitHeight: 540
            color: Neon.win
            onVisibleChanged: {
                if (!visible)
                    Session.sweepOpen = false;
            }

            Connections {
                target: body.Window.window
                enabled: !Session.sweepShown

                function onFrameSwapped() {
                    root.frameDrawn(panel);
                }
            }

            Item {
                id: body

                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: {
                    if (root.confirming)
                        root.confirming = false;
                    else
                        Session.sweepOpen = false;
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    anchors.topMargin: 12
                    anchors.bottomMargin: 12
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 26
                        spacing: 14

                        Line {
                            id: title
                            objectName: "title"
                            text: "Sweep"
                            font.family: Type.deco
                            font.weight: Font.Bold
                            font.pixelSize: 18
                            font.letterSpacing: Type.tracking(0.16, 18)
                            font.capitalization: Font.AllUppercase
                            color: Neon.red

                            Stutter {
                                target: title
                                running: true
                            }
                        }

                        Lbl {
                            Layout.topMargin: 3
                            text: "axon"
                            tone: "ink"
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6
                            implicitHeight: 22

                            Rectangle {
                                width: 1
                                height: parent.height
                                color: Neon.line2
                            }

                            Row {
                                x: 14
                                width: parent.width - x
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 8

                                Lbl {
                                    id: pathLabel
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Path"
                                    tone: "ink"
                                }

                                Line {
                                    objectName: "path"
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - pathLabel.width - parent.spacing
                                    text: root.sweep.curPath || root.sweep.scanPath
                                    textFormat: Text.PlainText
                                    elide: Text.ElideMiddle
                                    font.family: Type.mono
                                    font.pixelSize: 12
                                    color: Neon.ink2
                                }
                            }
                        }

                        Row {
                            spacing: 8

                            Lbl {
                                anchors.baseline: total.baseline
                                text: "Total"
                                tone: "ink"
                            }

                            Line {
                                id: total
                                objectName: "total"
                                text: root.sweep.totalHuman || "--"
                                font.family: Type.mono
                                font.pixelSize: 17
                                color: Neon.ink
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        UI.TextButton {
                            objectName: "upButton"
                            look: ({
                                    tone: "quiet"
                                })
                            text: "Up"
                            symbol: "arrow_upward"
                            enabled: root.sweep.parentId !== null
                            onClicked: root.sweep.up()
                        }

                        UI.TextButton {
                            objectName: "rescanButton"
                            look: ({
                                    tone: "quiet"
                                })
                            text: "Rescan"
                            symbol: "refresh"
                            needsAxon: true
                            onClicked: root.sweep.scan(root.sweep.scanPath)
                        }

                        UI.TextButton {
                            objectName: "restoreButton"
                            look: ({
                                    tone: "quiet"
                                })
                            text: "Restore all"
                            symbol: "undo"
                            needsAxon: true
                            enabled: root.sweep.stagedCount > 0
                            onClicked: root.sweep.restoreAll()
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        UI.TextButton {
                            objectName: "deleteButton"
                            variant: root.sweep.stagedCount > 0 ? "danger" : "secondary"
                            look: root.sweep.stagedCount > 0 ? ({}) : ({
                                    tone: "quiet",
                                    ink: Neon.redHi
                                })
                            text: root.sweep.stagedCount > 0 ? `delete ${root.sweep.stagedCount} (${root.sweep.stagedHuman})` : "nothing staged"
                            symbol: "delete_forever"
                            needsAxon: true
                            enabled: root.sweep.stagedCount > 0 && root.sweep.canStage
                            onClicked: root.confirming = true
                        }
                    }

                    DangerPlate {
                        objectName: "outage"
                        Layout.fillWidth: true
                        visible: root.outage !== null
                        heading: root.outage?.heading ?? ""
                        detail: root.outage?.detail ?? ""
                        noteGlyph: "sync"
                        note: Axon.up ? "" : "Retrying while open"
                    }

                    RowLayout {
                        objectName: "statusRow"
                        Layout.fillWidth: true
                        Layout.preferredHeight: 24
                        visible: root.outage === null && (root.sweep.scanning || !root.sweep.ready)
                        spacing: 12

                        Lbl {
                            text: root.sweep.scanning ? "Scanning" : root.sweep.topic.status === "starting" ? "Restoring" : "Idle"
                            tone: root.sweep.scanning ? "red" : "ink"
                        }

                        ScanMeter {
                            visible: root.sweep.scanning
                        }

                        Line {
                            objectName: "status"
                            Layout.fillWidth: true
                            text: root.sweep.scanning ? root.sweep.status.replace(/^scanning…\s*/, "") : root.sweep.status
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: Type.mono
                            font.pixelSize: 13
                            color: Neon.ink
                        }
                    }

                    ListView {
                        id: list

                        readonly property real largest: root.sweep.entries.reduce((most, entry) => Math.max(most, entry.size), 1)

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 3
                        currentIndex: -1
                        boundsBehavior: Flickable.StopAtBounds
                        model: RowModel {
                            rows: root.sweep.entries
                        }
                        // A directory with more than 100 children arrives in pages.
                        onAtYEndChanged: {
                            if (atYEnd)
                                root.sweep.fetchMore();
                        }

                        delegate: SweepRow {
                            width: list.width
                            largest: list.largest
                            canStage: root.sweep.canStage
                            onOpened: id => root.sweep.open(id)
                            onMarkToggled: (id, marked) => marked ? root.sweep.unmark(id) : root.sweep.mark(id)
                        }
                    }

                    // The footer: what is staged, as the board counts it, or the view's own failure, or the
                    // status; nothing while the danger plate already says why.
                    RowLayout {
                        id: footerRow

                        readonly property bool staged: root.sweep.stagedLine !== "" && root.sweep.footer === root.sweep.stagedLine

                        Layout.fillWidth: true
                        visible: root.outage === null && root.sweep.footer !== ""
                        spacing: 10

                        Lbl {
                            visible: footerRow.staged
                            text: `${root.sweep.stagedCount} staged · ${root.sweep.stagedHuman}`
                            color: Neon.redHi
                        }

                        Line {
                            objectName: "footer"
                            Layout.fillWidth: true
                            text: footerRow.staged ? "In the sweep trash until you delete them." : root.sweep.footer
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            font.family: Type.ui
                            font.weight: Font.Medium
                            font.pixelSize: 13
                            color: footerRow.staged || root.sweep.footer === root.sweep.status ? Neon.ink2 : Neon.redHi
                        }
                    }
                }

                Rectangle {
                    objectName: "confirm"
                    anchors.fill: parent
                    visible: root.confirming
                    color: Neon.scrim

                    MouseArea {
                        anchors.fill: parent
                    }

                    CutFrame {
                        anchors.centerIn: parent
                        width: 360
                        height: confirm.implicitHeight + 28
                        cut: 12
                        cutTopRight: true
                        cutBottomLeft: true
                        fill: Neon.panel
                        border: Neon.red

                        ColumnLayout {
                            id: confirm

                            x: 16
                            y: 14
                            width: parent.width - 32
                            spacing: 12

                            Text {
                                objectName: "confirmText"
                                Layout.fillWidth: true
                                text: `Permanently delete ${root.sweep.stagedCount} ${root.sweep.stagedCount === 1 ? "item" : "items"}, ${root.sweep.stagedHuman}?`
                                textFormat: Text.PlainText
                                wrapMode: Text.Wrap
                                lineHeight: 1.2
                                font.family: Type.ui
                                font.weight: Font.Bold
                                font.pixelSize: 17
                                font.letterSpacing: Type.tracking(0.02, 17)
                                color: Neon.ink
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignRight
                                spacing: 8

                                UI.TextButton {
                                    objectName: "cancelButton"
                                    look: ({
                                            tone: "quiet"
                                        })
                                    text: "Cancel"
                                    onClicked: root.confirming = false
                                }

                                UI.TextButton {
                                    objectName: "confirmButton"
                                    variant: "danger"
                                    text: "Delete forever"
                                    symbol: "delete_forever"
                                    needsAxon: true
                                    onClicked: {
                                        root.sweep.commit();
                                        root.confirming = false;
                                    }
                                }
                            }
                        }
                    }
                }

                // Every click in the panel dismisses this view's failure. This lies over everything else,
                // takes the press first and passes it on, so the control under it still gets its click.
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onPressed: mouse => {
                        root.sweep.dismissFailure();
                        mouse.accepted = false;
                    }
                }
            }
        }
    }
}
