pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// One section of binds (Cheatsheet board .sh and .kg): its name in red Orbitron on a rule that runs to
// its count, then the binds, keys on the left and what each does on the right, wrapped at `commentWidth`.
ColumnLayout {
    id: root

    required property var modelData
    property real commentWidth: 230

    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        Line {
            objectName: "sectionTitle"
            text: root.modelData.name
            textFormat: Text.PlainText
            font.family: Type.deco
            font.weight: Font.Bold
            font.pixelSize: 12
            font.letterSpacing: Type.tracking(0.2, 12)
            font.capitalization: Font.AllUppercase
            color: Neon.red
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.minimumWidth: 16
            implicitHeight: 1
            color: Neon.line2
        }

        Line {
            objectName: "sectionCount"
            text: String(root.modelData.rows.length).padStart(2, "0")
            font.family: Type.mono
            font.pixelSize: 11
            color: Neon.ink3
        }
    }

    GridLayout {
        columns: 2
        columnSpacing: 14
        rowSpacing: 7

        Repeater {
            model: root.modelData.rows

            Item {
                id: bind

                required property var modelData
                required property int index

                Layout.row: index
                Layout.column: 0
                Layout.minimumHeight: 21
                implicitWidth: combo.implicitWidth
                implicitHeight: combo.implicitHeight

                Combo {
                    id: combo
                    anchors.verticalCenter: parent.verticalCenter
                    modelData: bind.modelData
                }
            }
        }

        Repeater {
            model: root.modelData.rows

            ContentText {
                required property var modelData
                required property int index

                objectName: "comment"
                Layout.row: index
                Layout.column: 1
                Layout.maximumWidth: root.commentWidth
                Layout.alignment: Qt.AlignVCenter
                content: modelData.comment
                wrapMode: TextEdit.Wrap
                color: Neon.ink2
                selectionColor: Neon.redLo
                selectedTextColor: Neon.ink
                font.family: Type.ui
                font.weight: Font.Medium
                font.pixelSize: 14
                font.letterSpacing: Type.tracking(0.01, 14)
            }
        }
    }
}
