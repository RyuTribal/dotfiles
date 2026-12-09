import QtQuick

// An icon's tip under the rail (Rail board .tip): a label and its value in a small panel cut at the
// bottom right, 26 px tall, after the tooltip delay [motion 12].
Hanger {
    id: root

    property string label
    property string value

    tip: true

    CutFrame {
        objectName: "tipPanel"
        width: row.implicitWidth + 20
        height: 26
        cut: 8
        cutTopRight: false
        cutBottomRight: true

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 8

            Lbl {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.label !== ""
                text: root.label
            }

            Line {
                objectName: "tipValue"
                anchors.verticalCenter: parent.verticalCenter
                text: root.value
                textFormat: Text.PlainText
                font.family: Type.mono
                font.pixelSize: 14
                color: Neon.ink
            }
        }
    }
}
