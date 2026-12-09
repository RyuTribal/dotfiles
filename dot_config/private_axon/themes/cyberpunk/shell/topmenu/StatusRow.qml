pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.theme
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// The one line under a view for a status, a refusal or a source's trouble (base StatusLine), in the
// boards' terms: a tag naming its kind, then the text, then an optional action. info is quiet ink, warn
// a red outline, error a danger plate whose word glitches, the one place the theme does [motion 19-21].
// The text is content: it selects and copies, so an error can go into a search. An empty message takes
// no room.
Item {
    id: root

    property string text: ""
    property string kind: "info" // "info", "warn" or "error"
    property string actionText: ""
    readonly property alias actionButton: actionButton

    signal action

    visible: text !== ""
    implicitHeight: visible ? Math.max(28, line.implicitHeight + 12) : 0
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    CutFrame {
        anchors.fill: parent
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: Theme.faded(Neon.void1, 0.6)
        border: root.kind === "error" ? Neon.red : Neon.line2
    }

    RowLayout {
        id: line
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: tagWord.implicitWidth + 10
            implicitHeight: 15

            Rectangle {
                anchors.fill: parent
                color: root.kind === "error" ? Neon.redHi : "transparent"
                border.width: root.kind === "warn" ? 1 : 0
                border.color: Neon.red
            }

            Lbl {
                id: tagWord
                visible: root.kind !== "error"
                anchors.centerIn: parent
                text: root.kind === "warn" ? "WARN" : "INFO"
                tone: root.kind === "warn" ? "red" : "ink"
            }

            Glitch {
                visible: root.kind === "error"
                anchors.centerIn: parent
                text: "ERROR"
                colour: Neon.void0
                font.family: Type.deco
                font.weight: Font.DemiBold
                font.pixelSize: 9
                font.letterSpacing: Type.tracking(0.22, 9)
            }
        }

        ContentText {
            objectName: "statusText"
            Layout.fillWidth: true
            Layout.topMargin: 6
            Layout.bottomMargin: 6
            content: root.text
            wrapMode: Text.Wrap
            color: root.kind === "error" ? Neon.redHi : root.kind === "warn" ? Neon.ink : Neon.ink2
            font.family: Type.ui
            font.weight: Font.DemiBold
            font.pixelSize: 13
            Accessible.ignored: true
        }

        TextButton {
            id: actionButton
            visible: root.actionText !== ""
            variant: "link"
            text: root.actionText
            onClicked: root.action()
        }
    }
}
