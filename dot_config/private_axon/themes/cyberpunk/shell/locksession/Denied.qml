import QtQuick
import qs.themes.cyberpunk.shell.kit

// The access-denied plate (Lock board .denied), the one place the lock glitches: the identity cell
// inverted to a red plate with a void shield and ACCESS DENIED, a faint cyan ghost a pixel to the left,
// and one band of the line displaced 3 px, a frozen frame. It flickers on in hard steps when it appears
// [motion 17, 19-21] and then holds still. The kit's Glitch splits text on a dark ground; this is the
// same frame for text already on a plate.
Item {
    id: root

    Rectangle {
        anchors.fill: parent
        color: Neon.redHi
    }

    PlateLine {
        anchors.verticalCenter: parent.verticalCenter
        x: 15
        ink: Neon.cyLo
        opacity: 0.6
    }

    PlateLine {
        id: line
        anchors.verticalCenter: parent.verticalCenter
        x: 16
    }

    // The displaced band, 53 % to 64 % of the cell's height.
    Item {
        objectName: "glitchSlice"
        y: Math.round(root.height * 0.53)
        width: root.width
        height: Math.round(root.height * 0.11)
        clip: true

        Rectangle {
            x: 3
            width: parent.width
            height: parent.height
            color: Neon.redHi
        }

        PlateLine {
            x: line.x + 3
            y: line.y - parent.y
        }
    }

    SequentialAnimation {
        running: root.visible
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

    component PlateLine: Row {
        property color ink: Neon.void0

        spacing: 10

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            name: "gpp_bad"
            fill: 1
            font.pixelSize: 20
            color: parent.ink
        }

        Line {
            anchors.verticalCenter: parent.verticalCenter
            text: "ACCESS DENIED"
            font.family: Type.deco
            font.weight: Font.ExtraBold
            font.pixelSize: 13
            font.letterSpacing: Type.tracking(0.2, 13)
            color: parent.ink
        }
    }
}
