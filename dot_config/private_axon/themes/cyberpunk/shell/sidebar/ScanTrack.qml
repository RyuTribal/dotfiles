import QtQuick
import qs.themes.cyberpunk.shell.kit

// The scan line's track (SidebarDialogs board .scan .track): 3 px of the unlit red with two lit bars
// that run across it while axon scans, the sweep of an indeterminate progress.
Item {
    id: root

    property real phase: 0

    implicitHeight: 3
    clip: true

    Rectangle {
        anchors.fill: parent
        color: Neon.redOff
    }

    Rectangle {
        x: (root.phase * 1.3 - 0.3) * root.width
        width: 0.22 * root.width
        height: parent.height
        color: Neon.red
    }

    Rectangle {
        x: (root.phase * 1.3 - 0.02) * root.width
        width: 0.04 * root.width
        height: parent.height
        color: Neon.red
    }

    NumberAnimation on phase {
        running: root.visible
        loops: Animation.Infinite
        from: 0
        to: 1
        duration: 1400
    }
}
