import QtQuick
import QtQuick.Layouts

// A sentence in a card (Rail board .hc .note): UI type in the third ink, wrapped.
Text {
    Layout.fillWidth: true
    Layout.maximumWidth: 360
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    font.family: Type.ui
    font.weight: Font.Medium
    font.pixelSize: 14
    lineHeight: 1.3
    color: Neon.ink3
}
