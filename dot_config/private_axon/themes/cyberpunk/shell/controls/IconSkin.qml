import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Icon in the skin (Skin.qml icon), cyber.css .ms: Material Symbols Sharp, weight 300, optical
// size 20, `fill` 0 to 1, 19 px in the second ink.
QtObject {
    function font_family(control) {
        return Type.icon;
    }
    function font_pixelSize(control) {
        return 19;
    }
    function font_weight(control) {
        return Font.Light;
    }
    function font_variableAxes(control) {
        return {
            "FILL": control.fill,
            "wght": 300,
            "opsz": 20
        };
    }
    function color(control) {
        return Neon.ink2;
    }
}
