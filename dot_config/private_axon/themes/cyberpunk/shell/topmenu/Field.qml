pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import qs.themes.cyberpunk.shell.kit

// A text field of the top menu: a chamfered line-2 frame on void-1 that turns cyan while it has focus
// (what is yours), the value in the UI face, the placeholder in the third ink, an I-beam over it.
Controls.TextField {
    id: root

    color: Neon.ink
    placeholderTextColor: Neon.ink3
    selectionColor: Neon.redFill
    selectedTextColor: Neon.ink
    font.family: Type.ui
    font.weight: Font.DemiBold
    font.pixelSize: 14
    font.letterSpacing: Type.tracking(0.03, 14)
    leftPadding: 12
    rightPadding: 12
    topPadding: 0
    bottomPadding: 0
    verticalAlignment: TextInput.AlignVCenter
    clip: true
    opacity: enabled ? 1 : 0.4

    background: CutFrame {
        implicitWidth: 200
        implicitHeight: 32
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: Neon.void1
        border: root.activeFocus ? Neon.cyMid : root.hovered ? Neon.line : Neon.line2
    }

    HoverHandler {
        cursorShape: root.enabled ? Qt.IBeamCursor : Qt.ArrowCursor
    }
}
