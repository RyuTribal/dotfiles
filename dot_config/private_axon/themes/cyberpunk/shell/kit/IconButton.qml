import QtQuick

// An icon on the rail that acts or tells (Main board .icons): a glyph in the second ink that takes the
// readout's hover, press and focus brackets, and a tip under the rail naming it and its value.
Readout {
    id: root

    property alias name: glyph.name
    property alias glyphColour: glyph.color
    property alias size: glyph.font.pixelSize
    property string tipLabel
    property string tipValue
    property var screen: null

    Glyph {
        id: glyph
        font.pixelSize: 17
    }

    Tip {
        target: root
        screen: root.screen
        wanted: root.hovered && (root.tipLabel !== "" || root.tipValue !== "")
        label: root.tipLabel
        value: root.tipValue
    }
}
