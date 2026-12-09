pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.lib.theme
import qs.lib.ui
import qs.surfaces.lock as Base
import qs.themes.cyberpunk.shell.kit

// The password field of the access terminal (Lock board .field): 52 px, cut at the bottom right, a hot
// red border with the red glow, an AUTH KEY label, then a square per typed character and a cyan caret.
// The typing goes to the shell's PasswordField, held unseen, so the field keeps its password echo and
// input-method hints; the text is the lock's, shared by every screen, and is wired as the base lock
// wires it: Enter tries it, Esc clears it. Empty, it says what the base lock's placeholder says, in the
// hot red after a failure. While PAM checks it, the field dims and says VERIFYING.
Item {
    id: root

    required property Base.Lock context
    readonly property bool failed: context.showFailure && input.text === ""
    readonly property int maskShown: 32 // squares drawn at most

    function focusField() {
        input.forceActiveFocus();
    }

    implicitHeight: 52

    Connections {
        target: root.context

        function onCurrentTextChanged() {
            if (input.text !== root.context.currentText)
                input.text = root.context.currentText;
        }
    }

    PasswordField {
        id: input
        objectName: "password"
        width: 1
        height: 1
        opacity: 0
        enabled: !root.context.unlockInProgress
        placeholderText: root.context.showFailure ? "Incorrect password" : "Enter password"
        onTextEdited: root.context.currentText = text
        onAccepted: root.context.tryUnlock()
        Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
        Keys.onEscapePressed: root.context.currentText = ""
    }

    // The field's glow (Lock board .field-wrap.glow, an 8 px red drop shadow), cyan while PAM checks it.
    RectangularShadow {
        anchors.fill: parent
        color: root.context.unlockInProgress ? Neon.cyFill : Neon.redGlow
        blur: 10
    }

    CutFrame {
        anchors.fill: parent
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: Theme.faded(Neon.void0, 0.85)
        border: root.context.unlockInProgress ? Neon.cyMid : Neon.red
    }

    Item {
        id: key
        width: keyLabel.implicitWidth + 32
        height: parent.height

        Lbl {
            id: keyLabel
            anchors.centerIn: parent
            text: "AUTH KEY"
            color: Neon.redHi
        }

        VRule {
            anchors.right: parent.right
            y: 1
            height: parent.height - 2
        }
    }

    Row {
        objectName: "mask"
        anchors.left: key.right
        anchors.leftMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        opacity: root.context.unlockInProgress ? 0.5 : 1

        Repeater {
            model: Math.min(input.text.length, root.maskShown)

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 9
                height: 9
                color: Neon.ink
            }
        }

        Rectangle {
            objectName: "caret"
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 24
            color: Neon.cy
            visible: input.activeFocus && !root.context.unlockInProgress
        }

        Line {
            objectName: "placeholder"
            visible: input.text === ""
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 12
            text: input.placeholderText
            font.family: Type.ui
            font.weight: Font.DemiBold
            font.pixelSize: 19
            font.letterSpacing: Type.tracking(0.02, 19)
            color: root.failed ? Neon.redHi : Neon.ink3
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        KeyCap {
            objectName: "escHint"
            visible: input.text !== "" && !root.context.unlockInProgress
            anchors.verticalCenter: parent.verticalCenter
            text: "ESC"
        }

        Lbl {
            visible: input.text !== "" || root.context.unlockInProgress
            anchors.verticalCenter: parent.verticalCenter
            tone: root.context.unlockInProgress ? "cy" : "ink"
            text: root.context.unlockInProgress ? "VERIFYING" : "CLEAR"
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: root.focusField()
    }
}
