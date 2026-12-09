import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's KeyCap in the skin (Skin.qml keyCap), cyber.css .key.frame: the key's name in the mono face,
// 11 px in the second ink, on a quiet void plate 20 px tall and at least 22 wide. A cap's `look` may set
// its name's `size` (a larger name makes the cap 22 px tall) and `ink`, its `minWidth`, a bottom right
// `cut` (cyber.css .cut-br, the cheat sheet's caps), and `main`, the bind's own key: the middle red edge
// and the first ink.
QtObject {
    function implicitWidth(control, textWidth) {
        return Math.max(control.look.minWidth ?? 22, textWidth + 12);
    }
    function implicitHeight(control) {
        return font_pixelSize(control) > 11 ? 22 : 20;
    }
    function font_pixelSize(control) {
        return control.look.size ?? 11;
    }
    function color(control) {
        return control.look.ink ?? (control.look.main === true ? Neon.ink : Neon.ink2);
    }

    readonly property Component plate: Component {
        CutFrame {
            required property Item control
            objectName: "keyPlate"
            anchors.fill: parent
            cut: control.look.cut ?? 0
            cutTopRight: false
            cutBottomRight: cut > 0
            fill: Neon.void1
            border: control.look.main === true ? Neon.redMid : Neon.line2
        }
    }
}
