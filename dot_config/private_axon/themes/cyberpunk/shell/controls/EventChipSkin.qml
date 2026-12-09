pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// lib/ui's EventChip in the skin (Skin.qml eventChip), the Calendar board's .ev: a dark plate tinted with
// the event's colour, its edge that colour at half strength and lit under the pointer, the bottom right
// corner cut, a 3 px bar of the colour down its left side, the calendar's glyph in the colour and the
// words in ink. The colour is the feed's slot role (palette.toml: magenta, cyan, green, blue), cyan for
// my own events, the third ink once past; Next up keeps its colour and takes the yellow edge, yellow
// being the objective's. The plate is the theme's button plate (ButtonPlate), so a chip hovers, presses
// and shows keyboard focus as every button does. A month chip shows no start time, its title centred in
// its height (the board's month cells). `chip` is an EventChip, or a CalendarRow for CalendarRowSkin:
// both have the row's style, past and next.
QtObject {
    id: skin

    function markColour(chip) {
        if (chip.past)
            return Neon.ink3;
        return chip.style === null ? Neon.cy : Theme.colors[chip.style.role];
    }
    function fillColour(chip) {
        return Theme.mix(markColour(chip), Neon.void1, chip.past ? 0.06 : 0.14);
    }
    function barColour(chip) {
        return chip.next ? Neon.yel : markColour(chip);
    }
    function textColour(chip) {
        return chip.past ? Neon.ink3 : Neon.ink;
    }
    function monthStart(chip) {
        return false;
    }
    function titleAlignment(chip) {
        return chip.variant === "month" ? Text.AlignVCenter : Text.AlignTop;
    }
    function look(chip) {
        const mark = markColour(chip);
        const edge = chip.next ? Neon.yel : Theme.mix(mark, Neon.void1, chip.past ? 0.35 : 0.5);
        return {
            edge: edge,
            hoverEdge: chip.next ? Neon.yel : mark,
            pressEdge: chip.next ? Neon.yel : mark,
            cut: 6
        };
    }

    readonly property Component part: Component {
        Item {
            id: bar

            required property Item control

            anchors.fill: parent

            Rectangle {
                width: 3
                height: parent.height
                color: skin.barColour(bar.control)
            }
        }
    }
}
