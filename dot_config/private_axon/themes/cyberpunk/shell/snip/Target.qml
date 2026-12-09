import QtQuick
import QtQuick.Shapes
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// One target on the capture (Screenshot board .rg), scanned as the game marks a target: a thin red
// outline with corner marks and the chip naming it. Under the pointer it goes hot: the outline and marks
// in the hot red, longer and thicker, over a faint red ground. A region found in the capture is dashed
// cyan.
Item {
    id: root

    required property var region
    property bool targeted
    readonly property bool found: region.kind === "content"

    x: region.x
    y: region.y
    width: region.width
    height: region.height
    visible: opacity > 0

    Behavior on opacity {
        NumberAnimation {
            duration: Motion.tipIn
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: !root.found
        color: root.targeted ? Theme.faded(Neon.red, 0.07) : "transparent"
        border.width: 1
        border.color: root.targeted ? Neon.redHi : Theme.faded(Neon.red, 0.5)
    }

    Shape {
        anchors.fill: parent
        visible: root.found

        ShapePath {
            strokeColor: Theme.faded(Neon.cy, 0.7)
            strokeWidth: 1
            strokeStyle: ShapePath.DashLine
            dashPattern: [4, 3]
            fillColor: root.targeted ? Theme.faded(Neon.cy, 0.07) : "transparent"
            startX: 0.5
            startY: 0.5

            PathPolyline {
                path: [Qt.point(0.5, 0.5), Qt.point(root.width - 0.5, 0.5), Qt.point(root.width - 0.5, root.height - 0.5), Qt.point(0.5, root.height - 0.5), Qt.point(0.5, 0.5)]
            }
        }
    }

    Corners {
        anchors.fill: parent
        colour: root.found ? Neon.cy : root.targeted ? Neon.redHi : Neon.red
        arm: root.targeted ? 34 : 22
        thickness: root.targeted ? 3 : 2
        inset: root.targeted ? 3 : 1
    }

    Chip {
        x: 12
        y: 12
        kind: root.region.kind
        name: root.region.label
        targeted: root.targeted
    }
}
