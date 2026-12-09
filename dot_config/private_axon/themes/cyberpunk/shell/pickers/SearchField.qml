pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// The search box (WallpaperPicker board .search): 300 x 34 px, cut at the bottom right on the first ground
// with the second line round it, a search glyph and Rajdhani 500 14 px in the ink. It keeps the keyboard:
// up and down, and left and right while it is empty, are steps through what it searches; Enter accepts.
FocusScope {
    id: root

    property alias text: input.text
    property string placeholder

    signal step(int dx, int dy)
    signal accepted

    implicitWidth: 300
    implicitHeight: 34

    CutFrame {
        anchors.fill: parent
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: Neon.void1
        border: input.activeFocus ? Neon.redMid : Neon.line2
    }

    Glyph {
        id: glyph
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        font.pixelSize: 17
        color: Neon.ink3
    }

    TextInput {
        id: input
        objectName: "searchInput"
        anchors.left: glyph.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        focus: true
        clip: true
        font.family: Type.ui
        font.weight: Font.Medium
        font.pixelSize: 14
        font.letterSpacing: Type.tracking(0.02, 14)
        color: Neon.ink
        selectionColor: Neon.redLo
        selectedTextColor: Neon.ink
        cursorDelegate: Rectangle {
            width: 1
            color: Neon.red
            visible: input.cursorVisible
        }
        Keys.priority: Keys.BeforeItem
        Keys.onUpPressed: root.step(0, -1)
        Keys.onDownPressed: root.step(0, 1)
        Keys.onLeftPressed: event => {
            if (text !== "")
                event.accepted = false;
            else
                root.step(-1, 0);
        }
        Keys.onRightPressed: event => {
            if (text !== "")
                event.accepted = false;
            else
                root.step(1, 0);
        }
        onAccepted: root.accepted()

        Words {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: root.placeholder
            size: 14
            font.weight: Font.Medium
            color: Neon.ink3
        }
    }
}
