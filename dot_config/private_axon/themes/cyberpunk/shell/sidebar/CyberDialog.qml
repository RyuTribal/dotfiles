import QtQuick
import QtQuick.Layouts
import qs.themes.cyberpunk.shell.kit

// A dialog drawn inside the sidebar (SidebarDialogs board .dlg): the scrim over the sidebar and a void
// card cut at the top right and bottom left with a red-mid border, its title in Orbitron red, a line
// under the title (`header`), its own column, and a footer row of `buttons` over a red line. While `show`
// holds it slides down 12 px and fades in with the title stuttering on [motion 4, 7]; it closes fast
// [9]. `fill` makes the card as tall as the sidebar allows (a list), else it takes its content's height.
// A press on the scrim or Esc asks to dismiss.
Item {
    id: root

    property bool show: false
    property string title
    property bool fill: true
    default property alias contents: column.data
    property alias header: headerColumn.data
    property alias buttons: buttonRow.data
    readonly property real fitHeight: layout.implicitHeight

    signal dismiss

    visible: show || leave.running
    Keys.onPressed: event => {
        if (event.key !== Qt.Key_Escape)
            return;
        root.dismiss();
        event.accepted = true;
    }
    Component.onCompleted: {
        if (show)
            enter.start();
    }
    onShowChanged: {
        if (show) {
            leave.stop();
            enter.restart();
        } else {
            enter.stop();
            leave.restart();
        }
    }

    Rectangle {
        objectName: "scrim"
        anchors.fill: parent
        color: Neon.scrim
        opacity: card.opacity
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPressed: root.dismiss()
    }

    CutFrame {
        id: card

        objectName: "dialogCard"
        x: 26
        y: 24
        width: root.width - 52
        height: root.fill ? root.height - 48 : Math.min(root.height - 48, root.fitHeight)
        opacity: 0
        cut: 16
        cutTopRight: true
        cutBottomLeft: true
        fill: Neon.void0
        border: Neon.redMid
        transform: Translate {
            id: shift
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            hoverEnabled: true
        }

        ColumnLayout {
            id: layout
            anchors.fill: parent
            spacing: 0

            ColumnLayout {
                Layout.fillWidth: true
                Layout.margins: 18
                Layout.topMargin: 16
                Layout.bottomMargin: 12
                spacing: 10

                Line {
                    id: titleLine
                    objectName: "dialogTitle"
                    Layout.fillWidth: true
                    visible: root.title !== ""
                    text: root.title
                    font.family: Type.deco
                    font.weight: Font.Bold
                    font.pixelSize: 15
                    font.letterSpacing: Type.tracking(0.16, 15)
                    font.capitalization: Font.AllUppercase
                    color: Neon.red
                    elide: Text.ElideRight
                    Accessible.role: Accessible.Heading
                }

                ColumnLayout {
                    id: headerColumn
                    Layout.fillWidth: true
                    spacing: 8
                }
            }

            ColumnLayout {
                id: column
                Layout.fillWidth: true
                Layout.fillHeight: root.fill
                spacing: 0
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Neon.line
                visible: buttonRow.children.length > 0
            }

            RowLayout {
                id: buttonRow
                Layout.fillWidth: true
                Layout.margins: 18
                Layout.topMargin: 14
                Layout.bottomMargin: 16
                visible: children.length > 0
                spacing: 8
            }
        }
    }

    ParallelAnimation {
        id: enter
        NumberAnimation {
            target: shift
            property: "y"
            from: -Motion.panelTravel
            to: 0
            duration: Motion.panelIn
            easing.type: Motion.panelEasing
        }
        NumberAnimation {
            target: card
            property: "opacity"
            to: 1
            duration: Motion.panelIn
            easing.type: Motion.panelFadeEasing
        }
        Stutter {
            target: titleLine
        }
    }

    ParallelAnimation {
        id: leave
        NumberAnimation {
            target: shift
            property: "y"
            to: -Motion.panelTravel
            duration: Motion.close
            easing.type: Motion.closeEasing
        }
        NumberAnimation {
            target: card
            property: "opacity"
            to: 0
            duration: Motion.close
        }
    }
}
