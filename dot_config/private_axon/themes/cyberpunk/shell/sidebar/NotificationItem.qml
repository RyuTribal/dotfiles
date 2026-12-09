pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.theme
import qs.lib.topics
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// One notification of an unfolded group (Sidebar board .item): a frame cut at the bottom right with the
// summary and its age, the whole body, selectable with its links live, and its buttons two to a row:
// Close, each of the app's actions, and Copy, which puts the body on the clipboard and says for a moment
// whether it took. A critical one is the danger plate, void ink on the hot red. Dragged right past the
// threshold, or flicked, it slides out and is dismissed; a middle click dismisses it at once. The calls
// are lib/ui NotificationCard's.
Item {
    id: root

    required property var notification // a row of Notifications.list
    property real dragConfirmThreshold: 70
    readonly property bool critical: notification.urgency === "critical"
    readonly property string body: DomainScripts.notificationUtils.shownBody(notification.body, notification.appName || notification.summary)
    readonly property color ink: critical ? Neon.void0 : Neon.ink
    // The look of its buttons: void ones on the critical plate.
    readonly property var buttonLook: ({
            compact: true,
            tone: critical ? "plate" : "quiet"
        })

    implicitHeight: card.implicitHeight

    function dismissWithAnimation() {
        card.x = card.x; // keeps where the drag left it
        leave.start();
    }

    SequentialAnimation {
        id: leave

        ParallelAnimation {
            NumberAnimation {
                target: card
                property: "x"
                to: root.width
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

        ScriptAction {
            script: Notifications.dismiss(root.notification.notificationId)
        }
    }

    DragArea {
        id: dragArea
        anchors.fill: parent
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
        id: card

        x: Math.max(0, dragArea.dragDiffX)
        width: parent.width
        implicitHeight: content.implicitHeight + 17
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: root.critical ? Neon.redHi : Theme.faded(Neon.void2, 0.6)
        border: root.critical ? Neon.redHi : Neon.line2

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
                visible: root.critical
                spacing: 8

                Glyph {
                    name: "warning"
                    fill: 1
                    font.pixelSize: 16
                    color: Neon.void0
                }

                Lbl {
                    text: "CRITICAL"
                    onPlate: true
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Words {
                    objectName: "summary"
                    Layout.fillWidth: true
                    text: root.notification.summary
                    size: 14
                    font.weight: Font.Bold
                    font.letterSpacing: 0
                    color: root.ink
                }

                Line {
                    text: DomainScripts.notificationUtils.friendlyTime(root.notification.time, Axon.now || Date.now()).toUpperCase()
                    font.family: Type.mono
                    font.pixelSize: 11
                    color: root.critical ? Neon.void0 : Neon.ink3
                }
            }

            ContentText {
                objectName: "body"
                Layout.fillWidth: true
                visible: root.body !== ""
                content: root.body
                rich: true
                wrapMode: TextEdit.Wrap
                color: root.critical ? Neon.void0 : Neon.ink2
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
                uniformCellWidths: true

                TextButton {
                    objectName: "close"
                    Layout.fillWidth: true
                    look: root.buttonLook
                    horizontalAlignment: Text.AlignHCenter
                    symbol: "close"
                    text: "Close"
                    needsAxon: true
                    onClicked: root.dismissWithAnimation()

                    Hint {}
                }

                Repeater {
                    model: root.notification.actions

                    TextButton {
                        required property var modelData

                        Layout.fillWidth: true
                        look: root.buttonLook
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData.text
                        needsAxon: true
                        onClicked: Notifications.invokeAction(root.notification.notificationId, modelData.identifier)

                        Hint {}
                    }
                }

                TextButton {
                    id: copy

                    property string reason // why the last copy was refused, shown for a moment

                    objectName: "copy"
                    Layout.fillWidth: true
                    visible: root.notification.body !== ""
                    look: root.buttonLook
                    horizontalAlignment: Text.AlignHCenter
                    symbol: "content_copy"
                    text: "Copy"
                    needsAxon: true
                    onClicked: Axon.call("clipboard.set_text", {
                        text: root.notification.body
                    }, copy, reply => {
                        copy.symbol = reply.ok ? "inventory" : "error";
                        copy.reason = reply.ok ? "" : DomainScripts.clipboard.refusalText(reply.error?.code ?? "", reply.error?.message ?? "");
                        copy.text = reply.ok ? "Copied" : copy.reason;
                        copied.restart();
                    })

                    Timer {
                        id: copied
                        interval: 1500
                        onTriggered: {
                            copy.symbol = "content_copy";
                            copy.reason = "";
                            copy.text = "Copy";
                        }
                    }
                }
            }
        }
    }
}
