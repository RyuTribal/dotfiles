import QtQuick
import qs.themes.cyberpunk.shell.kit

// The last failed join or pair as one line on the danger plate, void ink on the hot red (cyber.css
// .danger), with a warning glyph: errors are the theme's inversion. It shows only while it has text.
CutFrame {
    id: root

    property alias text: line.text
    property alias elide: line.elide

    visible: text !== ""
    implicitHeight: 28
    cut: 7
    cutTopRight: false
    cutBottomRight: true
    borderWidth: 0
    fill: Neon.redHi

    Glyph {
        id: glyph
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        name: "warning"
        fill: 1
        font.pixelSize: 15
        color: Neon.void0
    }

    Words {
        id: line
        anchors.left: glyph.right
        anchors.leftMargin: 7
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        color: Neon.void0
    }
}
