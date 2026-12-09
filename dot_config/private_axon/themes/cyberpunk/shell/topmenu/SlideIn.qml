import QtQuick
import qs.themes.cyberpunk.shell.kit

// Brings `target` in after `delay` ms: from transparent and `travel` px below to where its layout put it,
// the slide Quintic EaseOut over `duration`, the fade linear over `fade` [motion 4, 5]. The slide moves
// `shift`, which the target puts in its transform, so it never moves the layout. `play()` starts it over;
// when `reduced` it puts the target at rest at once.
SequentialAnimation {
    id: root

    required property Item target
    property int delay: 0
    property int duration: Motion.panelIn
    property int fade: Motion.panelIn
    property real travel: Motion.panelTravel
    property bool reduced: false
    readonly property Translate shift: Translate {}

    function play() {
        if (!reduced) {
            restart();
            return;
        }
        stop();
        target.opacity = 1;
        shift.y = 0;
    }

    PropertyAction {
        target: root.target
        property: "opacity"
        value: 0
    }
    PropertyAction {
        target: root.shift
        property: "y"
        value: root.travel
    }
    PauseAnimation {
        duration: root.delay
    }
    ParallelAnimation {
        NumberAnimation {
            objectName: "fade"
            target: root.target
            property: "opacity"
            to: 1
            duration: root.fade
        }
        NumberAnimation {
            objectName: "slide"
            target: root.shift
            property: "y"
            to: 0
            duration: root.duration
            easing.type: Motion.panelEasing
        }
    }
}
