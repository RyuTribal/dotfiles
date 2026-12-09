import QtQuick

// A display label (cyber.css .lbl): Orbitron 600 at 9 px, tracked 0.22 em, upper case, in a tone's
// label colour, void on a danger plate.
Line {
    property real size: 9
    property string tone: "red" // red, cy, yel or ink
    property bool onPlate: false

    font.family: Type.deco
    font.weight: Font.DemiBold
    font.pixelSize: size
    font.letterSpacing: Type.tracking(0.22, size)
    font.capitalization: Font.AllUppercase
    color: onPlate ? Neon.void0 : Neon.label(tone)
    elide: Text.ElideRight
    maximumLineCount: 1
}
