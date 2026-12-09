pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes

// A cell meter (cyber.css .cells, the rail's 8 x 9 px cut): `count` cells 3 px apart, each with its top
// right corner cut 3 px, the first round(value * count) lit cyan. Given a width under its own, the cells
// narrow to fit, as the board's flex row shrinks them on a full rail.
Item {
    id: root

    property real value: 0 // 0 to 1
    property int count: 10
    property bool onPlate: false
    readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * count)
    readonly property int gap: 3
    readonly property real cellWidth: Math.min(8, (width - gap * (count - 1)) / count)

    implicitWidth: count * 8 + gap * (count - 1)
    implicitHeight: 9

    Repeater {
        model: root.count

        CutFrame {
            required property int index

            x: index * (root.cellWidth + root.gap)
            width: root.cellWidth
            height: 9
            cut: 3
            borderWidth: 0
            fill: index < root.lit ? (root.onPlate ? Neon.void0 : Neon.cy) : (root.onPlate ? Neon.plateOff : Neon.cellOff)
        }
    }
}
