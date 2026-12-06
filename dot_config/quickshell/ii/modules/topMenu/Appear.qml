import qs.modules.common
import QtQuick

// Brings `target` in after `delay` ms: from transparent and `distance` px below to where its layout put
// it, with the shell's elementMoveFast. The rise moves `shift`, which the target puts in its transform,
// so it never moves the layout. `play()` starts it over; when `reduced` it puts the target at rest at once.
SequentialAnimation {
    id: root

    required property Item target
    property real distance: 8
    property int delay: 0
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
        value: root.distance
    }
    PauseAnimation {
        duration: root.delay
    }
    ParallelAnimation {
        NumberAnimation {
            target: root.target
            property: "opacity"
            to: 1
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
        NumberAnimation {
            target: root.shift
            property: "y"
            to: 0
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
    }
}
