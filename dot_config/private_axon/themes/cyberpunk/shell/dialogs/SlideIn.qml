import QtQuick
import qs.themes.cyberpunk.shell.kit

// A toast that comes in as a panel does [motion 4]: it slides down Motion.panelTravel with Quintic
// EaseOut and fades in, both over 0.4 s, when it is made. The window it sits in is dropped on close, so
// the close is the window going.
Toast {
    id: root

    property real travel: Motion.panelTravel

    opacity: 0
    transform: Translate {
        id: shift
        y: -root.travel
    }

    Component.onCompleted: entrance.start()

    ParallelAnimation {
        id: entrance

        NumberAnimation {
            target: shift
            property: "y"
            to: 0
            duration: Motion.panelIn
            easing.type: Motion.panelEasing
        }
        NumberAnimation {
            target: root
            property: "opacity"
            to: 1
            duration: Motion.panelIn
            easing.type: Motion.panelFadeEasing
        }
    }
}
