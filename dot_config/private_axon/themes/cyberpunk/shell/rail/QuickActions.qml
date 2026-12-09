import QtQuick
import Quickshell
import qs.lib.axon
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import "rail.js" as Rail

// The left zone's quick actions (Main board .icons): the region screenshot, the microphone's mute and
// the power mode, each with its tip.
Row {
    id: root

    property var screen: null
    readonly property bool micMuted: audio.data?.source?.muted === true
    readonly property string mode: powerMode.data?.mode ?? ""

    spacing: 10

    AxonTopic {
        id: audio
        name: "audio"
    }

    AxonTopic {
        id: powerMode
        name: "power.mode"
    }

    IconButton {
        objectName: "snipButton"
        screen: root.screen
        name: "screenshot_region"
        tipLabel: "Snip"
        tipValue: "region"
        onClicked: Launch.run(["qs", "-p", Quickshell.shellPath("screenshot.qml")])
    }

    IconButton {
        objectName: "micButton"
        screen: root.screen
        name: root.micMuted ? "mic_off" : "mic"
        glyphColour: root.micMuted ? Neon.redHi : Neon.ink2
        tipLabel: "Mic"
        tipValue: !Axon.up ? "axon down" : root.micMuted ? "muted" : "live"
        onClicked: {
            if (Axon.up)
                Axon.call("audio.toggle_mute", {
                    target: "source"
                });
        }
    }

    IconButton {
        objectName: "modeButton"
        visible: powerMode.hasData
        screen: root.screen
        name: Rail.modeGlyph(root.mode)
        tipLabel: "Mode"
        tipValue: root.mode
        onClicked: Axon.call("power.set_mode", {
            mode: DomainScripts.power.nextMode(root.mode)
        })
    }
}
