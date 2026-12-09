import QtQuick
import QtQuick.Effects

// A figure (cyber.css .v): the mono family at 15 px, 19 px when big, in ink, void on a danger plate.
// `live` lights it with the red glow, the only light the theme allows (cyber.css .live). `hot` puts the
// figure alone on a danger plate (Rail board .v.hot), drawn behind it so the rail never reflows.
Line {
    id: root

    property real size: big ? 19 : 15
    property bool big: false
    property bool onPlate: false
    property bool live: false
    property bool hot: false

    font.family: Type.mono
    font.pixelSize: size
    font.letterSpacing: Type.tracking(0.02, size)
    color: onPlate || hot ? Neon.void0 : Neon.ink

    CutFrame {
        objectName: "figurePlate"
        visible: root.hot
        z: -1
        x: -5
        y: -3
        width: root.width + 10
        height: root.height + 6
        cut: 5
        borderWidth: 0
        fill: Neon.redHi
    }
    layer.enabled: live
    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Neon.redGlow
        shadowBlur: 0.6
        shadowHorizontalOffset: 0
        shadowVerticalOffset: 0
        blurMax: 20
    }
}
