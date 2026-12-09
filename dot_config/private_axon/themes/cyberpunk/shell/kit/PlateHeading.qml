import QtQuick
import qs.themes.cyberpunk.shell.kit

// The heading on a hot red plate (SystemDialogs board, .alert h): void text with its cyan copy two pixels
// to the left. Kit's Glitch displaces a band onto a red plate of its own, which on this plate reads as the
// letters cut through, so the plate keeps only the split; the plate's displaced bands are the glitch.
Item {
    id: root

    property string text
    property alias font: base.font

    implicitWidth: base.implicitWidth
    implicitHeight: base.implicitHeight

    Line {
        x: -2
        text: root.text
        font: base.font
        color: Neon.cy
    }

    Line {
        id: base
        text: root.text
        color: Neon.void0
    }
}
