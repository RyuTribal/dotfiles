import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Dialog in the skin (Skin.qml dialog): the theme's scrim, and a void card with a red edge cut at
// the top right and bottom left (cyber.css .cut-2), 20 px in, its title in Orbitron 700 at 15 px, tracked
// and upper case in red.
QtObject {
    function scrim(control) {
        return control.show ? Neon.scrim : "transparent";
    }
    function padding(control) {
        return 20;
    }
    function titleSize(control) {
        return 15;
    }
    function titleWeight(control) {
        return Font.Bold;
    }
    function titleTracking(control) {
        return Type.tracking(0.16, 15);
    }
    function titleCase(control) {
        return Font.AllUppercase;
    }
    function titleColour(control) {
        return Neon.red;
    }

    readonly property Component plate: Component {
        CutFrame {
            required property Item control
            anchors.fill: parent
            cut: 14
            cutBottomLeft: true
            fill: Neon.void1
            border: Neon.red
        }
    }
}
