import QtQuick
import qs.themes.cyberpunk.shell.kit

// One cell of the access terminal's head (Lock board .cell): an optional filled glyph in the third ink,
// then a label over a mono value. Children go after the value, as the layout's fcitx tray item does.
Row {
    id: root

    property string glyph
    property string label
    property string tone: "ink"
    property string value

    spacing: 10

    Glyph {
        visible: root.glyph !== ""
        anchors.verticalCenter: parent.verticalCenter
        name: root.glyph
        fill: 1
        font.pixelSize: 20
        color: Neon.ink3
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Lbl {
            text: root.label
            tone: root.tone
        }

        Line {
            objectName: "value"
            text: root.value
            font.family: Type.mono
            font.pixelSize: 16
            color: Neon.ink
        }
    }
}
