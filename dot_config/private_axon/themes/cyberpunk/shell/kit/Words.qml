import QtQuick

// UI text (cyber.css .t-sm and the card keys): Rajdhani 600 at 13 px in the second ink, one line.
Line {
    property real size: 13
    font.family: Type.ui
    font.weight: Font.DemiBold
    font.pixelSize: size
    font.letterSpacing: Type.tracking(0.03, size)
    color: Neon.ink2
    elide: Text.ElideRight
    maximumLineCount: 1
    textFormat: Text.PlainText
}
