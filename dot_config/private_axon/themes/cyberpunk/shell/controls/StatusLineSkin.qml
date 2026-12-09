import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's StatusLine in the skin (Skin.qml statusLine): a void plate cut at the top right, its edge cyan
// for information and the red line for a warning; an error is the inversion, a hot red plate with void
// words. The words are Rajdhani 600 at 14 px, the action cyan (void on an error).
QtObject {
    function look(control) {
        return ({
                info: {
                    icon: "info",
                    iconColor: Neon.cyMid,
                    textColor: Neon.ink2,
                    plate: Neon.void1,
                    edge: Neon.cyLo
                },
                warn: {
                    icon: "warning",
                    iconColor: Neon.red,
                    textColor: Neon.ink,
                    plate: Neon.void1,
                    edge: Neon.line
                },
                error: {
                    icon: "error",
                    iconColor: Neon.void0,
                    textColor: Neon.void0,
                    plate: Neon.redHi,
                    edge: Neon.redHi
                }
            })[control.kind];
    }
    function font_family(control) {
        return Type.ui;
    }
    function font_weight(control) {
        return Font.DemiBold;
    }
    function font_pixelSize(control) {
        return 14;
    }
    function actionInk(control) {
        return control.kind === "error" ? Neon.void0 : Neon.cy;
    }

    readonly property Component plate: Component {
        CutFrame {
            required property Item control
            anchors.fill: parent
            cut: 10
            fill: control._look.plate
            border: control._look.edge
        }
    }
}
