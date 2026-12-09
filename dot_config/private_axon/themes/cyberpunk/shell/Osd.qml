// The cyberpunk override of the osd slot (OsdMedia board): the volume or brightness readout in the
// bottom-right corner, where the game keeps its ammo counter. When it shows is the base OSD's rule: axon
// moves `osd_at` on each change, the readout holds for osd.timeout (OsdDeadline), the later change wins
// and the pointer entering it hides it. It slides up and fades in, its meter stutters on, and it closes
// fast. It never takes focus.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lib.axon
import qs.lib.shell
import qs.lib.ui
import qs.surfaces.osd
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.osd
import qs.lib.domain

Scope {
    id: root

    property var wallClock: Date.now
    readonly property alias volumeOsd: volumeDeadline
    readonly property alias brightnessOsd: brightnessDeadline
    readonly property QtObject window: loader.item

    readonly property string showing: {
        if (volumeDeadline.visible && volumeDeadline.osdAt >= brightnessDeadline.osdAt)
            return "volume";
        if (brightnessDeadline.visible && brightnessDeadline.osdAt > volumeDeadline.osdAt)
            return "brightness";
        return "";
    }
    // What the window draws: the last kind shown, kept while it closes.
    property string kind: "volume"
    readonly property string message: DomainScripts.audio.protectionText(volumeDeadline.reason)

    readonly property bool volumePresent: audio.hasData && audio.data.ready === true && audio.data.sink !== null
    readonly property real volume: volumePresent ? audio.data.sink.volume_percent / 100 : 0
    readonly property bool muted: volumePresent && audio.data.sink.muted
    readonly property string sinkName: volumePresent ? audio.data.sink.description : ""

    readonly property bool brightnessNotPresent: brightness.status === "unconfigured" && brightness.errorReason === "not_present"
    readonly property var focusedRow: brightnessNotPresent ? null : brightness.data?.outputs.find(row => row.id === hypr.data?.focused_monitor) ?? null
    readonly property double brightnessOsdAt: focusedRow ? DomainScripts.brightness.rowState(focusedRow).osdAt : 0
    property var brightnessKept: ({})
    readonly property var brightnessValue: focusedRow ? brightnessKept[focusedRow.id] : undefined

    readonly property var focusedScreen: Quickshell.screens.find(screen => screen.name === hypr.data?.focused_monitor) ?? Quickshell.screens[0]

    function hide() {
        if (showing === "volume")
            volumeDeadline.hide();
        else if (showing === "brightness")
            brightnessDeadline.hide();
    }

    function keepBrightness() {
        const kept = Object.assign({}, brightnessKept);
        for (const row of brightness.data.outputs) {
            const state = DomainScripts.brightness.rowState(row);
            if (state.ready)
                kept[row.id] = state.brightness;
        }
        brightnessKept = kept;
    }

    onBrightnessOsdAtChanged: brightnessDeadline.follow(brightnessOsdAt, null)
    onShowingChanged: {
        if (showing !== "")
            kind = showing;
        else
            closing.restart();
    }

    AxonTopic {
        id: audio
        name: "audio"
        onSnapshot: volumeDeadline.follow(audio.data.osd_at ?? 0, audio.data.protection.last_trigger)
    }

    AxonTopic {
        id: brightness
        name: "brightness"
        onSnapshot: root.keepBrightness()
    }

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    OsdDeadline {
        id: volumeDeadline
        wallClock: root.wallClock
    }

    OsdDeadline {
        id: brightnessDeadline
        wallClock: root.wallClock
    }

    // Keeps the window while the readout plays its close.
    Timer {
        id: closing
        interval: Motion.close
    }

    Loader {
        id: loader
        active: root.showing !== "" || closing.running

        sourceComponent: ShellWindow {
            id: window

            readonly property bool isVolume: root.kind === "volume"
            readonly property real value: isVolume ? root.volume : (root.brightnessValue ?? 0)
            readonly property bool present: isVolume ? root.volumePresent : root.brightnessValue !== undefined
            readonly property alias card: readout

            slot: "osd"
            screen: root.focusedScreen
            layer: WlrLayer.Overlay
            anchors.bottom: true
            anchors.right: true
            // The card rests 28 px off the corner (OsdMedia board .osd); the window reaches the travel
            // further down, where the card rises from.
            margins.bottom: 28 - Motion.panelTravel // qmllint disable missing-property
            margins.right: 28 // qmllint disable missing-property
            exclusiveZone: 0
            implicitWidth: readout.width
            implicitHeight: readout.height + Motion.panelTravel
            mask: Region {
                item: readout
            }

            // The base surface's value cell, run unseen: the value or `--`, dimmed with its age while the
            // topic is not live, and its warning or error glyph.
            ValueSlot {
                id: slot
                objectName: "value"
                visible: false
                topic: window.isVolume ? audio : brightness
                present: window.present
                text: `${Math.round(window.value * 100)}`
            }

            OsdCard {
                id: readout

                kind: window.isVolume ? (root.message !== "" ? "danger" : root.muted ? "muted" : "volume") : "brightness"
                device: window.isVolume ? root.sinkName : (root.focusedRow?.id ?? "")
                value: window.present ? window.value : 0
                number: slot.shown
                stale: slot.dimmed
                age: slot.age
                glyph: slot.glyph
                message: root.message
                up: root.showing !== ""
                onEntered: root.hide()
            }
        }
    }
}
