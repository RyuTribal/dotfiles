pragma ComponentBehavior: Bound

import QtQuick

// A segmented meter (cyber.css .seg): `count` cells 5 x 9 px, 2 px apart, the first round(value *
// count) lit. Given a width under its own, the cells narrow to fit, as the board's flex row shrinks them
// on a full rail. On a danger plate the lit cells are void.
Item {
    id: root

    property real value: 0 // 0 to 1
    property int count: 14
    property string tone: "red"
    property bool onPlate: false
    readonly property int lit: Math.round(Math.max(0, Math.min(1, value)) * count)
    readonly property int gap: 2
    readonly property real cellWidth: Math.min(5, (width - gap * (count - 1)) / count)

    implicitWidth: count * 5 + gap * (count - 1)
    implicitHeight: 9

    Repeater {
        model: root.count

        Rectangle {
            required property int index

            x: index * (root.cellWidth + root.gap)
            width: root.cellWidth
            height: 9
            color: index < root.lit ? (root.onPlate ? Neon.void0 : Neon.lit(root.tone)) : (root.onPlate ? Neon.plateOff : Neon.unlit(root.tone))
        }
    }
}
