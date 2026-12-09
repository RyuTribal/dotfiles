pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.axon
import qs.lib.config
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// The tray on the rail: the pinned items (bar.tray.pinnedItems, inverted by invertPinnedItems), a
// chevron that drops the others down in a panel under the rail, and the input method's code while
// there are several methods.
Row {
    id: root

    property var screen: null
    property bool overflowExpanded: false
    readonly property var rows: DomainScripts.tray.serving(tray.status, tray.errorCode) ? tray.data?.items ?? [] : []
    readonly property var split: DomainScripts.tray.splitPinned(rows, Config.options.bar.tray.pinnedItems, Config.options.bar.tray.invertPinnedItems)
    readonly property var codes: DomainScripts.input.layoutCodes(input.status, input.data?.methods ?? [])

    spacing: 10
    onSplitChanged: {
        if (split.unpinned.length === 0)
            overflowExpanded = false;
    }

    AxonTopic {
        id: tray
        name: "tray"
    }

    AxonTopic {
        id: input
        name: "input"
    }

    IconButton {
        id: chevron
        objectName: "trayOverflowButton"
        visible: root.split.unpinned.length > 0
        anchors.verticalCenter: parent.verticalCenter
        screen: root.screen
        name: root.overflowExpanded ? "expand_less" : "expand_more"
        size: 16
        glyphColour: root.overflowExpanded ? Neon.red : Neon.ink3
        tipValue: root.overflowExpanded ? "" : `${root.split.unpinned.length} more`
        onClicked: root.overflowExpanded = !root.overflowExpanded
    }

    Repeater {
        objectName: "pinnedRepeater"
        model: RowModel {
            rows: root.split.pinned
        }

        TrayIcon {
            required property var modelData

            anchors.verticalCenter: parent.verticalCenter
            item: modelData
            screen: root.screen
        }
    }

    Readout {
        objectName: "inputCode"
        visible: root.codes.length > 1
        anchors.verticalCenter: parent.verticalCenter

        Line {
            text: DomainScripts.input.currentCode(input.status, input.data?.methods ?? [], input.data?.current ?? "").toUpperCase()
            font.family: Type.mono
            font.pixelSize: 11
            color: Neon.ink2
        }
    }

    Hanger {
        objectName: "trayOverflow"
        target: chevron
        screen: root.screen
        wanted: root.overflowExpanded

        CutFrame {
            width: grid.implicitWidth + 24
            height: grid.implicitHeight + 24
            cut: 10

            Grid {
                id: grid
                x: 12
                y: 12
                columns: Math.ceil(Math.sqrt(root.split.unpinned.length))
                spacing: 14

                Repeater {
                    objectName: "overflowRepeater"
                    model: RowModel {
                        rows: root.split.unpinned
                    }

                    TrayIcon {
                        required property var modelData

                        item: modelData
                        onBar: false
                        screen: root.screen
                    }
                }
            }
        }
    }
}
