pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// A key hint of the top menu's foot (the boards' .kh): framed key caps, joiners between them, and a
// label saying what they do. `keys` lists the caps and joiners in order; a joiner is "+" or "/". A hint
// with no keys is a note (the weather credit, what the Stats tab polls): plain small text, not a label.
// Given less than its width, the label elides.
Item {
    id: root

    property var keys: []
    property string label: ""
    readonly property bool note: keys.length === 0

    implicitWidth: caps.implicitWidth + (note ? noteText.implicitWidth : labelText.implicitWidth + 5)
    implicitHeight: 20

    Row {
        id: caps
        height: parent.height
        spacing: 4
        rightPadding: root.note ? 0 : 4

        Repeater {
            model: root.keys

            Item {
                id: part
                required property string modelData
                readonly property bool joiner: modelData === "+" || modelData === "/"

                implicitWidth: joiner ? joinText.implicitWidth + 2 : Math.max(22, capText.implicitWidth + 12)
                implicitHeight: 20

                Rectangle {
                    visible: !part.joiner
                    anchors.fill: parent
                    color: Neon.void1
                    border.width: 1
                    border.color: Neon.line2
                }

                Line {
                    id: capText
                    visible: !part.joiner
                    anchors.centerIn: parent
                    text: part.modelData
                    font.family: Type.mono
                    font.pixelSize: 11
                    color: Neon.ink2
                }

                Line {
                    id: joinText
                    visible: part.joiner
                    anchors.centerIn: parent
                    text: part.modelData
                    font.family: Type.mono
                    font.pixelSize: 12
                    color: Neon.ink3
                }
            }
        }
    }

    Lbl {
        id: labelText
        visible: !root.note
        x: caps.width + 5
        width: Math.max(0, root.width - x)
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        tone: "ink"
    }

    Words {
        id: noteText
        visible: root.note
        width: root.width
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: root.label
        size: 12
        color: Neon.ink3
    }
}
