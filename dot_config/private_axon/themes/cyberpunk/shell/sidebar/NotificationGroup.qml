pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.lib.axon
import qs.lib.topics
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// The notifications of one app (Sidebar board .grp): its avatar, the app in a red label with the age of
// its newest, and the unfold button with the count. Folded it shows the newest two as one line each,
// the summary in bold before the body, the older one quieter, and a critical one as the danger plate;
// unfolded every notification is a card of its own (NotificationItem). The button or a right click
// unfolds it; dragged right past the threshold, or flicked, the group slides out and each of its
// notifications is dismissed, and a middle click does the same at once. The calls are lib/ui
// NotificationGroup's.
MouseArea {
    id: root

    required property var group // a value of Notifications.groupsByAppName
    required property int index
    property bool unfolded: false
    property real dragConfirmThreshold: 70
    readonly property var notifications: group?.notifications ?? []
    readonly property int count: notifications.length
    readonly property var newest: notifications[count - 1] ?? null
    readonly property var shown: notifications.slice().reverse().slice(0, 2)

    implicitHeight: content.implicitHeight + 22
    hoverEnabled: true

    function dismissWithAnimation() {
        content.x = content.x; // keeps where the drag left it
        leave.start();
    }

    function toggleUnfolded() {
        unfolded = !unfolded;
    }

    // The row comes in [motion 5]: it slides 12 px from the right over 0.3 s, Quintic EaseOut, and fades in
    // over 0.25 s, linear.
    function enter() {
        content.opacity = 0;
        content.x = Motion.panelTravel;
        appear.restart();
    }

    ParallelAnimation {
        id: appear
        NumberAnimation {
            target: content
            property: "x"
            to: 0
            duration: Motion.rowIn
            easing.type: Motion.panelEasing
        }
        NumberAnimation {
            target: content
            property: "opacity"
            to: 1
            duration: Motion.rowFade
        }
    }

    SequentialAnimation {
        id: leave

        ParallelAnimation {
            NumberAnimation {
                target: content
                property: "x"
                to: root.width
                duration: Motion.close
                easing.type: Motion.closeEasing
            }
            NumberAnimation {
                target: content
                property: "opacity"
                to: 0
                duration: Motion.close
            }
        }

        ScriptAction {
            script: root.notifications.forEach(row => Notifications.dismiss(row.notificationId))
        }
    }

    DragArea {
        id: dragArea
        anchors.fill: parent
        interactive: !root.unfolded
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.toggleUnfolded();
            else if (mouse.button === Qt.MiddleButton)
                root.dismissWithAnimation();
        }
        onDragReleased: diffX => {
            if (dragArea.throwsRight(diffX, root.dragConfirmThreshold)) {
                root.dismissWithAnimation();
                return;
            }
            dragArea.resetDrag();
        }
    }

    Rectangle {
        visible: root.index > 0
        width: parent.width
        height: 1
        color: Neon.line2
    }

    RowLayout {
        id: content

        x: Math.max(0, dragArea.dragDiffX)
        y: 11
        width: parent.width
        spacing: 12

        Behavior on x {
            enabled: !dragArea.dragging && !leave.running && !appear.running
            NumberAnimation {
                duration: Motion.hover
                easing.type: Motion.hoverEasing
            }
        }

        // The app's icon, the notification's image when the group holds one (the app's icon then a badge
        // on it), or a symbol its summary suggests, red-hi for a critical one.
        Item {
            id: avatar

            readonly property string image: root.count === 1 ? root.notifications[0].image : ""
            readonly property string themeIcon: (root.group?.appIcon ?? "") !== "" ? Quickshell.iconPath(root.group.appIcon, true) : ""
            readonly property bool critical: root.newest?.urgency === "critical"

            objectName: "avatar"
            Layout.alignment: Qt.AlignTop
            implicitWidth: 36
            implicitHeight: 36

            CutFrame {
                anchors.fill: parent
                visible: avatar.image === ""
                cutTopRight: false
                cutBottomRight: true
                cut: 6
                borderWidth: 0
                fill: Neon.void2
            }

            Glyph {
                anchors.centerIn: parent
                visible: avatar.image === "" && avatar.themeIcon === ""
                name: avatar.critical && DomainScripts.notificationUtils.findSuitableMaterialSymbol(root.newest?.summary) === "chat" ? "release_alert" : DomainScripts.notificationUtils.findSuitableMaterialSymbol(root.newest?.summary)
                font.pixelSize: 20
                color: avatar.critical ? Neon.redHi : Neon.ink2
            }

            IconImage {
                anchors.centerIn: parent
                visible: avatar.image === "" && avatar.themeIcon !== ""
                implicitSize: 22
                source: avatar.themeIcon
            }

            Image {
                anchors.fill: parent
                visible: avatar.image !== ""
                source: avatar.image
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: width
                sourceSize.height: height
            }

            Item {
                objectName: "badge"
                x: parent.width - 13
                y: parent.height - 13
                width: 18
                height: 18
                visible: avatar.image !== "" && avatar.themeIcon !== ""

                Rectangle {
                    anchors.fill: parent
                    color: Neon.void0
                    border.width: 1
                    border.color: Neon.line2
                }

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 12
                    source: avatar.themeIcon
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: root.unfolded ? 7 : 5

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: -4
                Layout.bottomMargin: -2
                Layout.minimumHeight: 28
                spacing: 10

                Lbl {
                    objectName: "app"
                    Layout.maximumWidth: 180
                    text: root.group?.appName ?? ""
                }

                Line {
                    objectName: "time"
                    text: DomainScripts.notificationUtils.friendlyTime(root.group?.time, Axon.now || Date.now()).toUpperCase()
                    font.family: Type.mono
                    font.pixelSize: 11
                    font.letterSpacing: Type.tracking(0.04, 11)
                    color: Neon.ink3
                }

                Item {
                    Layout.fillWidth: true
                }

                GlyphButton {
                    objectName: "unfold"
                    implicitHeight: 28
                    figure: root.count > 1 ? root.count : ""
                    symbol: root.unfolded ? "keyboard_arrow_up" : "keyboard_arrow_down"
                    Accessible.name: root.unfolded ? "Fold" : "Unfold"
                    onClicked: root.toggleUnfolded()

                    Hint {
                        tip: "Right-clicking a group also unfolds it"
                    }
                }
            }

            Repeater {
                model: root.unfolded ? [] : root.shown

                Item {
                    id: folded

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    implicitHeight: modelData.urgency === "critical" ? plateColumn.implicitHeight + 17 : line.implicitHeight

                    // ii's folded line: the summary in bold, then the body on the same line.
                    RowLayout {
                        id: line
                        objectName: "foldedLine"
                        width: parent.width
                        visible: folded.modelData.urgency !== "critical"
                        spacing: 7

                        Words {
                            objectName: "foldedSummary"
                            Layout.maximumWidth: 0.6 * line.width
                            text: folded.modelData.summary
                            size: 14
                            font.weight: Font.Bold
                            font.letterSpacing: Type.tracking(0.01, 14)
                            color: folded.index > 0 ? Neon.ink3 : Neon.ink
                        }

                        Words {
                            objectName: "foldedBody"
                            Layout.fillWidth: true
                            text: folded.modelData.body.replace(/\s*\n\s*/g, " ")
                            size: 14
                            font.weight: Font.Medium
                            font.letterSpacing: 0
                            color: folded.index > 0 ? Neon.ink3 : Neon.ink2
                        }
                    }

                    CutFrame {
                        id: plate
                        objectName: "criticalPlate"
                        anchors.fill: parent
                        visible: folded.modelData.urgency === "critical"
                        cutTopRight: false
                        cutBottomRight: true
                        cut: 8
                        borderWidth: 0
                        fill: Neon.redHi

                        Column {
                            id: plateColumn
                            x: 10
                            y: 8
                            width: parent.width - 20
                            spacing: 5

                            Row {
                                spacing: 8

                                Glyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "warning"
                                    fill: 1
                                    font.pixelSize: 16
                                    color: Neon.void0
                                }

                                Lbl {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "CRITICAL"
                                    onPlate: true
                                }
                            }

                            Words {
                                width: parent.width
                                text: folded.modelData.summary
                                size: 15
                                font.weight: Font.Bold
                                font.letterSpacing: 0
                                color: Neon.void0
                            }

                            Words {
                                width: parent.width
                                visible: text !== ""
                                text: folded.modelData.body.replace(/\s*\n\s*/g, " ")
                                size: 14
                                font.letterSpacing: 0
                                color: Neon.void0
                            }
                        }
                    }
                }
            }

            Repeater {
                model: root.unfolded ? root.notifications.slice().reverse() : []

                NotificationItem {
                    required property var modelData

                    Layout.fillWidth: true
                    notification: modelData
                }
            }
        }
    }
}
