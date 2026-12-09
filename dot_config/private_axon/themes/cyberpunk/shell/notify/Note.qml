// One notification of an unfolded group (Notifications board .item): its summary and age over the whole
// body, selectable with its links live, and two columns of buttons under it: Close dismisses it, each of
// its actions is invoked through axon, and Copy puts the body on the clipboard, saying Copied or why it
// could not for a moment. Dragged right past the threshold, or flicked, it slides off and is dismissed; a
// middle click dismisses it at once. On a danger plate its ink is void.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.topics
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

Item {
    id: root

    required property var notification // a row of Notifications.list
    property bool onPlate: false
    property real dragConfirmThreshold: 70
    readonly property string body: DomainScripts.notificationUtils.shownBody(notification.body, notification.appName || notification.summary)
    readonly property color ink: onPlate ? Neon.void0 : Neon.ink
    readonly property color ink2: onPlate ? Neon.void0 : Neon.ink2
    // The look of its buttons: void ones on a critical plate.
    readonly property var buttonLook: ({
            compact: true,
            tone: onPlate ? "plate" : "quiet"
        })

    implicitHeight: frame.height

    function dismissWithAnimation() {
        frame.x = frame.x; // keeps where the drag left it
        leave.start();
    }

    SequentialAnimation {
        id: leave

        NumberAnimation {
            target: frame
            property: "x"
            to: root.width
            duration: Motion.close
            easing.type: Motion.closeEasing
        }

        ScriptAction {
            script: Notifications.dismiss(root.notification.notificationId)
        }
    }

    DragArea {
        id: dragArea
        anchors.fill: root
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                root.dismissWithAnimation();
        }
        onDragReleased: diffX => {
            if (dragArea.throwsRight(diffX, root.dragConfirmThreshold))
                root.dismissWithAnimation();
            else
                dragArea.resetDrag();
        }
    }

    CutFrame {
        id: frame

        x: Math.max(0, dragArea.dragDiffX)
        width: root.width
        height: content.implicitHeight + 17
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: root.onPlate ? "transparent" : Qt.alpha(Neon.void2, 0.6)
        border: root.onPlate ? Qt.alpha(Neon.void0, 0.35) : Neon.line2

        Behavior on x {
            enabled: !dragArea.dragging && !leave.running
            NumberAnimation {
                duration: Motion.hover
                easing.type: Motion.hoverEasing
            }
        }

        ColumnLayout {
            id: content

            x: 10
            y: 8
            width: parent.width - 20
            spacing: 4

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text {
                    objectName: "summary"
                    Layout.fillWidth: true
                    text: root.notification.summary
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Type.ui
                    font.weight: Font.Bold
                    font.pixelSize: 14
                    color: root.ink
                }

                Line {
                    objectName: "age"
                    text: DomainScripts.notificationUtils.friendlyTime(root.notification.time, Axon.now || Date.now()).toUpperCase()
                    font.family: Type.mono
                    font.pixelSize: 11
                    color: root.onPlate ? Neon.void0 : Neon.ink3
                }
            }

            ContentText {
                objectName: "body"
                visible: root.body !== ""
                Layout.fillWidth: true
                content: root.body
                rich: true
                wrapMode: TextEdit.Wrap
                color: root.ink2
                selectionColor: Neon.redFill
                selectedTextColor: Neon.ink
                font.family: Type.ui
                font.weight: Font.Medium
                font.pixelSize: 14
            }

            GridLayout {
                objectName: "actions"
                Layout.fillWidth: true
                Layout.topMargin: 4
                columns: 2
                columnSpacing: 6
                rowSpacing: 6

                TextButton {
                    objectName: "close"
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    look: root.buttonLook
                    horizontalAlignment: Text.AlignHCenter
                    text: "Close"
                    symbol: "close"
                    needsAxon: true
                    onClicked: root.dismissWithAnimation()
                }

                Repeater {
                    model: root.notification.actions

                    TextButton {
                        required property var modelData

                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        look: root.buttonLook
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.text
                        needsAxon: true
                        onClicked: Notifications.invokeAction(root.notification.notificationId, modelData.identifier)
                    }
                }

                TextButton {
                    id: copy

                    property string reason // why the last copy was refused, shown for a moment

                    objectName: "copy"
                    visible: root.notification.body !== ""
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    look: root.buttonLook
                    horizontalAlignment: Text.AlignHCenter
                    symbol: "content_copy"
                    text: reason !== "" ? reason : symbol === "inventory" ? "Copied" : "Copy"
                    needsAxon: true
                    onClicked: Axon.call("clipboard.set_text", {
                        text: root.notification.body
                    }, copy, reply => {
                        copy.symbol = reply.ok ? "inventory" : "error";
                        copy.reason = reply.ok ? "" : DomainScripts.clipboard.refusalText(reply.error?.code ?? "", reply.error?.message ?? "");
                        copied.restart();
                    })

                    Timer {
                        id: copied
                        interval: 1500
                        onTriggered: {
                            copy.symbol = "content_copy";
                            copy.reason = "";
                        }
                    }
                }
            }
        }
    }
}
