import QtQuick

// Text in a compromised state (cyber.css .glitch and the Rail board's .gl): split into cyan and red a
// couple of pixels apart, with one band of it displaced onto a hot red plate. It is the one place the
// theme glitches, kept for errors and compromise [motion 19-21, 25]. It flickers on in hard steps when
// it appears [17] and then holds still, a frozen frame.
Item {
    id: root

    property string text
    property alias font: base.font
    property color colour: Neon.redHi

    implicitWidth: base.implicitWidth
    implicitHeight: base.implicitHeight

    Line {
        x: -2
        text: root.text
        font: base.font
        color: Neon.cy
        opacity: 0.7
    }

    Line {
        id: base
        text: root.text
        color: root.colour
    }

    Item {
        objectName: "glitchSlice"
        y: Math.round(root.height * 0.3)
        width: root.width
        height: Math.round(root.height * 0.32)
        clip: true

        Rectangle {
            x: 4
            width: parent.width
            height: parent.height
            color: Neon.redHi
        }

        Line {
            x: 4
            y: -parent.y
            text: root.text
            font: base.font
            color: Neon.void0
        }
    }

    SequentialAnimation {
        running: true
        PropertyAction {
            target: root
            property: "opacity"
            value: 0
        }
        PauseAnimation {
            duration: Motion.flicker
        }
        PropertyAction {
            target: root
            property: "opacity"
            value: 1
        }
        PauseAnimation {
            duration: Motion.flicker
        }
        PropertyAction {
            target: root
            property: "opacity"
            value: 0.2
        }
        PauseAnimation {
            duration: Motion.flicker
        }
        PropertyAction {
            target: root
            property: "opacity"
            value: 1
        }
    }
}
