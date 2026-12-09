pragma Singleton

import QtQuick
import Quickshell

// The cyberpunk motion, from CDPR's menu animation data as research/motion_answer.md reads it (the line
// of that file in brackets). Panels slide and fade in, one accent stutters on, everything closes fast,
// opacity runs linear and movement Quintic EaseOut [16, 25]. Glitch is for an error or a compromised
// state only, never for opening a menu [19-21, 25].
Singleton {
    // A panel slides in over 0.4 s with Quintic EaseOut and fades in over 0.4 s, sinusoidal [4].
    readonly property int panelIn: 400
    readonly property int panelEasing: Easing.OutQuint
    readonly property int panelFadeEasing: Easing.InOutSine
    // How far a panel slides. The game's ±300 ink units cross a whole screen [4]; a card hanging under
    // the 40 px rail travels 12 px, our own number.
    readonly property real panelTravel: 12

    // Rows slide over 0.3 s, Quintic EaseOut, fade over 0.25 s linear, 33 ms apart [5].
    readonly property int rowIn: 300
    readonly property int rowFade: 250
    readonly property int rowStagger: 33

    // An accent stutters on in 50 ms linear opacity steps for 0.35 s, fully on at 0.45 s [7].
    readonly property int stutterStep: 50
    readonly property int stutterFor: 350
    readonly property int stutterOn: 450

    // Closing is short and speeds up as it leaves: 0.2 s, Quintic EaseIn, with a fade [9].
    readonly property int close: 200
    readonly property int closeEasing: Easing.InQuint

    // A tooltip fades in over 0.1 s after a 0.1 s delay and out over 0.05 s [12].
    readonly property int tipDelay: 100
    readonly property int tipIn: 100
    readonly property int tipOut: 50

    // Brackets grow from a vertical line, (0,2) to (1,1) over 0.19 s, sinusoidal ease in-out, then
    // strobe about 8 times 32 ms apart; they collapse to a flat line over 0.135 s [13].
    readonly property int bracketGrow: 190
    readonly property int bracketEasing: Easing.InOutSine
    readonly property int bracketStrobe: 32
    readonly property int bracketStrobes: 8
    readonly property int bracketCollapse: 135

    // A marker under a row of tabs slides over 0.45 s, Quartic EaseInOut, and 0.2 s when switched
    // rapidly [14]: the compass caret.
    readonly property int underline: 450
    readonly property int underlineFloor: 200
    readonly property int underlineEasing: Easing.InOutQuart

    // A hover settles over 0.3 s, Quartic EaseOut [15].
    readonly property int hover: 300
    readonly property int hoverEasing: Easing.OutQuart

    // Flicker is hard opacity stepping, one or two frames, 15 to 50 ms [17].
    readonly property int flicker: 50

    // A glitch accent's intensity drops 0.3 to 0 over 0.35 s [20].
    readonly property real glitchFrom: 0.3
    readonly property int glitchFade: 350
}
