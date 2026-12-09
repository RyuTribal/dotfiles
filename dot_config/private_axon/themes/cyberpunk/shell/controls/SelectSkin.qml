import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Select in the skin (Skin.qml select): the face is the cyber field (a void plate, the quiet 1 px
// edge, its bottom right corner cut, red under the pointer and while the list is open) with the chosen
// option in ink and expand_more in the third ink, red under the pointer. The list is a void plate cut at
// the top right with the red-line edge; a picked option takes a red edge and its words the hot red.
ButtonSkin {
    readonly property QtObject option: ButtonSkin {
        function toggledEdge(control) {
            return Neon.red;
        }
    }

    function implicitHeight(control) {
        return 36;
    }
    function colour(control) {
        return Neon.void1;
    }
    function cut(control) {
        return 8;
    }
    function edge(control) {
        return control.choices.opened ? Neon.red : Neon.line2;
    }
    function hoverEdge(control) {
        return Neon.red;
    }
    function textSize(control) {
        return 14;
    }
    function textColour(control) {
        return Neon.ink;
    }
    function glyphSize(control) {
        return 18;
    }
    function glyphColour(control) {
        return control.hovered ? Neon.red : Neon.ink3;
    }
    function optionWeight(option) {
        return Font.DemiBold;
    }
    function optionColour(option) {
        return option.toggled ? Neon.redHi : option.hovered ? Neon.ink : Neon.ink2;
    }

    readonly property Component listPlate: Component {
        CutFrame {
            required property Item control
            anchors.fill: parent
            cut: 10
            fill: Neon.void1
            border: Neon.line
        }
    }
}
