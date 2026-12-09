pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.lib.axon
import qs.lib.shell
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.sidebar_right as Base

// The audio tab (SidebarDialogs board, the audio tab): each stream's volume beside its app's icon and
// under its app and what it plays, the value in large figures; then the mixer app, and the default
// output and input, which a dialog changes. The calls are the base sidebar's MixerTab's.
Item {
    id: root

    property string picking: "" // "sink" or "source" while the device dialog is open, else ""
    property string picked: "" // the row id the dialog has chosen

    AxonTopic {
        id: audio
        name: "audio"
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: 4

            ScrollList {
                objectName: "streams"
                anchors.fill: parent
                rows: audio.data?.streams ?? []

                delegate: Item {
                    id: stream

                    required property var modelData
                    required property int index

                    width: ListView.view.width
                    implicitHeight: row.implicitHeight + 30

                    Rectangle {
                        visible: stream.index > 0
                        width: parent.width
                        height: 1
                        color: Neon.line2
                    }

                    RowLayout {
                        id: row
                        y: 15
                        width: parent.width
                        spacing: 12

                        CutFrame {
                            Layout.preferredWidth: 36
                            Layout.preferredHeight: 36

                            // The app's icon when the icon theme has it, else a sound glyph on the plate
                            // [SidebarDialogs], not the theme's missing-image icon.
                            cut: 6
                            cutTopRight: false
                            cutBottomRight: true
                            borderWidth: 0
                            fill: Neon.void2
                            IconImage {
                                id: icon
                                readonly property string name: Base.SidebarRightScripts.sidebarRight.streamIcon(stream.modelData, name => DesktopEntries.heuristicLookup(name)?.icon ?? null, name => Quickshell.iconPath(name, true) !== "")
                                readonly property bool known: Quickshell.iconPath(name, true) !== ""
                                objectName: "streamIcon"
                                anchors.centerIn: parent
                                implicitSize: 22
                                visible: known
                                source: known ? Quickshell.iconPath(name, "image-missing") : ""
                            }

                            Glyph {
                                objectName: "streamGlyph"
                                anchors.centerIn: parent
                                visible: !icon.known
                                name: "graphic_eq"
                                font.pixelSize: 20
                                color: Neon.ink2
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Lbl {
                                    objectName: "streamApp"
                                    Layout.maximumWidth: 140
                                    text: stream.modelData.app_name
                                }

                                Words {
                                    objectName: "streamMedia"
                                    Layout.fillWidth: true
                                    text: stream.modelData.media_name ?? ""
                                    size: 14
                                    font.weight: Font.Medium
                                    font.letterSpacing: 0
                                }
                            }

                            SegSlider {
                                id: slider
                                Layout.fillWidth: true
                                cellHeight: 10
                                dim: stream.modelData.muted
                                axonValue: stream.modelData.volume_percent / 100
                                onSend: value => Axon.call("audio.set_volume", {
                                        target: "stream",
                                        id: stream.modelData.id,
                                        percent: Math.round(value * 100)
                                    })
                            }
                        }

                        Row {
                            Layout.preferredWidth: 44
                            Layout.alignment: Qt.AlignBottom
                            layoutDirection: Qt.RightToLeft
                            spacing: 2

                            Line {
                                anchors.baseline: figure.baseline
                                text: "%"
                                font.family: Type.mono
                                font.pixelSize: 11
                                color: Neon.ink3
                            }

                            Fig {
                                id: figure
                                big: true
                                text: `${Math.round(slider.value * 100)}`
                            }
                        }
                    }
                }
            }

            Column {
                objectName: "noStreams"
                anchors.centerIn: parent
                visible: (audio.data?.streams ?? []).length === 0
                spacing: 10
                opacity: audio.hasData && !audio.live ? 0.5 : 1

                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "brand_awareness"
                    font.pixelSize: 40
                    color: Neon.ink3
                }

                Lbl {
                    anchors.horizontalCenter: parent.horizontalCenter
                    tone: "ink"
                    size: 10
                    text: audio.hasData ? "No audio source" : "--"
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Neon.line2
        }

        // The mixer app, its name in the mono face after the words: the button's own face, in its font and ink.
        TextButton {
            id: mixerApp
            objectName: "mixerApp"
            Layout.topMargin: 14
            implicitHeight: 34
            implicitWidth: mixerFace.implicitWidth + 2 * padding
            look: ({
                    tone: "quiet"
                })
            Accessible.name: "Volume mixer"
            onClicked: Launch.run(["pavucontrol"])

            Row {
                id: mixerFace
                anchors.centerIn: parent
                spacing: 8

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "tune"
                    font.pixelSize: mixerApp.skin.glyphSize(mixerApp)
                    color: mixerApp.ink
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Volume mixer"
                    font: mixerApp.font
                    color: mixerApp.ink
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "pavucontrol"
                    role: "monospace"
                    font.pixelSize: 12
                    color: Neon.ink3
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 10
            uniformCellSizes: true
            spacing: 8

            DeviceButton {
                objectName: "output"
                deviceKind: "sink"
            }

            DeviceButton {
                objectName: "input"
                deviceKind: "source"
            }
        }
    }

    CyberDialog {
        objectName: "deviceDialog"
        anchors.fill: parent
        show: root.picking !== ""
        fill: false
        title: root.picking === "source" ? "Select input device" : "Select output device"
        onDismiss: root.picking = ""

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: Neon.line
        }

        Repeater {
            model: root.picking === "source" ? audio.data?.sources ?? [] : audio.data?.sinks ?? []

            DialogRow {
                id: device

                required property var modelData

                Layout.fillWidth: true
                active: root.picked === modelData.id
                linked: modelData.default
                onClicked: root.picked = modelData.id

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Glyph {
                        name: device.active ? "radio_button_checked" : "radio_button_unchecked"
                        fill: device.active ? 1 : 0
                        font.pixelSize: 18
                        color: device.active ? Neon.redHi : Neon.ink3
                    }

                    Words {
                        Layout.fillWidth: true
                        text: device.modelData.description
                        size: 14
                        color: device.modelData.default ? Neon.cy : Neon.ink
                    }
                }
            }
        }

        buttons: [
            Item {
                Layout.fillWidth: true
            },
            TextButton {
                look: ({
                        tone: "quiet"
                    })
                text: "Cancel"
                onClicked: root.picking = ""
            },
            TextButton {
                objectName: "deviceOk"
                look: ({
                        tone: "hot"
                    })
                text: "OK"
                needsAxon: true
                onClicked: {
                    if (root.picked !== "")
                        Axon.call("audio.set_default", {
                            kind: root.picking,
                            id: root.picked
                        });
                    root.picking = "";
                }

                Hint {}
            }
        ]
    }

    component DeviceButton: Button {
        id: button

        required property string deviceKind
        readonly property var device: audio.data?.[deviceKind] ?? null

        Layout.fillWidth: true
        implicitHeight: 50
        look: ({
                tone: "quiet"
            })
        focusable: true
        needsAxon: true
        Accessible.name: deviceKind === "source" ? "Choose the input" : "Choose the output"
        onClicked: {
            root.picked = (audio.data?.[deviceKind === "sink" ? "sinks" : "sources"] ?? []).find(row => row.default)?.id ?? "";
            root.picking = deviceKind;
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 10
            spacing: 10

            Glyph {
                name: button.deviceKind === "source" ? "mic_external_on" : "media_output"
                font.pixelSize: 19
                color: button.skin.ink(button)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5

                Lbl {
                    text: button.deviceKind === "source" ? "Input" : "Output"
                }

                Words {
                    Layout.fillWidth: true
                    text: button.device?.description ?? "Unknown"
                    size: 13
                    font.weight: Font.Medium
                    font.letterSpacing: 0
                    color: Neon.ink
                }
            }

            Glyph {
                name: "chevron_right"
                font.pixelSize: 16
                color: Neon.ink3
            }
        }

        Hint {
            tip: button.Accessible.name
        }
    }
}
