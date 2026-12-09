import QtQuick
import qs.themes.cyberpunk.shell.kit

// Text that may wrap: the kit's Words face (Rajdhani 600 in the second ink) without Line's one-line
// box, whose padding centres a single line and would shift a second one up.
Text {
    property real size: 13

    font.family: Type.ui
    font.weight: Font.DemiBold
    font.pixelSize: size
    font.letterSpacing: Type.tracking(0.03, size)
    color: Neon.ink2
    textFormat: Text.PlainText
    wrapMode: Text.Wrap
    elide: Text.ElideRight
}
