pragma ComponentBehavior: Bound

import QtQuick

// The four corner marks round a region or the selection (Screenshot board .bk): an L in each corner,
// arms `arm` long and `thickness` thick, drawn `inset` outside the box.
Item {
    id: root

    property color colour
    property real arm: 22
    property real thickness: 2
    property real inset: 1

    // Each corner as the sides it sits on.
    readonly property var corners: [
        {
            right: false,
            bottom: false
        },
        {
            right: true,
            bottom: false
        },
        {
            right: false,
            bottom: true
        },
        {
            right: true,
            bottom: true
        }
    ]

    Repeater {
        model: root.corners

        Item {
            id: corner

            required property var modelData

            x: modelData.right ? root.width + root.inset - root.arm : -root.inset
            y: modelData.bottom ? root.height + root.inset - root.arm : -root.inset
            width: root.arm
            height: root.arm

            Rectangle {
                y: corner.modelData.bottom ? root.arm - root.thickness : 0
                width: root.arm
                height: root.thickness
                color: root.colour
            }

            Rectangle {
                x: corner.modelData.right ? root.arm - root.thickness : 0
                width: root.thickness
                height: root.arm
                color: root.colour
            }
        }
    }
}
