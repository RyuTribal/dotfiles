pragma Singleton

import QtQuick
import Quickshell
import qs.lib.theme

// The cyberpunk colours (cyber.css :9-36, design 40.18), read from iris.json's extra under each token's
// cyber.css name, which palette.toml's [dark.extra] writes. A name the palette lacks leaves its colour
// unset, and QML warns about it; nothing stands in for it. Red is the everyday ink, cyan marks what is
// yours or linked, yellow is for objectives only, and danger is an inversion: a red plate, void text.
Singleton {
    readonly property var extra: Theme.extra

    // ground
    readonly property color void0: extra["void"]
    readonly property color void1: extra["void-1"]
    readonly property color void2: extra["void-2"]
    readonly property color void3: extra["void-3"]
    readonly property color panel: extra.panel
    readonly property color rail: extra.rail
    readonly property color win: extra.win
    readonly property color scrim: extra.scrim

    // ink
    readonly property color red: extra.red
    readonly property color redHi: extra["red-hi"]
    readonly property color redMid: extra["red-mid"]
    readonly property color redLo: extra["red-lo"]
    readonly property color redFill: extra["red-fill"]
    readonly property color redGlow: extra["red-glow"]
    readonly property color cy: extra.cy
    readonly property color cyMid: extra["cy-mid"]
    readonly property color cyLo: extra["cy-lo"]
    readonly property color cyFill: extra["cy-fill"]
    readonly property color yel: extra.yel
    readonly property color yelMid: extra["yel-mid"]
    readonly property color yelFill: extra["yel-fill"]
    readonly property color ink: extra.ink
    readonly property color ink2: extra["ink-2"]
    readonly property color ink3: extra["ink-3"]
    readonly property color line: extra.line
    readonly property color line2: extra["line-2"]

    // The unlit parts of a meter in each tone (cyber.css .seg/.cells/.bar off states).
    readonly property color redOff: Theme.faded(redLo, 0.45)
    readonly property color cyOff: Theme.faded(cyLo, 0.45)
    readonly property color cellOff: Theme.faded(cyLo, 0.4)
    readonly property color yelOff: Theme.faded(yelMid, 0.25)
    // The unlit part of a meter on a danger plate (Rail board .danger .seg>i.off).
    readonly property color plateOff: Theme.faded(void0, 0.26)

    // A tone's lit and unlit colours, for the parts that take a tone by name: red, cy or yel.
    function lit(tone) {
        return tone === "cy" ? cy : tone === "yel" ? yel : red;
    }

    function unlit(tone) {
        return tone === "cy" ? cyOff : tone === "yel" ? yelOff : redOff;
    }

    // A label's colour in each tone (cyber.css .lbl, .lbl-cy, .lbl-yel, .lbl-ink).
    function label(tone) {
        return tone === "cy" ? cyMid : tone === "yel" ? yelMid : tone === "ink" ? ink3 : redMid;
    }
}
