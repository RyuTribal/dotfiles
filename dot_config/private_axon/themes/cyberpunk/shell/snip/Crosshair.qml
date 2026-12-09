import QtQuick
import qs.themes.cyberpunk.shell.kit

// The pointer over the capture (Screenshot board .xh): four hot red strokes round a gap and a 3 px dot,
// 40 px across, centred on the point it marks.
Item {
    id: root

    implicitWidth: 40
    implicitHeight: 40

    component Stroke: Rectangle {
        color: Neon.redHi
    }

    Stroke {
        x: 19.25
        y: 2
        width: 1.5
        height: 13
    }
    Stroke {
        x: 19.25
        y: 25
        width: 1.5
        height: 13
    }
    Stroke {
        x: 2
        y: 19.25
        width: 13
        height: 1.5
    }
    Stroke {
        x: 25
        y: 19.25
        width: 13
        height: 1.5
    }
    Stroke {
        x: 18.5
        y: 18.5
        width: 3
        height: 3
    }
}
