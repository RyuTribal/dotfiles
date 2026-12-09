import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Toggle in the skin (Skin.qml toggle), the Settings board's .track: a 40 by 18 slot with a 1 px
// edge and a 16 by 12 block. Off, the slot is void with the quiet edge and the block sits left in the third
// ink; on, the slot fills red with a red edge and the block slides right in red.
ButtonSkin {
    function implicitWidth(control) {
        return 40;
    }
    function implicitHeight(control) {
        return 18;
    }
    function colour(control) {
        return control.checked ? Neon.redFill : Neon.void1;
    }
    function hoverColour(control) {
        return control.checked ? Neon.redFill : Neon.void2;
    }
    function edge(control) {
        return control.checked ? Neon.red : Neon.line2;
    }
    function hoverEdge(control) {
        return Neon.red;
    }
    function thumbInset(control) {
        return 2;
    }
    function thumbWidth(control) {
        return 16;
    }
    function thumbHeight(control) {
        return control.height - 4;
    }
    function thumbRadius(control) {
        return 0;
    }
    function thumbColour(control) {
        return control.checked ? Neon.red : Neon.ink3;
    }
}
