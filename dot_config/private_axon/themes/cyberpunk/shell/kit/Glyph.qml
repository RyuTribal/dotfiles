import QtQuick

// A Material Symbols Sharp icon by name (cyber.css .ms): outlined, weight 300, optical size 20.
Line {
    property string name
    property real fill: 0

    text: name
    font.family: Type.icon
    font.pixelSize: 18
    font.variableAxes: ({
            "FILL": fill,
            "wght": 300,
            "opsz": 20
        })
    color: Neon.ink2
    renderType: Text.NativeRendering
    font.hintingPreference: Font.PreferFullHinting
}
