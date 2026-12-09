pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.ui as Ui
import qs.themes.cyberpunk.shell.kit

// The Undo bar after a change that can be taken back, drawn on the base SnackbarState, which keeps its
// timing: a void plate with a red frame, UNDO, the offer's text and Undo; it slides and fades in [motion 4].
Ui.SnackbarState {
    id: root

    undoButton: undoButtonItem
    onUpChanged: {
        appear.stop();
        if (up && !reducedMotion) {
            appear.start();
        } else {
            opacity = 1;
            shift.y = 0;
        }
    }
    implicitWidth: 420
    implicitHeight: bar.implicitHeight + 14
    transform: Translate {
        id: shift
    }

    ParallelAnimation {
        id: appear
        NumberAnimation {
            target: root
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.rowFade
            easing.type: Motion.panelFadeEasing
        }
        NumberAnimation {
            target: shift
            property: "y"
            from: Motion.panelTravel
            to: 0
            duration: Motion.rowIn
            easing.type: Motion.panelEasing
        }
    }

    CutFrame {
        anchors.fill: parent
        cut: 10
        cutBottomLeft: true
        fill: Neon.void1
        border: Neon.line
    }

    RowLayout {
        id: bar
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 10
        spacing: 10

        Lbl {
            text: "UNDO"
        }

        Prose {
            Layout.fillWidth: true
            text: root.offer?.text ?? ""
            color: Neon.ink
            maximumLineCount: 2
            wrapMode: Text.Wrap
            Accessible.ignored: true
        }

        Ui.TextButton {
            id: undoButtonItem
            text: "Undo"
            onClicked: root.undo()
        }
    }
}
