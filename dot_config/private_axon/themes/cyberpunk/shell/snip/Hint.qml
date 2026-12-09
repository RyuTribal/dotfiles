pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.theme
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// The instruction at the top of the screen, standing on the frozen rail (Screenshot board .instr): the
// region glyph, what to do, and the two buttons as keycaps with what each does.
CutFrame {
    id: root

    implicitWidth: row.implicitWidth + 25
    implicitHeight: 30
    cut: 8
    cutTopRight: false
    cutBottomRight: true
    fill: Theme.faded(Neon.void1, 0.94)
    border: Neon.line

    component Says: Line {
        anchors.verticalCenter: parent.verticalCenter
        font.family: Type.ui
        font.weight: Font.DemiBold
        font.pixelSize: 14
        font.letterSpacing: Type.tracking(0.03, 14)
        color: Neon.ink
    }

    component Dot: Line {
        anchors.verticalCenter: parent.verticalCenter
        leftPadding: 2
        rightPadding: 2
        text: "·"
        font.family: Type.ui
        font.pixelSize: 14
        color: Neon.ink3
    }

    Row {
        id: row
        x: 11
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            name: "screenshot_region"
            font.pixelSize: 19
            color: Neon.redHi
        }
        Says {
            text: "Drag or click a region"
        }
        Dot {}
        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            look: ({
                    cut: 4,
                    minWidth: 20,
                    main: true
                })
            text: "LMB"
        }
        Says {
            text: "copy"
        }
        Dot {}
        KeyCap {
            anchors.verticalCenter: parent.verticalCenter
            look: ({
                    cut: 4,
                    minWidth: 20,
                    main: true
                })
            text: "RMB"
        }
        Says {
            text: "edit"
        }
    }
}
