import QtQuick
import qs.themes.cyberpunk.shell.kit

// A warning under the session grid (Session board .warn): a danger plate cut at the top right and
// bottom left, a filled warning glyph, a display title and one line on what it risks, all void.
CutFrame {
    id: root

    property string title
    property string text

    implicitHeight: column.implicitHeight + 28
    cut: 14
    cutBottomLeft: true
    borderWidth: 0
    fill: Neon.redHi

    Glyph {
        id: glyph
        x: 16
        anchors.verticalCenter: parent.verticalCenter
        name: "warning"
        fill: 1
        font.pixelSize: 28
        color: Neon.void0
    }

    Column {
        id: column
        anchors.left: glyph.right
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Line {
            objectName: "warningTitle"
            text: root.title
            font.family: Type.deco
            font.weight: Font.Bold
            font.pixelSize: 13
            font.letterSpacing: Type.tracking(0.18, 13)
            font.capitalization: Font.AllUppercase
            color: Neon.void0
        }

        Text {
            objectName: "warningText"
            width: parent.width
            text: root.text
            wrapMode: Text.WordWrap
            font.family: Type.ui
            font.weight: Font.DemiBold
            font.pixelSize: 16
            color: Neon.void0
        }
    }
}
