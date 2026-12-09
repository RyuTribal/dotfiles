import QtQuick
import QtQuick.Controls as Controls
import qs.lib.axon
import qs.themes.cyberpunk.shell.kit

// A hover tip inside the sidebar's own window (the Rail board's .tip, kept in the window as lib/ui's
// InlineTip is, since lib/ui's Tooltip and the kit's Tip stay shut while a popup is open): the text on a
// small panel cut at the bottom right, under its button. It is a child of a lib/ui Button, which puts it
// in the Button's content holder, and shows while the pointer is on the Button: its `tip`, or "axon
// unreachable" while the Button needs axon and axon is down. It waits 0.1 s, fades in over 0.1 s and out
// over 0.05 s [motion 12].
Controls.ToolTip {
    id: root

    readonly property Item button: parent?.parent ?? null
    property string tip

    objectName: "hint"
    visible: (button?.hovered ?? false) && text !== ""
    text: button?.needsAxon && !Axon.up ? "axon unreachable" : tip
    delay: Motion.tipDelay
    y: (parent?.height ?? 0) + 6
    margins: 4
    padding: 0
    leftPadding: 10
    rightPadding: 10
    topPadding: 5
    bottomPadding: 5

    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.tipIn
        }
    }

    exit: Transition {
        NumberAnimation {
            property: "opacity"
            from: 1
            to: 0
            duration: Motion.tipOut
        }
    }

    contentItem: Text {
        verticalAlignment: Text.AlignVCenter
        text: root.text
        textFormat: Text.PlainText
        font.family: Type.ui
        font.weight: Font.DemiBold
        font.pixelSize: 13
        font.letterSpacing: Type.tracking(0.03, 13)
        color: Neon.ink
    }

    background: CutFrame {
        cut: 8
        cutTopRight: false
        cutBottomRight: true
    }
}
