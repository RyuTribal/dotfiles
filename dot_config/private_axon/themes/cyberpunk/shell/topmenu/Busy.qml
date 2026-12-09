pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// Waiting, in the theme's hard steps [motion 17]: a row of `count` cells with one lit, the lit one
// stepping along every 100 ms while `running`. Under reduced motion it holds the first cell lit.
Row {
    id: root

    property int count: 8
    property bool running: visible
    property bool reducedMotion: Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion
    property int at: 0

    spacing: 2

    Timer {
        interval: 2 * Motion.flicker
        repeat: true
        running: root.running && !root.reducedMotion
        onTriggered: root.at = (root.at + 1) % root.count
    }

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            width: 5
            height: 9
            color: index === root.at ? Neon.red : Neon.redOff
        }
    }
}
