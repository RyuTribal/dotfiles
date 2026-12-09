pragma ComponentBehavior: Bound

import QtQuick

// Four corner pieces round an item (cyber.css .brk): each an L of 1 px arms `arm` long. They grow from a
// vertical line as `shown` turns on and collapse to a flat line as it turns off [motion 13]; with
// `strobe` they flicker a few times once grown, as a notification's do.
Item {
    id: root

    property color colour: Neon.red
    property real arm: 10
    property bool shown: true
    property bool strobe: false

    opacity: 0
    scale: 1

    states: State {
        name: "shown"
        when: root.shown
        PropertyChanges {
            root.opacity: 1
        }
    }

    transitions: [
        Transition {
            to: "shown"
            SequentialAnimation {
                ParallelAnimation {
                    NumberAnimation {
                        target: grow
                        property: "xScale"
                        from: 0
                        to: 1
                        duration: Motion.bracketGrow
                        easing.type: Motion.bracketEasing
                    }
                    NumberAnimation {
                        target: grow
                        property: "yScale"
                        from: 2
                        to: 1
                        duration: Motion.bracketGrow
                        easing.type: Motion.bracketEasing
                    }
                    NumberAnimation {
                        target: root
                        property: "opacity"
                        duration: Motion.bracketGrow
                    }
                }
                SequentialAnimation {
                    loops: root.strobe ? Motion.bracketStrobes : 1
                    PropertyAction {
                        target: root
                        property: "opacity"
                        value: root.strobe ? 0.35 : 1
                    }
                    PauseAnimation {
                        duration: root.strobe ? Motion.bracketStrobe / 2 : 0
                    }
                    PropertyAction {
                        target: root
                        property: "opacity"
                        value: 1
                    }
                    PauseAnimation {
                        duration: root.strobe ? Motion.bracketStrobe / 2 : 0
                    }
                }
            }
        },
        Transition {
            from: "shown"
            ParallelAnimation {
                NumberAnimation {
                    target: grow
                    property: "xScale"
                    to: 2
                    duration: Motion.bracketCollapse
                    easing.type: Motion.bracketEasing
                }
                NumberAnimation {
                    target: grow
                    property: "yScale"
                    to: 0
                    duration: Motion.bracketCollapse
                    easing.type: Motion.bracketEasing
                }
                NumberAnimation {
                    target: root
                    property: "opacity"
                    duration: Motion.bracketCollapse
                }
            }
        }
    ]

    transform: Scale {
        id: grow
        origin.x: root.width / 2
        origin.y: root.height / 2
    }

    component Arm: Rectangle {
        color: root.colour
    }

    Arm {
        x: 0
        y: 0
        width: root.arm
        height: 1
    }
    Arm {
        x: 0
        y: 0
        width: 1
        height: root.arm
    }
    Arm {
        x: root.width - root.arm
        y: 0
        width: root.arm
        height: 1
    }
    Arm {
        x: root.width - 1
        y: 0
        width: 1
        height: root.arm
    }
    Arm {
        x: 0
        y: root.height - 1
        width: root.arm
        height: 1
    }
    Arm {
        x: 0
        y: root.height - root.arm
        width: 1
        height: root.arm
    }
    Arm {
        x: root.width - root.arm
        y: root.height - 1
        width: root.arm
        height: 1
    }
    Arm {
        x: root.width - 1
        y: root.height - root.arm
        width: 1
        height: root.arm
    }
}
