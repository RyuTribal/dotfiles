pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// A field for a secret in the cyberpunk look (SidebarDialogs board .field): mono dots on the first void,
// a frame cut at the bottom right that is the second line at rest and the hot red with focus, a red-hi
// caret, and `hint` at its right end ("ENTER TO CONNECT"). It is lib/ui's PasswordField underneath, so
// it shows dots and keeps what is typed out of input-method history.
PasswordField {
    id: root

    property string hint

    implicitHeight: 38
    color: Neon.ink
    placeholderTextColor: Neon.ink3
    selectionColor: Neon.redFill
    selectedTextColor: Neon.ink
    font.family: activeFocus || text !== "" ? Type.mono : Type.ui
    font.pixelSize: 15
    font.letterSpacing: text !== "" ? Type.tracking(0.18, 15) : 0
    leftPadding: 10
    rightPadding: hintLine.visible ? hintLine.implicitWidth + 20 : 10
    topPadding: 0
    bottomPadding: 0
    verticalAlignment: TextInput.AlignVCenter

    background: CutFrame {
        implicitWidth: 120
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: Neon.void1
        border: root.activeFocus ? Neon.redHi : Neon.line2
    }

    cursorDelegate: Rectangle {
        width: 2
        color: Neon.redHi
        visible: root.cursorVisible
    }

    Line {
        id: hintLine
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: root.hint !== "" && root.width > 220
        text: root.hint
        font.family: Type.mono
        font.pixelSize: 11
        font.capitalization: Font.AllUppercase
        color: Neon.ink3
    }
}
