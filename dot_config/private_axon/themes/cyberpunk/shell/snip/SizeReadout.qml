import QtQuick
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// The dragged area's size under its bottom right corner (Screenshot board .szr): width × height in mono,
// a rule, and what letting go of the held button does.
CutFrame {
    id: root

    property real areaWidth
    property real areaHeight
    property bool edit: false

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 30
    cut: 7
    cutTopRight: false
    cutBottomRight: true
    fill: Theme.faded(Neon.void1, 0.94)
    border: Neon.red

    Row {
        id: row
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Line {
            objectName: "size"
            anchors.verticalCenter: parent.verticalCenter
            text: `${Math.round(root.areaWidth)} × ${Math.round(root.areaHeight)}`
            font.family: Type.mono
            font.pixelSize: 16
            color: Neon.ink
        }

        VRule {
            anchors.verticalCenter: parent.verticalCenter
            height: 14
        }

        Lbl {
            objectName: "action"
            anchors.verticalCenter: parent.verticalCenter
            text: root.edit ? "RMB · Edit" : "LMB · Copy"
        }
    }
}
