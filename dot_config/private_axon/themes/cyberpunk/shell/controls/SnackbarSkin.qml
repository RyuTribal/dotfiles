import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Snackbar in the skin (Skin.qml snackbar): a void plate with a red edge, cut at the top right, the
// words in Rajdhani 600 at 14 px in ink, Undo a cyan link.
QtObject {
    function textColour(control) {
        return Neon.ink;
    }
    function font_pixelSize(control) {
        return 14;
    }
    function font_weight(control) {
        return Font.DemiBold;
    }
    function undoInk(control) {
        return Neon.cy;
    }

    readonly property Component plate: Component {
        CutFrame {
            required property Item control
            anchors.fill: parent
            cut: 10
            fill: Neon.void1
            border: Neon.red
        }
    }
}
