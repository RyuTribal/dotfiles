import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Label in the skin (Skin.qml label), cyber.css body: Rajdhani 500 at 15 px in the second ink.
// `role` keeps lib/ui's names: title and expressive are Orbitron, monospace the figures' mono, main and
// reading Rajdhani. A time (a clock time, a calendar's hour) is the mono at 13 px, as the board sets its
// times. A caption (a field's or a group's name) is cyber.css .lbl in the ink tone, a step up
// for reading: Orbitron 600 at 10 px, tracked 0.2 em, upper case, in the third ink.
QtObject {
    function font_family(control) {
        const role = control.role;
        return role === "title" || role === "expressive" || role === "caption" ? Type.deco : role === "monospace" || role === "time" ? Type.mono : Type.ui;
    }
    function font_pixelSize(control) {
        return control.role === "caption" ? 10 : control.role === "time" ? 13 : 15;
    }
    function font_weight(control) {
        return control.role === "caption" ? Font.DemiBold : Font.Medium;
    }
    function font_letterSpacing(control) {
        return control.role === "caption" ? Type.tracking(0.2, 10) : 0;
    }
    function font_capitalization(control) {
        return control.role === "caption" ? Font.AllUppercase : Font.MixedCase;
    }
    function color(control) {
        return control.role === "caption" ? Neon.ink3 : Neon.ink2;
    }
}
