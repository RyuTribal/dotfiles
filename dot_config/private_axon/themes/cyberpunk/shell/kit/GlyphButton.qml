import QtQuick
import qs.lib.ui

// A glyph-only button (cyber.css .ib): lib/ui's Button with one Material Symbols glyph centred on its
// plate, square at 32 px by default, in the ink its tone gives (ButtonSkin), quiet unless its `look` says
// otherwise. A `figure`, a count, stands before the glyph in the mono face and widens it to fit. It takes
// Tab focus and clicks on Space and Enter; its children lie over the plate.
Button {
    id: root

    property string symbol
    property real symbolSize: 17
    property real symbolFill: 0
    property string figure: ""

    look: ({
            tone: "quiet"
        })
    focusable: true
    implicitHeight: 32
    implicitWidth: figure === "" ? implicitHeight : face.implicitWidth + 14
    Accessible.name: symbol

    Row {
        id: face
        anchors.centerIn: parent
        spacing: 3

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.figure !== ""
            text: root.figure
            role: "monospace"
            font.pixelSize: 12
            color: root.skin.ink(root)
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.symbol !== ""
            name: root.symbol
            fill: root.symbolFill
            font.pixelSize: root.symbolSize
            color: root.skin.ink(root)
        }
    }
}
