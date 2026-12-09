import QtQuick
import qs.themes.cyberpunk.shell.kit

// A small tag (the boards' .tag.frame.cut-br): an 8 px label in a frame 14 px tall cut at the bottom
// right, cyan by default: what is yours, as the active wallpaper or the current theme.
CutFrame {
    id: root

    property string text
    property string tone: "cy"

    implicitWidth: label.implicitWidth + 10
    implicitHeight: 14
    cut: 4
    cutTopRight: false
    cutBottomRight: true
    fill: root.tone === "cy" ? Neon.cyFill : Neon.redFill
    border: root.tone === "cy" ? Neon.cyMid : Neon.red

    Lbl {
        id: label
        anchors.centerIn: parent
        size: 8
        font.letterSpacing: Type.tracking(0.2, 8)
        tone: root.tone
        text: root.text
    }
}
