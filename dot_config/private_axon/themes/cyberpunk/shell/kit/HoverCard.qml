import QtQuick
import QtQuick.Layouts

// A readout's card under the rail (Rail board .hc): a panel cut at the top right and bottom left holding
// a kicker label, a title in Orbitron, a rule, the card's own rows, and, when `hint` is set, a footer
// naming what a left click does. `hot` draws its border and tether red, for a danger state.
Hanger {
    id: root

    property string kicker
    property string kickerTone: "red"
    property string title
    property string titleGlyph
    property string hint
    property real minWidth: 0
    default property alias rows: rowsColumn.data

    accent: heading
    content: CutFrame {
        id: card
        objectName: "hoverCard"
        width: Math.max(root.minWidth, column.implicitWidth + 28)
        height: column.implicitHeight + 23
        cut: 14
        cutTopRight: true
        cutBottomLeft: true
        border: root.hot ? Neon.red : Neon.line

        ColumnLayout {
            id: column
            x: 14
            y: 11
            width: card.width - 28
            spacing: 0

            Column {
                id: heading
                Layout.fillWidth: true
                spacing: 6

                Lbl {
                    objectName: "cardKicker"
                    text: root.kicker
                    tone: root.kickerTone
                }

                Row {
                    spacing: 6

                    Glyph {
                        visible: root.titleGlyph !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        name: root.titleGlyph
                        font.pixelSize: 15
                        color: Neon.red
                    }

                    Line {
                        objectName: "cardTitle"
                        text: root.title
                        textFormat: Text.PlainText
                        font.family: Type.deco
                        font.weight: Font.Bold
                        font.pixelSize: 14
                        font.letterSpacing: Type.tracking(0.16, 14)
                        font.capitalization: Font.AllUppercase
                        color: Neon.red
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 9
                implicitHeight: 1
                color: Neon.line
            }

            ColumnLayout {
                id: rowsColumn
                objectName: "cardRows"
                Layout.fillWidth: true
                Layout.topMargin: 10
                spacing: 7
            }

            CardFoot {
                visible: root.hint !== ""
                Layout.fillWidth: true
                Layout.topMargin: 11
                text: root.hint
            }
        }
    }
}
