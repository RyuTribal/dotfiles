pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// A running scan (Sweep board .stat .sweep-seg): 24 cells 4 x 10 px, a lit run of four sweeping along
// them. The scan has no known end, so the run moves rather than fills.
Item {
    id: root

    readonly property int count: 24
    readonly property int run: 4
    property int head: 0

    implicitWidth: count * 6 - 2
    implicitHeight: 10

    Timer {
        interval: 60
        repeat: true
        running: root.visible
        onTriggered: root.head = (root.head + 1) % (root.count + root.run)
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index

            x: index * 6
            width: 4
            height: 10
            color: index < root.head && index >= root.head - root.run ? Neon.red : Neon.redOff
        }
    }
}
