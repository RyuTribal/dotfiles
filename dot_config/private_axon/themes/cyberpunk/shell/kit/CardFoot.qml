import QtQuick

// A card's footer (Rail board .hc .ft): a rule of the second line colour, then the key that acts, LMB in
// a quiet key cap (cyber.css .key.frame), and what it does.
Item {
    id: root

    property string key: "LMB"
    property string text

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight + 10

    Rectangle {
        width: parent.width
        height: 1
        color: Neon.line2
    }

    Row {
        id: row
        y: 10
        spacing: 8

        CutFrame {
            width: Math.max(22, cap.implicitWidth + 12)
            height: 20
            cutTopRight: false
            fill: Neon.void1
            border: Neon.line2

            Line {
                id: cap
                anchors.centerIn: parent
                text: root.key
                font.family: Type.mono
                font.pixelSize: 11
                color: Neon.ink2
            }
        }

        Line {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            font.family: Type.ui
            font.weight: Font.DemiBold
            font.pixelSize: 12
            font.letterSpacing: Type.tracking(0.1, 12)
            font.capitalization: Font.AllUppercase
            color: Neon.ink3
        }
    }
}
