import QtQuick
import QtQuick.Layouts

// One line of a card (Rail board .hc .r): a key on the left in UI type, its value on the right as a
// figure, or as UI type with `words`. `tone` colours the value: ink, cy or hi (the hot red).
RowLayout {
    id: root

    required property string key
    property string value
    property bool words: false
    property string tone: "ink"

    Layout.fillWidth: true
    spacing: 14

    Words {
        Layout.fillWidth: true
        text: root.key
    }

    Line {
        objectName: "cardValue"
        text: root.value
        textFormat: Text.PlainText
        font.family: root.words ? Type.ui : Type.mono
        font.weight: root.words ? Font.DemiBold : Font.Normal
        font.pixelSize: root.words ? 13 : 14
        color: root.tone === "cy" ? Neon.cy : root.tone === "hi" ? Neon.redHi : Neon.ink
    }
}
