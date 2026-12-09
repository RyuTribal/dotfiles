pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lib.shell

// What hangs under the rail while a readout is hovered (Rail board .teth, .hc and .tip): a 1 px tether
// from the rail's bottom edge down to `content`, centred under `target` and kept on the screen. A card
// slides down and fades in [motion 4] with its `accent` stuttering on [7] and leaves fast [9]; a tip
// waits 0.1 s, fades in over 0.1 s and out over 0.05 s [12]. Like lib/ui's Tooltip it shows only while
// no popup is open and is an iris:tooltip window on the overlay layer, so one shows at a time and none
// covers a popup. The content is the hanger's own child and outlives the window, made on each show.
Loader {
    id: root

    required property Item target
    property bool wanted: false
    property var screen: null
    property real edge: 40 // the rail's bottom edge in its window
    property bool tip: false
    property bool hot: false
    property Item accent: null
    property real gap: 8 // the tether's length
    default property Item content: null

    readonly property bool open: wanted && Popups.current === ""
    property bool alive: false
    readonly property var hanging: item // the window, untyped: Loader.item is a QObject to the linter

    onOpenChanged: {
        if (open && !alive)
            delay.restart();
        else if (open)
            hanging.reenter();
        else if (hanging)
            hanging.leave();
        else
            delay.stop();
    }
    active: alive
    visible: false

    Timer {
        id: delay
        interval: root.tip ? Motion.tipDelay : 0
        onTriggered: root.alive = root.open
    }

    sourceComponent: ShellWindow {
        id: window

        readonly property point at: root.target.mapToItem(null, root.target.width / 2, 0)
        readonly property real screenWidth: root.target.Window.width
        readonly property real left: Math.max(0, Math.min(Math.round(at.x - width / 2), screenWidth - width))

        function leave() {
            enter.stop();
            exit.start();
        }

        function reenter() {
            exit.stop();
            enter.start();
        }

        slot: "tooltip"
        layer: WlrLayer.Overlay
        anchors.top: true
        anchors.left: true
        exclusionMode: ExclusionMode.Ignore
        margins.left: left // qmllint disable missing-property
        margins.top: root.edge // qmllint disable missing-property
        implicitWidth: Math.max(1, root.content?.width ?? 1)
        implicitHeight: root.gap + (root.content?.height ?? 0) + (root.tip ? 0 : Motion.panelTravel)

        Binding {
            target: window
            property: "screen"
            value: root.screen
            when: root.screen !== null
        }

        Component.onCompleted: {
            if (root.content !== null) {
                root.content.parent = slide;
                root.content.y = root.gap;
            }
            enter.start();
        }

        ParallelAnimation {
            id: enter
            NumberAnimation {
                target: shift
                property: "y"
                from: root.tip ? 0 : -Motion.panelTravel
                to: 0
                duration: root.tip ? 0 : Motion.panelIn
                easing.type: Motion.panelEasing
            }
            NumberAnimation {
                target: slide
                property: "opacity"
                from: 0
                to: 1
                duration: root.tip ? Motion.tipIn : Motion.panelIn
                easing.type: root.tip ? Easing.Linear : Motion.panelFadeEasing
            }
            Stutter {
                target: root.accent ?? slide
            }
        }

        ParallelAnimation {
            id: exit
            NumberAnimation {
                target: shift
                property: "y"
                to: root.tip ? 0 : -Motion.panelTravel
                duration: root.tip ? 0 : Motion.close
                easing.type: Motion.closeEasing
            }
            NumberAnimation {
                target: slide
                property: "opacity"
                to: 0
                duration: root.tip ? Motion.tipOut : Motion.close
            }
            onFinished: {
                if (root.open)
                    enter.start();
                else
                    root.alive = false;
            }
        }

        Item {
            id: slide
            anchors.fill: parent
            opacity: 0
            transform: Translate {
                id: shift
            }

            Rectangle {
                objectName: "tether"
                x: Math.round(window.at.x - window.left)
                width: 1
                height: root.gap
                color: root.hot ? Neon.redHi : Neon.red
            }
        }
    }
}
