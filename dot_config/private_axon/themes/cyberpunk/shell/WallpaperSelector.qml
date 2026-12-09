// The cyberpunk override of the wallpaper_selector slot (WallpaperPicker board): the active theme's
// wallpapers (axon theme.list collection=wallpapers) as a six-column grid of cut thumbnails under a
// WALLPAPER head with the theme's folder, its file count and the search, and the light/dark switch and
// key hints at the foot. It opens, closes and moves as the base selector: CTRL+SUPER+T, the overview's
// /wallpaper, the settings window or IPC open it; Esc, a click outside or a choice close it; typing
// searches, the arrows move (left and right while the search is empty), Enter chooses.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.lib.ui as UI
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.pickers
import qs.lib.domain

PopupSurface {
    slot: "wallpaper_selector"
    exclusiveZone: 0
    anchors.top: true
    // Quickshell's _Window qmltypes give `margins` an opaque type, so qmllint cannot see its fields.
    margins.top: 46 // qmllint disable missing-property

    Item {
        id: root

        readonly property int columns: 6
        readonly property var activeTheme: DomainScripts.theme.activeTheme(theme.data)
        readonly property string themeId: activeTheme?.id ?? ""
        readonly property var modes: activeTheme?.modes ?? []
        // The themes that have both modes, which the switch would change were one of them active.
        readonly property var twoModeThemes: (theme.data?.themes ?? []).filter(row => (row.modes ?? []).length > 1).map(row => row.name)
        readonly property int waiting: wallpapers.items.filter(row => typeof row.thumbnail !== "string").length
        property int selected: 0 // the keyboard selection, a cell of the grid

        implicitWidth: 1222
        implicitHeight: 592

        // No choice while axon is down, nor from a tile a new daemon instance has not listed yet.
        function choose(row) {
            if (row === undefined || !Axon.up || !wallpapers.hasPage)
                return;
            Axon.call("theme.set_wallpaper", {
                name: row.id
            });
            Popups.close("wallpaper_selector");
        }

        function move(delta) {
            selected = Math.max(0, Math.min(grid.count - 1, selected + delta));
            grid.positionViewAtIndex(selected, GridView.Contain);
        }

        // ~ for the home folder, as the board writes the path.
        function shortPath(path) {
            const home = Quickshell.env("HOME") ?? "";
            return home !== "" && path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
        }

        AxonTopic {
            id: theme
            name: "theme"
        }

        // The active theme's images. Until the first theme snapshot names the active theme, a request
        // for theme "" would be answered not_found, so the list waits.
        AxonList {
            id: wallpapers
            method: "theme.list"
            collection: "wallpapers"
            args: ({
                    theme: root.themeId,
                    query: field.text
                })
            collectionRev: root.activeTheme?.wallpapers.rev ?? null
            active: root.themeId !== ""
        }

        // The panel slides down and fades in; its title stutters on [motion 4, 7].
        CutFrame {
            id: panel
            objectName: "panel"
            width: parent.width
            height: parent.height
            cut: 14
            cutTopRight: true
            cutBottomLeft: true
            fill: Neon.panel
            border: Neon.line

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

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.topMargin: 18
                anchors.bottomMargin: 18
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44
                    spacing: 16

                    Line {
                        id: title
                        text: "WALLPAPER"
                        font.family: Type.deco
                        font.weight: Font.Bold
                        font.pixelSize: 24
                        font.letterSpacing: Type.tracking(0.16, 24)
                        color: Neon.red
                    }

                    Row {
                        spacing: 4
                        UI.KeyCap {
                            text: "Ctrl"
                        }
                        UI.KeyCap {
                            text: "Super"
                        }
                        UI.KeyCap {
                            text: "T"
                        }
                    }

                    VRule {
                        Layout.preferredHeight: 32
                    }

                    // The folder takes what the head leaves, and a path too long for it loses its start.
                    Column {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.maximumWidth: implicitWidth
                        spacing: 5

                        Lbl {
                            tone: "ink"
                            text: root.activeTheme === null ? "FOLDER" : `FOLDER · THEME ${root.activeTheme.name}`
                        }

                        Row {
                            id: folder
                            readonly property string path: root.shortPath(root.activeTheme?.wallpaper_dir ?? "")
                            readonly property int cut: path.lastIndexOf("/") + 1

                            width: parent.width

                            Line {
                                objectName: "folder"
                                width: Math.min(implicitWidth, folder.width - leaf.implicitWidth)
                                text: folder.path.slice(0, folder.cut)
                                elide: Text.ElideLeft
                                font.family: Type.mono
                                font.pixelSize: 14
                                color: Neon.ink2
                            }
                            Line {
                                id: leaf
                                text: folder.path.slice(folder.cut)
                                font.family: Type.mono
                                font.pixelSize: 14
                                color: Neon.cy
                            }
                        }
                    }

                    Column {
                        spacing: 5

                        Lbl {
                            tone: "ink"
                            text: "FILES"
                        }

                        Line {
                            objectName: "files"
                            text: root.activeTheme === null ? "–" : `${root.activeTheme.wallpapers?.count ?? 0}`
                            font.family: Type.mono
                            font.pixelSize: 15
                            color: Neon.ink
                        }
                    }

                    // Thumbnails axon has not made yet, of the rows the grid holds (WallpaperPicker board,
                    // "generating thumbnails").
                    Column {
                        objectName: "thumbnails"
                        visible: root.waiting > 0
                        spacing: 5

                        Lbl {
                            text: `THUMBNAILS · ${wallpapers.items.length - root.waiting} / ${wallpapers.items.length}`
                        }

                        Seg {
                            count: Math.min(16, wallpapers.items.length)
                            value: wallpapers.items.length === 0 ? 0 : 1 - root.waiting / wallpapers.items.length
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    SearchField {
                        id: field
                        objectName: "field"
                        focus: true
                        placeholder: "Type to search"
                        onAccepted: root.choose(wallpapers.items[root.selected])
                        onStep: (dx, dy) => root.move(dx + dy * root.columns)
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    Layout.bottomMargin: 14
                    implicitHeight: 1
                    color: Neon.line
                }

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    GridView {
                        id: grid
                        objectName: "grid"
                        anchors.fill: parent
                        // Room for the selection's brackets; a cell carries its tile's 14 px gap on the right,
                        // so the view runs that far past the panel's edge and six cells fit its width.
                        anchors.margins: -6
                        anchors.rightMargin: -14
                        topMargin: 6
                        leftMargin: 6
                        cellWidth: (width - 6.5) / root.columns
                        cellHeight: (cellWidth - 14) * 10 / 16 + 7 + 14 + 14
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: ScriptModel {
                            values: wallpapers.items
                            objectProp: "id"
                        }
                        // The next page once the view shows the last row; a page that does not fill the
                        // view leaves it at the end, so a new count asks too.
                        onAtYEndChanged: if (atYEnd)
                            wallpapers.fetchMore()
                        onCountChanged: if (atYEnd)
                            wallpapers.fetchMore()

                        delegate: WallTile {
                            required property int index
                            width: grid.cellWidth - 14
                            height: grid.cellHeight - 14
                            current: index === root.selected
                            onHovered: root.selected = index
                            onChosen: root.choose(row)
                        }
                    }

                    // Nothing to show: an empty folder names where images go; a search that matches none
                    // says so; axon down says why there is nothing.
                    Column {
                        objectName: "empty"
                        anchors.centerIn: parent
                        visible: grid.count === 0 && !wallpapers.loading && (theme.hasData || !Axon.up)
                        spacing: 8

                        Line {
                            objectName: "emptyTitle"
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: !Axon.up && !theme.hasData ? "AXON IS NOT ANSWERING" : field.text === "" ? "NO WALLPAPERS IN THIS THEME'S FOLDER" : "NO WALLPAPER MATCHES"
                            font.family: Type.deco
                            font.weight: Font.DemiBold
                            font.pixelSize: 13
                            font.letterSpacing: Type.tracking(0.16, 13)
                            color: Neon.redMid
                        }

                        Words {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: field.text === "" && theme.hasData
                            text: `Copy images into ${root.shortPath(root.activeTheme?.wallpaper_dir ?? "")}`
                            color: Neon.ink3
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 34
                    spacing: 12

                    // A theme with one mode has nothing to switch: the button stays, dimmed, and says why.
                    UI.TextButton {
                        objectName: "mode"
                        enabled: root.modes.length > 1
                        needsAxon: true
                        symbol: Theme.mode === "dark" ? "dark_mode" : "light_mode"
                        text: Theme.mode === "dark" ? "Dark" : "Light"
                        onClicked: Axon.call("theme.set_mode", {
                            mode: Theme.mode === "dark" ? "light" : "dark"
                        })
                    }

                    Words {
                        id: modeWhy
                        objectName: "modeWhy"
                        Layout.fillWidth: true
                        visible: root.activeTheme !== null && root.modes.length < 2
                        text: root.twoModeThemes.length === 0 ? `${root.activeTheme?.name ?? ""} has one mode.` : `${root.activeTheme?.name ?? ""} has one mode, so light and dark only apply to ${root.twoModeThemes.join(", ")}.`
                        font.weight: Font.Medium
                        color: Neon.ink3
                    }

                    Item {
                        Layout.fillWidth: true
                        visible: !modeWhy.visible
                    }

                    Words {
                        objectName: "offline"
                        visible: !Axon.up
                        text: "axon is not answering: nothing can be chosen"
                        color: Neon.redHi
                    }

                    Hint {
                        keys: ["arrow_back", "arrow_upward", "arrow_downward", "arrow_forward"]
                        what: "MOVE"
                    }

                    Hint {
                        keys: ["Enter"]
                        what: "APPLY"
                    }

                    // CANCEL with its key inside the plate: the button's own face, in its font and ink.
                    UI.TextButton {
                        id: cancel
                        objectName: "cancel"
                        implicitWidth: cancelFace.implicitWidth + 2 * padding
                        Accessible.name: "Cancel"
                        onClicked: Popups.close("wallpaper_selector")

                        Row {
                            id: cancelFace
                            anchors.centerIn: parent
                            spacing: 8

                            UI.Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Cancel"
                                font: cancel.font
                                color: cancel.ink
                            }

                            UI.KeyCap {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Esc"
                            }
                        }
                    }
                }
            }
        }
    }
}
