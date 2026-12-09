pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.themes.cyberpunk.shell.kit

// A cover in a chamfered frame (Media board .art and .thumb): the image cropped to the frame, cut at all
// four corners or at the bottom right alone, over void with a music note while there is no cover.
Item {
    id: root

    property string source: "" // a file:// URL, "" for none
    property real cut: 12
    property bool cutAll: true
    property real noteSize: 40
    readonly property bool shown: image.status === Image.Ready

    CutFrame {
        anchors.fill: parent
        cut: root.cut
        cutTopLeft: root.cutAll
        cutBottomLeft: root.cutAll
        cutBottomRight: true
        fill: Neon.void2
        border: Neon.line2
    }

    Glyph {
        anchors.centerIn: parent
        visible: !root.shown
        name: "music_note"
        font.pixelSize: root.noteSize
        color: Neon.ink3
    }

    Image {
        id: image
        anchors.fill: parent
        source: root.source
        sourceSize.width: width
        sourceSize.height: height
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: image
        visible: root.shown
        maskEnabled: true
        maskSource: mask
    }

    CutFrame {
        id: mask
        anchors.fill: parent
        cut: root.cut
        cutTopLeft: root.cutAll
        cutBottomLeft: root.cutAll
        cutBottomRight: true
        fill: "white"
        borderWidth: 0
        visible: false
        layer.enabled: true
    }
}
