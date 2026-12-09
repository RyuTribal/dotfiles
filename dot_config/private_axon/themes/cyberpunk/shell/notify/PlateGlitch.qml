// A critical summary on its red plate (Notifications board .sum): void text that stays readable, with one
// band of it, from 52 % to 74 % of its height, displaced 4 px onto the plate's red with a cyan ghost 2 px
// behind. The kit's Glitch draws its cyan split over the whole line, which on a red plate drowns the
// words; the board keeps the split to the band. It flickers on in hard steps [motion 17] and then holds.
import QtQuick
import qs.themes.cyberpunk.shell.kit

Item {
    id: root

    property string text
    property alias font: base.font

    implicitWidth: base.implicitWidth + 4
    implicitHeight: base.implicitHeight

    Text {
        id: base
        width: root.width - 4
        text: root.text
        elide: Text.ElideRight
        color: Neon.void0
    }

    Item {
        objectName: "glitchSlice"
        y: Math.round(root.height * 0.52)
        width: root.width
        height: Math.round(root.height * 0.22)
        clip: true

        Rectangle {
            x: 4
            width: base.width
            height: parent.height
            color: Neon.redHi
        }

        Text {
            x: 2
            y: -parent.y
            width: base.width
            text: root.text
            elide: Text.ElideRight
            font: base.font
            color: Neon.cy
        }

        Text {
            x: 4
            y: -parent.y
            width: base.width
            text: root.text
            elide: Text.ElideRight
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
