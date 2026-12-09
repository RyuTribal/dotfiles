import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import "sidebar.js" as Sidebar

// The volume and brightness sliders (Sidebar board .sliders): an icon, a label naming the device over a
// segmented slider, the value in large figures, and the way to the mixer. The volume is the default
// sink's, its icon mutes it; the brightness is the focused output's and shows only while that output has
// a brightness row. Their calls are the base sidebar's.
ColumnLayout {
    id: root

    readonly property var sink: audio.data?.sink ?? null
    readonly property var output: brightness.data?.outputs.find(row => row.id === hypr.data?.focused_monitor) ?? null
    readonly property bool muted: sink?.muted ?? false

    signal mixerWanted

    spacing: 14

    AxonTopic {
        id: audio
        name: "audio"
    }

    AxonTopic {
        id: brightness
        name: "brightness"
    }

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    RowLayout {
        objectName: "volume"
        Layout.fillWidth: true
        spacing: 12

        GlyphButton {
            id: mute
            objectName: "mute"
            Layout.alignment: Qt.AlignBottom
            Layout.preferredWidth: 24
            Layout.preferredHeight: 24
            look: ({
                    tone: "bare"
                })
            symbol: DomainScripts.audio.materialSymbol(audio.status === "ok" && audio.data?.ready === true && root.sink !== null, audio.status === "stale" && audio.errorCode === "source_down", root.muted, (root.sink?.volume_percent ?? 0) / 100)
            symbolSize: 20
            toggled: root.muted
            needsAxon: true
            enabled: root.sink !== null
            Accessible.name: root.muted ? "Unmute" : "Mute"
            onClicked: Axon.call("audio.toggle_mute", {
                target: "sink"
            })

            Hint {
                tip: mute.Accessible.name
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 7

            Lbl {
                objectName: "volumeLabel"
                Layout.fillWidth: true
                text: root.sink ? `VOL · ${Sidebar.deviceShort(root.sink.description)}` : "VOL"
            }

            SegSlider {
                id: volume
                objectName: "volumeSlider"
                Layout.fillWidth: true
                enabled: Axon.up && root.sink !== null
                dim: root.muted
                axonValue: (root.sink?.volume_percent ?? 0) / 100
                onSend: value => Axon.call("audio.set_volume", {
                        target: "sink",
                        percent: Math.round(value * 100)
                    })
            }
        }

        Percent {
            objectName: "volumeValue"
            Layout.alignment: Qt.AlignBottom
            known: root.sink !== null
            value: volume.value
            dim: root.muted
        }

        GlyphButton {
            objectName: "toMixer"
            Layout.alignment: Qt.AlignBottom
            Layout.preferredWidth: 36
            Layout.preferredHeight: 36
            symbol: "chevron_right"
            symbolSize: 20
            Accessible.name: "Volume mixer"
            onClicked: root.mixerWanted()

            Hint {
                tip: "Volume mixer"
            }
        }
    }

    RowLayout {
        objectName: "brightness"
        Layout.fillWidth: true
        visible: root.output !== null
        spacing: 12

        Glyph {
            Layout.alignment: Qt.AlignBottom
            Layout.preferredWidth: 24
            Layout.bottomMargin: 2
            horizontalAlignment: Text.AlignHCenter
            name: "light_mode"
            font.pixelSize: 20
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 7

            Lbl {
                Layout.fillWidth: true
                text: `BRT · ${root.output?.id ?? ""}`
            }

            SegSlider {
                id: light
                objectName: "brightnessSlider"
                Layout.fillWidth: true
                enabled: Axon.up && (root.output?.ready ?? false)
                axonValue: (root.output?.percent ?? 0) / 100
                onSend: value => Axon.call("brightness.set", {
                        output: root.output.id,
                        percent: DomainScripts.brightness.percentFor(value)
                    })
            }
        }

        Percent {
            Layout.alignment: Qt.AlignBottom
            known: root.output !== null
            value: light.value
        }

        Item {
            Layout.preferredWidth: 36
        }
    }

    // The value as the board sets it: large figures and a small "%", right-aligned in 44 px; "--" while
    // there is nothing to show.
    component Percent: Row {
        id: percent

        property bool known: true
        property real value: 0
        property bool dim: false

        Layout.preferredWidth: 44
        Layout.bottomMargin: 2
        layoutDirection: Qt.RightToLeft
        spacing: 2

        Line {
            anchors.baseline: figure.baseline
            text: "%"
            visible: percent.known
            font.family: Type.mono
            font.pixelSize: 11
            color: Neon.ink3
        }

        Fig {
            id: figure
            objectName: "figure"
            big: true
            text: percent.known ? `${Math.round(percent.value * 100)}` : "--"
            color: percent.dim ? Neon.ink3 : Neon.ink
        }
    }
}
