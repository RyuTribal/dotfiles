import QtQuick
import QtQuick.Layouts

// A section's head inside a card (Rail board .hc .sub): a rule of the second line colour, then a label.
ColumnLayout {
    id: root

    required property string label
    property string tone: "red"

    Layout.fillWidth: true
    Layout.topMargin: 4
    spacing: 9

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 1
        color: Neon.line2
    }

    Lbl {
        text: root.label
        tone: root.tone
    }
}
