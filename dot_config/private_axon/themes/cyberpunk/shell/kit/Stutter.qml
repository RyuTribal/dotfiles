import QtQuick

// One accent stuttering on [motion 7]: its opacity steps between off and on every 50 ms for 0.35 s,
// linear and hard, then it rests off until it comes fully on at 0.45 s.
SequentialAnimation {
    id: root

    required property Item target

    SequentialAnimation {
        loops: Math.round(Motion.stutterFor / (2 * Motion.stutterStep))
        PropertyAction {
            target: root.target
            property: "opacity"
            value: 0
        }
        PauseAnimation {
            duration: Motion.stutterStep
        }
        PropertyAction {
            target: root.target
            property: "opacity"
            value: 1
        }
        PauseAnimation {
            duration: Motion.stutterStep
        }
    }
    PropertyAction {
        target: root.target
        property: "opacity"
        value: 0
    }
    PauseAnimation {
        duration: Motion.stutterOn - 2 * Motion.stutterStep * Math.round(Motion.stutterFor / (2 * Motion.stutterStep))
    }
    PropertyAction {
        target: root.target
        property: "opacity"
        value: 1
    }
}
