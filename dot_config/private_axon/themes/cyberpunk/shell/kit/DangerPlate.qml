pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.themes.cyberpunk.shell.kit

// A failure inside a panel (Sweep board .err .plate): the red plate cut at the bottom right with a
// glitched heading, the detail in mono and, when `note` is set, a glyph and a label under it; one band
// of the plate is knocked sideways, the frozen frame of a compromised state [motion 19-21].
Item {
    id: root

    property string heading
    property string detail
    property string noteGlyph
    property string note

    implicitWidth: column.implicitWidth + 24
    implicitHeight: plate.height

    CutFrame {
        id: plate
        width: root.width
        height: column.implicitHeight + 18
        cut: 9
        cutTopRight: false
        cutBottomRight: true
        borderWidth: 0
        fill: Neon.redHi

        ColumnLayout {
            id: column
            x: 12
            y: 9
            width: plate.width - 24
            spacing: 6

            PlateHeading {
                objectName: "plateHeading"
                text: root.heading
                font.family: Type.deco
                font.weight: Font.Bold
                font.pixelSize: 13
                font.letterSpacing: Type.tracking(0.14, 13)
                font.capitalization: Font.AllUppercase
            }

            Text {
                objectName: "plateDetail"
                Layout.fillWidth: true
                visible: root.detail !== ""
                text: root.detail
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                font.family: Type.mono
                font.pixelSize: 12
                color: Neon.void0
            }

            Row {
                visible: root.note !== ""
                spacing: 8

                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.noteGlyph !== ""
                    name: root.noteGlyph
                    font.pixelSize: 14
                    color: Neon.void0
                }

                Lbl {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.note
                    onPlate: true
                }
            }
        }
    }

    ShaderEffectSource {
        objectName: "glitchBand"
        sourceItem: plate
        x: 6
        y: Math.round(plate.height * 0.38)
        width: plate.width
        height: Math.round(plate.height * 0.18)
        sourceRect: Qt.rect(0, y, width, height)
    }
}
