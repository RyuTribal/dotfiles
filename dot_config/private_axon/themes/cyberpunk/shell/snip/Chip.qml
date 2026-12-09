import QtQuick
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// What a region is (Screenshot board .chip): a frame cut at the bottom right holding the kind's glyph, the
// kind as a label and the region's name in mono. Quiet it has the dim line; the targeted one turns hot
// red, and a region found in the capture is cyan.
CutFrame {
    id: root

    property string kind // window, layer or content
    property string name
    property bool targeted: false
    readonly property bool found: kind === "content"
    readonly property string glyph: kind === "window" ? "web_asset" : found ? "image" : ""

    implicitWidth: row.implicitWidth + 25
    implicitHeight: 40
    cut: 8
    cutTopRight: false
    cutBottomRight: true
    fill: root.targeted ? Theme.faded(Neon.redFill, 0.95) : Theme.faded(Neon.void1, 0.92)
    border: root.targeted ? Neon.red : root.found ? Neon.cyMid : Neon.line2

    Row {
        id: row
        x: 11
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.glyph !== ""
            name: root.glyph
            font.pixelSize: 20
            color: root.targeted ? Neon.redHi : root.found ? Neon.cy : Neon.ink2
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            Lbl {
                text: root.kind === "window" ? "Window" : root.found ? "Detected" : "Layer"
                tone: root.targeted ? "red" : root.found ? "cy" : "ink"
            }

            Line {
                objectName: "regionLabel"
                text: root.name
                textFormat: Text.PlainText
                font.family: Type.mono
                font.pixelSize: 14
                color: root.targeted ? Neon.redHi : Neon.ink
            }
        }
    }
}
