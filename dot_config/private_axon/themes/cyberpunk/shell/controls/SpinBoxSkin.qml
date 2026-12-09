import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's SpinBox in the skin (Skin.qml spinBox): the cyber field (a void plate, the quiet 1 px edge, red
// while the number has focus, its bottom right corner cut), the number in the mono face in ink, its unit in
// the third ink, and square step buttons that light void under the pointer and red-fill when pressed,
// their glyphs red under the pointer.
QtObject {
    function radius(control) {
        return 0;
    }
    function unitColour(control) {
        return Neon.ink3;
    }
    function color(control) {
        return Neon.ink;
    }
    function selectionColor(control) {
        return Neon.redLo;
    }
    function selectedTextColor(control) {
        return Neon.ink;
    }
    function font_family(control) {
        return Type.mono;
    }
    function font_pixelSize(control) {
        return 14;
    }
    function stepColour(control, step) {
        return step.pressed ? Neon.redFill : step.hovered ? Neon.void3 : "transparent";
    }
    function glyphSize(control) {
        return 17;
    }
    function glyphColour(control, step) {
        return step.hovered ? Neon.red : Neon.ink2;
    }

    readonly property Component plate: Component {
        CutFrame {
            required property Item control
            anchors.fill: parent
            cut: 8
            cutTopRight: false
            cutBottomRight: true
            fill: control.hovered ? Neon.void2 : Neon.void1
            border: control.activeFocus ? Neon.red : Neon.line2
        }
    }
}
