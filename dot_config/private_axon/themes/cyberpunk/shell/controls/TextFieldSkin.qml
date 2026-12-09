import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's TextField, and the settings window's TextEntry, in the skin (Skin.qml textField): a cyber.css
// field, a void plate with the quiet 1 px edge and its bottom right corner cut, an edge that turns red while
// it has focus and a 2 px hot red one when the field is `invalid`, the value in Rajdhani in ink, the
// placeholder in the third ink, 36 px high.
QtObject {
    function color(control) {
        return Neon.ink;
    }
    function placeholderTextColor(control) {
        return Neon.ink3;
    }
    function selectionColor(control) {
        return Neon.redLo;
    }
    function selectedTextColor(control) {
        return Neon.ink;
    }
    function font_family(control) {
        return Type.ui;
    }
    function font_pixelSize(control) {
        return 14;
    }
    function font_weight(control) {
        return Font.Medium;
    }
    function topPadding(control) {
        return 9;
    }
    function bottomPadding(control) {
        return 9;
    }
    function implicitHeight(control) {
        return 36;
    }
    function backgroundHeight(control) {
        return 36;
    }

    readonly property Component plate: Component {
        CutFrame {
            required property Item control
            anchors.fill: parent
            cut: 8
            cutTopRight: false
            cutBottomRight: true
            fill: control.hovered && !control.activeFocus ? Neon.void2 : Neon.void1
            border: control.invalid ? Neon.redHi : control.activeFocus ? Neon.red : Neon.line2
            borderWidth: control.invalid ? 2 : 1
        }
    }
}
