pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Button in the skin (Skin.qml button): a square plate with a 1 px edge, cut at the bottom right
// when its tone or `look` asks (cyber.css .cut-br), cyan brackets round it for keyboard focus (Readout's
// focus), and a hover that settles over 0.3 s [motion 15]. A button's `look` picks one of `tones` by
// name and may set its own `cut`, `edge`, `hoverEdge`, `toggledEdge` and resting `ink` over the tone's;
// `brackets` draws the brackets under the pointer too, red and the hot red pressed (the lock's keys).
// A tone is the plate's fill, edge and ink at rest, hovered, pressed and toggled; a value it leaves out
// is the hovered one (pressed, toggled) or the resting one (hovered). A button with no tone is `plain`,
// and the entries of the buttons built on it (textButton, toggle, select) give their own through the
// same functions. `ink` is the colour of the button's content.
QtObject {
    readonly property var tones: ({
            // iris's own buttons: no plate until the pointer is on it.
            plain: {
                fill: "transparent",
                hoverFill: Neon.void2,
                pressFill: Neon.redFill,
                toggledFill: Neon.redFill,
                edge: "transparent",
                cut: 0
            },
            // .btn.frame in the second line and ink: hovered, toggled or pressed it lights red on the
            // red fill (.ib.focus), and pressed its edge is the hot red.
            quiet: {
                fill: Neon.void1,
                hoverFill: Neon.redFill,
                edge: Neon.line2,
                hoverEdge: Neon.red,
                pressEdge: Neon.redHi,
                ink: Neon.ink2,
                hoverInk: Neon.redHi,
                cut: 8
            },
            // quiet in the third ink, a lesser choice.
            dim: {
                fill: Neon.void1,
                hoverFill: Neon.redFill,
                edge: Neon.line2,
                hoverEdge: Neon.red,
                pressEdge: Neon.redHi,
                ink: Neon.ink3,
                hoverInk: Neon.redHi,
                cut: 8
            },
            // quiet without the void plate, over a row that has its own ground.
            ghost: {
                fill: "transparent",
                hoverFill: Neon.redFill,
                edge: Neon.line2,
                hoverEdge: Neon.red,
                pressEdge: Neon.redHi,
                ink: Neon.ink2,
                hoverInk: Neon.redHi,
                cut: 8
            },
            // what is yours (.frame-cy): the cyan edge and ink.
            cy: {
                fill: Neon.void1,
                hoverFill: Neon.redFill,
                edge: Neon.cyMid,
                hoverEdge: Neon.red,
                pressEdge: Neon.redHi,
                ink: Neon.cy,
                hoverInk: Neon.redHi,
                cut: 8
            },
            // .frame-hot: the red edge and ink (Done).
            frameHot: {
                fill: Neon.void1,
                hoverFill: Neon.redFill,
                edge: Neon.red,
                pressEdge: Neon.redHi,
                ink: Neon.red,
                hoverInk: Neon.redHi,
                cut: 8
            },
            // .btn-hot: the red plate with void ink (Connect).
            hot: {
                fill: Neon.red,
                hoverFill: Neon.redHi,
                pressFill: Neon.redMid,
                edge: Neon.red,
                hoverEdge: Neon.redHi,
                pressEdge: Neon.redMid,
                ink: Neon.void0,
                cut: 8
            },
            // hot in cyan (.btn-hot of what is yours): the media deck's play while it plays.
            cyHot: {
                fill: Neon.cy,
                pressFill: Neon.cyMid,
                edge: Neon.cy,
                pressEdge: Neon.cyMid,
                ink: Neon.void0,
                cut: 8
            },
            // a void button on a hot red plate (.btn-inv): a critical notification's, Retry.
            plate: {
                fill: Neon.void0,
                hoverFill: Neon.void1,
                edge: Neon.void0,
                pressEdge: Neon.void2,
                ink: Neon.redHi,
                cut: 8
            },
            // no plate at all, the ink alone (the slider's mute).
            bare: {
                fill: "transparent",
                edge: "transparent",
                ink: Neon.ink2,
                hoverInk: Neon.redHi,
                cut: 0
            }
        })

    function tone(control) {
        return tones[control.look.tone] ?? untoned(control);
    }
    function untoned(control) {
        return tones.plain;
    }
    function radius(control) {
        return 0;
    }
    function colour(control) {
        return tone(control).fill;
    }
    function hoverColour(control) {
        return tone(control).hoverFill ?? colour(control);
    }
    function pressColour(control) {
        return tone(control).pressFill ?? hoverColour(control);
    }
    function toggledColour(control) {
        return tone(control).toggledFill ?? hoverColour(control);
    }
    function toggledHoverColour(control) {
        return tone(control).toggledHoverFill ?? toggledColour(control);
    }
    function toggledPressColour(control) {
        return tone(control).toggledPressFill ?? toggledColour(control);
    }
    function cut(control) {
        return control.look.cut ?? tone(control).cut ?? 0;
    }
    function edge(control) {
        return control.look.edge ?? tone(control).edge ?? "transparent";
    }
    function hoverEdge(control) {
        return control.look.hoverEdge ?? tone(control).hoverEdge ?? edge(control);
    }
    function pressEdge(control) {
        return tone(control).pressEdge ?? hoverEdge(control);
    }
    function toggledEdge(control) {
        return control.look.toggledEdge ?? tone(control).toggledEdge ?? tone(control).hoverEdge ?? edge(control);
    }
    function ink(control) {
        const t = tone(control);
        const rest = control.look.ink ?? t.ink ?? Neon.ink2;
        if (control.busy)
            return Neon.ink3;
        if (control.toggled)
            return t.toggledInk ?? t.hoverInk ?? rest;
        if (control.usable && (control.pressed || control.hovered))
            return t.hoverInk ?? rest;
        return rest;
    }

    readonly property Component plate: Component {
        ButtonPlate {}
    }
}
