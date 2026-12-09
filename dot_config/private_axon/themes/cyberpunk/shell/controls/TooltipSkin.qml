import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Tooltip in the skin (Skin.qml tooltip): the panel plate with the red-line edge, cut at the bottom
// right, a one-line tip 26 px tall in Rajdhani 600 at 13 px in ink, fading in over Motion.tipIn.
QtObject {
    function lineHeight(control) {
        return 26;
    }
    function font_pixelSize(control) {
        return 13;
    }
    function font_weight(control) {
        return Font.DemiBold;
    }
    function color(control) {
        return Neon.ink;
    }

    readonly property Component plate: Component {
        CutFrame {
            required property Item control
            anchors.fill: parent
            cut: 8
            cutTopRight: false
            cutBottomRight: true
            fill: Neon.panel
            border: Neon.line

            NumberAnimation on opacity {
                from: 0
                to: 1
                duration: Motion.tipIn
            }
        }
    }
}
