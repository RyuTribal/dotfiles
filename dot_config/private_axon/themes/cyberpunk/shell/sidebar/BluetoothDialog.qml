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

// Bluetooth devices, drawn as the Wi-Fi dialog of the SidebarDialogs board is: the adapter's state and how
// many devices it lists with the sweep while it discovers, the last failed pair or connect on the danger
// plate, axon's rows in its order (a connected one cyan), each unfolding to connect or forget, the
// pairing prompt on the device BlueZ asks about, and the Bluetooth app. While it is open the sidebar
// holds bluetooth.discovery, so axon scans. The logic and every call are the base sidebar's
// BluetoothDialog's.
CyberDialog {
    id: root

    fill: false

    readonly property var adapter: Base.SidebarRightScripts.sidebarRight.bluetoothState(bluetooth.status, bluetooth.errorCode, bluetooth.data)

    title: "Bluetooth devices"

    AxonTopic {
        id: bluetooth
        name: "bluetooth"
    }

    header: [
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Lbl {
                objectName: "scanLine"
                tone: "ink"
                text: Sidebar.bluetoothScanLine(root.adapter)
            }

            ScanTrack {
                objectName: "discovering"
                Layout.fillWidth: true
                visible: root.adapter.discovering
            }
        },
        ErrorLine {
            objectName: "lastError"
            Layout.fillWidth: true
            text: Base.SidebarRightScripts.sidebarRight.bluetoothErrorLine(bluetooth.data?.last_error, root.adapter.devices)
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
        objectName: "devices"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: list.contentHeight
        rows: root.adapter.devices

        delegate: DialogRow {
            id: row

            required property var modelData
            property bool unfolded: false
            // BlueZ's request for this device, or null. The field and its buttons act only while it is
            // there, so a typed PIN never answers for another device.
            readonly property var pairing: root.adapter.pairing?.device_id === modelData.id ? root.adapter.pairing : null
            readonly property bool prompting: pairing !== null
            readonly property bool displays: pairing?.kind === "display_passkey" || pairing?.kind === "display_pin"
            readonly property bool valueValid: Base.SidebarRightScripts.sidebarRight.pairingValueValid(pairing?.kind ?? "", value.text)

            function reply(accept) {
                if (pairing === null) {
                    console.warn(`BluetoothDialog: pairing reply for ${modelData.id} not sent: its prompt is not open`);
                    return;
                }
                const args = Base.SidebarRightScripts.sidebarRight.pairingReply(pairing, accept, value.text);
                if (args !== null)
                    Axon.call("bluetooth.pair_reply", args);
                value.text = "";
            }

            width: ListView.view.width
            linked: modelData.connected
            open: unfolded || prompting
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: unfolded = !unfolded
            // The prompt opened or closed: what was typed goes, with the focus.
            onPromptingChanged: {
                value.text = "";
                value.focus = false;
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Glyph {
                    Layout.preferredWidth: 22
                    name: Base.SidebarRightScripts.sidebarRight.deviceIcon(row.modelData.icon)
                    fill: row.modelData.connected ? 1 : 0
                    font.pixelSize: 20
                    color: row.modelData.connected ? Neon.cy : Neon.ink2
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Words {
                        Layout.fillWidth: true
                        text: row.modelData.name || "Unknown device"
                        size: 15
                        font.letterSpacing: Type.tracking(0.01, 15)
                        color: row.modelData.connected ? Neon.cy : Neon.ink
                    }

                    Line {
                        objectName: "status"
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: Sidebar.deviceLine(row.modelData)
                        font.family: Type.mono
                        font.pixelSize: 11
                        color: row.modelData.connected ? Neon.cyMid : Neon.ink3
                    }
                }

                Glyph {
                    name: "keyboard_arrow_down"
                    rotation: row.unfolded ? 180 : 0
                    font.pixelSize: 18
                    color: Neon.ink3
                }
            }

            RowLayout {
                Layout.fillWidth: true
                visible: row.unfolded
                spacing: 8

                Item {
                    Layout.fillWidth: true
                }

                // axon answers conflict while it pairs, connects or disconnects the device.
                TextButton {
                    objectName: "forget"
                    visible: row.modelData.paired
                    enabled: row.modelData.busy === null
                    needsAxon: true
                    variant: "danger"
                    text: "Forget"
                    onClicked: Axon.call("bluetooth.forget", {
                        device: row.modelData.id
                    })

                    Hint {}
                }

                TextButton {
                    objectName: "connect"
                    enabled: row.modelData.busy === null
                    needsAxon: true
                    look: ({
                            tone: row.modelData.connected ? "quiet" : "hot"
                        })
                    text: row.modelData.connected ? "Disconnect" : "Connect"
                    onClicked: {
                        if (row.modelData.connected)
                            Axon.call("bluetooth.disconnect", {
                                device: row.modelData.id
                            });
                        else
                            Axon.call("bluetooth.connect", {
                                device: row.modelData.id
                            });
                    }

                    Hint {}
                }
            }

            ColumnLayout {
                objectName: "pairingPrompt"
                Layout.fillWidth: true
                visible: row.pairing !== null
                spacing: 10

                Lbl {
                    text: "PAIRING"
                }

                Words {
                    objectName: "pairingText"
                    Layout.fillWidth: true
                    text: Base.SidebarRightScripts.sidebarRight.pairingText(row.pairing)
                    size: 14
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    color: Neon.ink2
                }

                Field {
                    id: value
                    objectName: "pairingValue"
                    Layout.fillWidth: true
                    visible: row.pairing?.kind === "request_pin" || row.pairing?.kind === "request_passkey"
                    placeholderText: row.pairing?.kind === "request_pin" ? "PIN" : "Passkey"
                    hint: "Enter to accept"
                    onAccepted: row.reply(true)
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Item {
                        Layout.fillWidth: true
                    }

                    TextButton {
                        objectName: "reject"
                        needsAxon: true
                        look: ({
                                tone: "quiet"
                            })
                        text: row.displays ? "Cancel" : "Reject"
                        onClicked: row.reply(false)

                        Hint {}
                    }

                    TextButton {
                        objectName: "accept"
                        enabled: row.valueValid
                        needsAxon: true
                        look: ({
                                tone: "hot"
                            })
                        text: row.displays ? "Done" : "Accept"
                        onClicked: row.reply(true)

                        Hint {}
                    }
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
                Launch.run(Config.options.apps.bluetooth);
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
                    text: Sidebar.appName(Config.options.apps.bluetooth)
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
