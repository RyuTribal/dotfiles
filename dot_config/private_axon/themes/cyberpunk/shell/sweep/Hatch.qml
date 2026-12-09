pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// A staged row's share bar (Sweep board .row.mk .fill): red diagonal stripes, 5 px on and 5 px off at
// -45 degrees, the struck-through look of what is in the trash.
Item {
    id: root

    // The stripes repeat every 10 px across them, every 10 * sqrt 2 px along the row.
    readonly property real period: 10 * Math.SQRT2

    clip: true

    Rectangle {
        anchors.fill: parent
        color: Theme.faded(Neon.red, 0.07)
    }

    Repeater {
        model: Math.ceil((root.width + root.height) / root.period) + 1

        Rectangle {
            required property int index

            x: index * root.period - root.height
            y: -root.height / 2
            width: 5
            height: root.height * 2
            rotation: 45
            transformOrigin: Item.Center
            color: Theme.faded(Neon.red, 0.2)
        }
    }
}
