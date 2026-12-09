import QtQuick
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// lib/ui's TextButton in the skin (Skin.qml textButton), cyber.css .btn: 32 px tall, Rajdhani 600 at
// 13 px. Its five variants are tones in cyber.css's terms: secondary is .btn.frame (a void plate, a
// red-line edge, red upper-case words), primary the Settings board's .fab (a red-fill plate, a mid-red
// edge), danger the inversion (a hot red plate, void words), link cyan words with no plate (cyan is what
// links; a hover underlines them), segment .opt (a quiet plate in mixed case; toggled it takes a red edge
// and red fill). Every plated variant has its bottom right corner cut. A `look` tone (ButtonSkin) takes
// the variant's place; `compact` is the 28 px button of a card's foot, its words at 12 px.
ButtonSkin {
    readonly property var variants: ({
            secondary: {
                fill: Neon.void1,
                hoverFill: Neon.void2,
                pressFill: Neon.redFill,
                toggledFill: Neon.redFill,
                toggledHoverFill: Theme.mix(Neon.red, Neon.redFill, 0.12),
                edge: Neon.line,
                hoverEdge: Neon.red,
                toggledEdge: Neon.red,
                ink: Neon.red,
                cut: 8
            },
            primary: {
                fill: Neon.redFill,
                hoverFill: Theme.mix(Neon.red, Neon.redFill, 0.12),
                pressFill: Neon.redFill,
                toggledFill: Neon.redFill,
                toggledHoverFill: Theme.mix(Neon.red, Neon.redFill, 0.12),
                edge: Neon.redMid,
                hoverEdge: Neon.red,
                toggledEdge: Neon.red,
                ink: Neon.red,
                cut: 8
            },
            danger: {
                fill: Neon.redHi,
                hoverFill: Neon.red,
                pressFill: Neon.redMid,
                toggledFill: Neon.redFill,
                toggledHoverFill: Theme.mix(Neon.red, Neon.redFill, 0.12),
                edge: "transparent",
                hoverEdge: "transparent",
                toggledEdge: Neon.red,
                ink: Neon.void0,
                cut: 8
            },
            link: {
                fill: "transparent",
                toggledFill: Neon.redFill,
                toggledHoverFill: Theme.mix(Neon.red, Neon.redFill, 0.12),
                edge: "transparent",
                hoverEdge: "transparent",
                toggledEdge: Neon.red,
                ink: Neon.cy,
                cut: 0
            },
            segment: {
                fill: Neon.void1,
                hoverFill: Neon.void2,
                pressFill: Neon.redFill,
                toggledFill: Neon.redFill,
                toggledHoverFill: Theme.mix(Neon.red, Neon.redFill, 0.12),
                edge: Neon.line2,
                hoverEdge: Neon.red,
                toggledEdge: Neon.red,
                ink: Neon.ink2,
                toggledInk: Neon.redHi,
                cut: 8
            }
        })

    function untoned(control) {
        return variants[control.variant] ?? variants.secondary;
    }
    function upper(control) {
        return control.variant !== "segment";
    }
    function compact(control) {
        return control.look.compact === true;
    }
    function implicitHeight(control) {
        return control.variant === "link" ? 24 : compact(control) ? 28 : 32;
    }
    function padding(control) {
        return control.variant === "link" ? 4 : 12;
    }
    function spacing(control) {
        return compact(control) ? 6 : 8;
    }
    function glyphFill(control) {
        return 0;
    }
    function glyphSize(control) {
        return compact(control) ? 15 : 17;
    }
    function font_family(control) {
        return Type.ui;
    }
    function font_pixelSize(control) {
        return compact(control) ? 12 : 13;
    }
    function font_weight(control) {
        return Font.DemiBold;
    }
    function font_letterSpacing(control) {
        return Type.tracking(upper(control) ? 0.1 : 0.06, font_pixelSize(control));
    }
    function font_capitalization(control) {
        return upper(control) ? Font.AllUppercase : Font.MixedCase;
    }
    function font_underline(control) {
        return false;
    }
}
