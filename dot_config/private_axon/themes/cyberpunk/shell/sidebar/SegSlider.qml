pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// A slider drawn as a segmented meter (Sidebar board .sl): cells 5 px wide and `cellHeight` tall, 2 px
// apart, as many as the width holds, the share up to the value lit red, and a 2 px ink knob standing
// over the cells where the value is. It is lib/ui's AxonSlider underneath, so the drag keeps its own
// value, sends at most once per 33 ms and sends nothing for a click that never moves it. `dim` unlights
// the cells (a muted sink). With keyboard focus the knob is cyan.
AxonSlider {
    id: root

    property real cellHeight: 12
    property bool dim: false
    readonly property int cells: Math.max(1, Math.floor((availableWidth + 2) / 7))
    readonly property int lit: Math.round(visualPosition * cells)

    implicitHeight: cellHeight + 10
    leftPadding: 0
    rightPadding: 1
    topPadding: 0
    bottomPadding: 0

    background: Item {
        width: root.width
        height: root.height

        Repeater {
            model: root.cells

            Rectangle {
                required property int index

                x: index * 7
                y: (root.height - root.cellHeight) / 2
                width: 5
                height: root.cellHeight
                color: index < root.lit && !root.dim ? Neon.red : index < root.lit ? Neon.redLo : Neon.redOff
            }
        }
    }

    handle: Rectangle {
        objectName: "knob"
        x: Math.round(root.visualPosition * root.availableWidth)
        y: 0
        width: 2
        height: root.height
        color: root.activeFocus ? Neon.cy : root.dim ? Neon.ink3 : Neon.ink
    }
}
