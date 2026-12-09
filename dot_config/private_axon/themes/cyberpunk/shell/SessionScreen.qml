// The cyberpunk override of the session_screen slot (Session board): the base screen's choices, from the
// base SessionChoices, as a 4 x 2 grid of cut tiles under a SESSION head with the user and host, the
// selected choice spelled out with the axon method it sends, the busy warnings as danger plates, and the
// key hints. It opens, closes and moves as the base screen: CTRL+ALT+Delete, the sidebar or IPC open it;
// Esc, a click anywhere, a choice or the session locking close it; arrow keys move, Enter chooses.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.lib.ui
import qs.surfaces.session_screen as Base
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.locksession

PopupSurface {
    id: root

    slot: "session_screen"
    layer: WlrLayer.Overlay
    keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    Item {
        id: page

        // The windows a logout, shutdown or reboot closes (axon's power ops close every window first).
        readonly property int windows: hypr.data?.windows?.length ?? -1
        readonly property string closes: windows < 0 ? "CLOSES ALL WINDOWS" : windows === 1 ? "CLOSES 1 WINDOW" : `CLOSES ${windows} WINDOWS`
        readonly property string closesAll: windows < 0 ? "Closes every window" : windows === 1 ? "Closes its one window" : `Closes all ${windows} windows`
        // The tile the pointer is on, else the one with the keyboard, as the base screen's subtitle.
        readonly property SessionTile named: grid.tiles.find(tile => tile.hovered) ?? grid.tiles.find(tile => tile.activeFocus) ?? null

        // Grid order, as the base screen's: what each tile shows and says it does. The methods are
        // SessionChoices'.
        readonly property var tiles: [
            {
                name: "lock",
                glyph: "lock",
                title: "Lock",
                consequence: "KEEPS SESSION",
                says: "Locks the screen. Everything stays open."
            },
            {
                name: "sleep",
                glyph: "dark_mode",
                title: "Sleep",
                consequence: "KEEPS SESSION",
                says: "Suspends to memory. Everything stays open."
            },
            {
                name: "logout",
                glyph: "logout",
                title: "Logout",
                kills: true,
                says: "%1, then ends the Hyprland session. Unsaved work in them is lost."
            },
            {
                name: "taskManager",
                glyph: "browse_activity",
                title: "Task Manager",
                consequence: "SYSTEM MONITOR",
                says: "Opens the task manager."
            },
            {
                name: "hibernate",
                glyph: "downloading",
                title: "Hibernate",
                consequence: "KEEPS SESSION",
                says: "Saves the session to disk and powers off. Everything comes back on the next start."
            },
            {
                name: "shutdown",
                glyph: "power_settings_new",
                title: "Shutdown",
                kills: true,
                says: "%1, then powers off. Unsaved work in them is lost."
            },
            {
                name: "reboot",
                glyph: "restart_alt",
                title: "Reboot",
                kills: true,
                says: "%1, then reboots. Unsaved work in them is lost."
            },
            {
                name: "firmware",
                glyph: "settings_applications",
                title: "Reboot to firmware",
                kills: true,
                says: "%1, then reboots into the firmware settings. Unsaved work in them is lost."
            }
        ]

        function unavailable(name) {
            if (name !== "taskManager" && !Axon.up)
                return "AXON OFFLINE";
            return name === "hibernate" && !choices.canHibernate ? "UNAVAILABLE" : "";
        }

        Base.SessionChoices {
            id: choices
            slot: root.slot
        }

        AxonTopic {
            id: system
            name: "system"
        }

        AxonTopic {
            id: hypr
            name: "hypr"
        }

        Rectangle {
            anchors.fill: parent
            color: Neon.scrim
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Popups.close(root.slot)
        }

        Column {
            id: column
            objectName: "sessionColumn"
            anchors.centerIn: parent
            width: 842

            // Slides up and fades in as a panel does [motion 4].
            transform: Translate {
                id: rise
            }
            ParallelAnimation {
                running: true
                NumberAnimation {
                    target: rise
                    property: "y"
                    from: Motion.panelTravel
                    to: 0
                    duration: Motion.panelIn
                    easing.type: Motion.panelEasing
                }
                NumberAnimation {
                    target: column
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: Motion.panelIn
                    easing.type: Motion.panelFadeEasing
                }
            }

            Item {
                width: parent.width
                height: title.implicitHeight + 14

                Line {
                    id: title
                    objectName: "title"
                    text: "SESSION"
                    font.family: Type.deco
                    font.weight: Font.Bold
                    font.pixelSize: 32
                    font.letterSpacing: Type.tracking(0.2, 32)
                    color: Neon.red

                    Stutter {
                        running: true
                        target: title
                    }
                }

                Column {
                    objectName: "who"
                    visible: system.hasData
                    anchors.right: parent.right
                    anchors.bottom: title.bottom
                    spacing: 6

                    Lbl {
                        anchors.right: parent.right
                        tone: "ink"
                        text: "USER · HOST"
                    }

                    Line {
                        objectName: "userHost"
                        anchors.right: parent.right
                        text: `${system.data?.user ?? ""}@${system.data?.hostname ?? ""}`
                        font.family: Type.mono
                        font.pixelSize: 15
                        font.letterSpacing: Type.tracking(0.02, 15)
                        color: Neon.ink2
                    }
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Neon.line
                }
            }

            Item {
                width: 1
                height: 24
            }

            Grid {
                id: grid

                readonly property var tiles: Array.from(children).filter(child => child !== repeater)

                // Moves the keyboard as the base screen's KeyNavigation: within the 4 x 2 grid, no wrap.
                function step(from, columns, rows) {
                    const index = tiles.indexOf(from);
                    const column = index % 4 + columns;
                    const row = Math.floor(index / 4) + rows;
                    if (column < 0 || column > 3 || row < 0 || row > 1)
                        return;
                    tiles[row * 4 + column].forceActiveFocus();
                }

                columns: 4
                spacing: 14

                Repeater {
                    id: repeater
                    model: page.tiles

                    SessionTile {
                        id: tile

                        required property var modelData
                        required property int index

                        objectName: modelData.name
                        focus: index === 0
                        name: modelData.name
                        number: index + 1
                        glyph: modelData.glyph
                        title: modelData.title
                        kills: modelData.kills ?? false
                        consequence: modelData.kills ? page.closes : modelData.consequence
                        available: page.unavailable(modelData.name) === ""
                        unavailable: page.unavailable(modelData.name)
                        onRun: choices.choose(modelData.name)
                        Keys.onLeftPressed: grid.step(tile, -1, 0)
                        Keys.onRightPressed: grid.step(tile, 1, 0)
                        Keys.onUpPressed: grid.step(tile, 0, -1)
                        Keys.onDownPressed: grid.step(tile, 0, 1)
                    }
                }
            }

            Item {
                width: 1
                height: 24
            }

            // The selected choice (Session board .desc): its number and name, what it does, what it sends.
            Row {
                objectName: "selected"
                visible: page.named !== null
                spacing: 14

                Column {
                    width: 200
                    spacing: 8

                    Lbl {
                        text: `SELECTED · ${String((page.named?.number ?? 0)).padStart(2, "0")}`
                    }

                    Line {
                        objectName: "selectedName"
                        width: parent.width
                        text: page.named?.title ?? ""
                        elide: Text.ElideRight
                        font.family: Type.ui
                        font.weight: Font.Bold
                        font.pixelSize: 19
                        font.letterSpacing: Type.tracking(0.1, 19)
                        font.capitalization: Font.AllUppercase
                        color: Neon.ink
                    }
                }

                Column {
                    width: 842 - 200 - 14
                    spacing: 8

                    Text {
                        objectName: "subtitle"
                        width: parent.width
                        wrapMode: Text.WordWrap
                        lineHeight: 1.1
                        text: {
                            const named = page.named;
                            if (named === null)
                                return "";
                            if (!named.available)
                                return named.name === "hibernate" && Axon.up ? "Hibernate is not available on this system" : "axon is down, so this choice cannot run now";
                            const says = page.tiles[named.number - 1].says;
                            return says.includes("%1") ? says.arg(page.closesAll) : says;
                        }
                        font.family: Type.ui
                        font.weight: Font.Medium
                        font.pixelSize: 17
                        color: Neon.ink2
                    }

                    Rectangle {
                        objectName: "sends"
                        implicitWidth: sends.implicitWidth + 12
                        implicitHeight: sends.implicitHeight + 6
                        color: Neon.void2

                        Line {
                            id: sends
                            objectName: "sendsText"
                            anchors.centerIn: parent
                            text: page.named === null ? "" : page.named.name === "taskManager" ? Config.options.apps.taskManager.join(" ") : choices.methods[page.named.name]
                            font.family: Type.mono
                            font.pixelSize: 14
                            color: Neon.ink
                        }
                    }
                }
            }

            Item {
                width: 1
                height: 20
                visible: choices.busy.packageManagers || choices.busy.downloads
            }

            Column {
                width: parent.width
                spacing: 10

                Warning {
                    objectName: "packageManagerWarning"
                    visible: choices.busy.packageManagers
                    width: parent.width
                    title: "Package manager running"
                    text: "Shutting down mid-transaction can leave packages half-installed. Let it finish first."
                }

                Warning {
                    objectName: "downloadWarning"
                    visible: choices.busy.downloads
                    width: parent.width
                    title: "Download in progress"
                    text: "There might be a download in progress. Shutting down now would cut it off."
                }
            }

            Item {
                width: 1
                height: 26
            }

            Row {
                objectName: "hints"
                spacing: 18

                Hint {
                    keys: ["←", "↑", "↓", "→"]
                    text: "NAVIGATE"
                }

                Hint {
                    keys: ["ENTER"]
                    text: "SELECT"
                }

                Hint {
                    keys: ["ESC"]
                    text: "CANCEL"
                }

                Hint {
                    keys: ["CLICK"]
                    text: "ANYWHERE TO CANCEL"
                }
            }
        }
    }

    component Hint: Row {
        id: hint

        property list<string> keys
        property alias text: label.text

        spacing: 7

        Repeater {
            model: hint.keys

            KeyCap {
                required property string modelData

                anchors.verticalCenter: parent.verticalCenter
                look: ({
                        size: 13
                    })
                text: modelData
            }
        }

        Lbl {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            tone: "ink"
        }
    }
}
