pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// The plate ButtonSkin draws under a button: its fill and edge for the button's state, the corner cut it
// asks for, the brackets (keyboard focus, and the pointer when its look asks), and under a link
// TextButton's words a 1 px cyan line while hovered. A square plate is a Rectangle, a cut one a CutFrame,
// and the brackets and the line exist only while shown: calendar grids hold many buttons.
Item {
    id: root

    required property Item control
    readonly property QtObject skin: control.skin
    readonly property real cut: skin.cut(control)
    readonly property bool pointerBrackets: control.look.brackets === true
    property bool reducedMotion: Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion
    property color fill: {
        const c = control;
        if (c.toggled)
            return c.pressed ? c.toggledPressColour : c.hovered ? c.toggledHoverColour : c.toggledColour;
        return c.pressed ? c.pressColour : c.hovered ? c.hoverColour : c.colour;
    }
    readonly property color border: {
        const c = control;
        if (c.toggled)
            return skin.toggledEdge(c);
        return c.pressed ? skin.pressEdge(c) : c.hovered && c.usable ? skin.hoverEdge(c) : skin.edge(c);
    }

    objectName: "plate"
    anchors.fill: parent

    Behavior on fill {
        enabled: !root.reducedMotion
        ColorAnimation {
            duration: Motion.hover
            easing.type: Motion.hoverEasing
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: root.cut > 0 ? cutPlate : squarePlate
    }

    Component {
        id: squarePlate

        Rectangle {
            color: root.fill
            border.color: root.border
            border.width: 1
        }
    }

    Component {
        id: cutPlate

        CutFrame {
            cut: root.cut
            cutTopRight: false
            cutBottomRight: true
            fill: root.fill
            border: root.border
        }
    }

    Loader {
        active: root.control.variant === "link" && root.control.hovered
        x: root.control.padding
        y: root.height / 2 + root.control.font.pixelSize * 0.7
        width: root.width - 2 * root.control.padding
        height: 1
        sourceComponent: Rectangle {
            color: Neon.cy
        }
    }

    Loader {
        id: ring

        readonly property bool focused: root.control.focusable && root.control.visualFocus
        readonly property bool shown: focused || root.pointerBrackets && root.control.usable && root.control.hovered
        readonly property real gap: root.pointerBrackets ? 5 : 3
        readonly property color colour: !root.pointerBrackets || focused && !root.control.hovered ? Neon.cy : root.control.pressed ? Neon.redHi : Neon.red

        objectName: "focusRing"
        x: -gap
        y: -gap
        width: parent.width + 2 * gap
        height: parent.height + 2 * gap
        active: shown
        visible: shown
        sourceComponent: Brackets {
            arm: 6
            colour: ring.colour
            shown: ring.status === Loader.Ready
        }
    }
}
