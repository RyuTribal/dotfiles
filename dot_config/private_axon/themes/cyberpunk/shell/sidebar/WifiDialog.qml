pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.sidebar_right as Base
import "sidebar.js" as Sidebar

// Joining a Wi-Fi network (SidebarDialogs board, the Wi-Fi dialog): how many networks axon sees and the
// sweep while it scans, the last failed join on the danger plate, axon's rows in its order (the joined
// one cyan and CONNECTED, the one being joined LINKING, a lock or OPEN on the others), a password field on
// the row NetworkManager asks a password for, the portal button, and the network app. The logic and every
// call are the base sidebar's WifiDialog's.
CyberDialog {
    id: root

    fill: false

    readonly property var prompt: Base.SidebarRightScripts.sidebarRight.wifiPrompt(network.data, network.source !== "persisted")
    readonly property var rows: network.data?.access_points ?? []

    title: "Connect to Wi-Fi"

    AxonTopic {
        id: network
        name: "network"
    }

    header: [
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Lbl {
                objectName: "scanLine"
                tone: "ink"
                text: `${(network.data?.wifi.scanning ?? false) ? "SCANNING · " : ""}${root.rows.length} FOUND`
            }

            ScanTrack {
                objectName: "scanning"
                Layout.fillWidth: true
                visible: network.data?.wifi.scanning ?? false
            }
        },
        ErrorLine {
            objectName: "lastError"
            Layout.fillWidth: true
            text: Base.SidebarRightScripts.sidebarRight.wifiErrorLine(network.data?.wifi.last_error)
        }
    ]

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Neon.line
    }

    // As tall as its rows, so the card fits them [SidebarDialogs], and shorter with a scroll when the
    // sidebar is not tall enough.
    ScrollList {
        id: list
        objectName: "networks"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: list.contentHeight
        rows: root.rows

        delegate: DialogRow {
            id: row

            required property var modelData
            // NetworkManager asks for this row's password. The field and its buttons act only then, so a
            // typed password never goes to another network.
            readonly property bool prompting: root.prompt.passwordApId !== "" && root.prompt.passwordApId === modelData.id
            readonly property string word: Sidebar.wifiRowWord(modelData, root.prompt.connectingApId)

            function resetPrompt() {
                password.text = "";
                password.focus = false;
            }

            // An action from a prompt that is not open here is a mistake: refused loudly, never sent.
            function promptOpen(action) {
                if (prompting)
                    return true;
                console.warn(`WifiDialog: ${action} for ${modelData.id} not sent: its prompt is not open`);
                return false;
            }

            function submit() {
                if (!promptOpen("password"))
                    return;
                const answer = Base.SidebarRightScripts.sidebarRight.wifiSubmit(root.prompt, modelData, password.text);
                if (answer !== null)
                    Axon.call("network.submit_secret", answer);
                else
                    Axon.call("network.connect", Base.SidebarRightScripts.sidebarRight.wifiJoin(modelData, password.text));
            }

            width: ListView.view.width
            active: prompting || modelData.active
            linked: modelData.active
            open: prompting
            onClicked: {
                const args = Base.SidebarRightScripts.sidebarRight.wifiConnect(modelData);
                if (args !== null)
                    Axon.call("network.connect", args);
            }
            onPromptingChanged: resetPrompt()

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Glyph {
                    Layout.preferredWidth: 22
                    name: Base.SidebarRightScripts.sidebarRight.wifiIcon(row.modelData.strength)
                    fill: 1
                    font.pixelSize: 20
                    color: row.modelData.active ? Neon.cy : Neon.ink2
                }

                Words {
                    objectName: "ssid"
                    Layout.fillWidth: true
                    text: row.modelData.ssid
                    size: 15
                    font.letterSpacing: Type.tracking(0.01, 15)
                    color: row.modelData.active ? Neon.cy : Neon.ink
                }

                Line {
                    objectName: "word"
                    visible: text !== ""
                    text: row.word
                    font.family: Type.mono
                    font.pixelSize: 11
                    color: row.modelData.active ? Neon.cy : Neon.ink3
                }

                Glyph {
                    objectName: "state"
                    visible: row.modelData.secure || row.modelData.active
                    name: row.modelData.active ? "check" : root.prompt.connectingApId === row.modelData.id ? "settings_ethernet" : "lock"
                    font.pixelSize: 17
                    color: row.modelData.active ? Neon.cy : Neon.ink3
                }
            }

            ColumnLayout {
                objectName: "passwordPrompt"
                Layout.fillWidth: true
                visible: row.prompting
                spacing: 12

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Lbl {
                        text: `PASSWORD · ${row.modelData.security ?? ""}`
                    }

                    Field {
                        id: password
                        objectName: "password"
                        Layout.fillWidth: true
                        placeholderText: "Password"
                        hint: "Enter to connect"
                        onAccepted: row.submit()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item {
                        Layout.fillWidth: true
                    }

                    TextButton {
                        objectName: "cancel"
                        look: ({
                                tone: "quiet"
                            })
                        text: "Cancel"
                        needsAxon: true
                        onClicked: {
                            const args = row.promptOpen("cancel") ? Base.SidebarRightScripts.sidebarRight.wifiCancel(root.prompt, row.modelData.id) : null;
                            if (args !== null)
                                Axon.call("network.cancel_secret", args);
                        }

                        Hint {}
                    }

                    TextButton {
                        objectName: "connect"
                        look: ({
                                tone: "hot"
                            })
                        text: "Connect"
                        needsAxon: true
                        onClicked: row.submit()

                        Hint {}
                    }
                }
            }

            TextButton {
                objectName: "portal"
                Layout.fillWidth: true
                visible: row.modelData.active && network.data?.connectivity === "portal"
                look: ({
                        tone: "frameHot"
                    })
                horizontalAlignment: Text.AlignHCenter
                symbol: "open_in_new"
                text: "Open network portal"
                onClicked: {
                    Launch.run(["xdg-open", network.data.portal_url]);
                    Popups.close("sidebar_right");
                }
            }
        }
    }

    buttons: [
        // Details, and the app it starts in the mono face: the button's own face, in its font and ink.
        TextButton {
            id: details
            objectName: "details"
            look: ({
                    tone: "quiet"
                })
            implicitWidth: detailsFace.implicitWidth + 2 * padding
            Accessible.name: "Details"
            onClicked: {
                Launch.run(Base.SidebarRightScripts.sidebarRight.networkApp(network.data, Config.options.apps));
                Popups.close("sidebar_right");
            }

            Row {
                id: detailsFace
                anchors.centerIn: parent
                spacing: 6

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Details"
                    font: details.font
                    color: details.ink
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Sidebar.appName(Base.SidebarRightScripts.sidebarRight.networkApp(network.data, Config.options.apps))
                    role: "monospace"
                    font.pixelSize: 12
                    color: Neon.ink3
                }
            }
        },
        Item {
            Layout.fillWidth: true
        },
        TextButton {
            objectName: "done"
            look: ({
                    tone: "frameHot"
                })
            text: "Done"
            onClicked: root.dismiss()
        }
    ]
}
