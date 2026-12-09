// The popups of one app (Notifications board .pop), newest first. Folded, a group of several shows its two
// newest as one line each, the older one in the third ink; a single notification shows its summary, up to
// three lines of its body and its own actions. Unfolded (the count button, or a right click) every
// notification is a framed item with its body, Close, its actions and Copy. A critical newest makes the
// group a red plate with its summary in the frozen glitch. Brackets grow round a new group, strobe and
// settle while the panel comes in under them [motion 13]; leaving, the panel goes at once and the
// brackets collapse to a line. Dragged right past the threshold, or flicked, the group leaves and each of
// its notifications is dismissed; a middle click does the same. The pointer over it holds its timers.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.topics
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

MouseArea {
    id: root

    required property var group // a value of Notifications.popupGroupsByAppName
    required property int index
    property bool unfolded: false
    property real dragConfirmThreshold: 70
    property bool listShown: true // a hidden list removes a group at once
    // The last group the model gave, kept while the group collapses after its app left the model.
    property var kept: null
    readonly property var notifications: kept?.notifications ?? []
    readonly property int count: notifications.length
    readonly property var newest: notifications[count - 1] ?? null
    readonly property bool critical: newest?.urgency === "critical"
    readonly property bool single: count === 1
    readonly property bool incoming: index === 0 && !critical
    readonly property bool imageShown: single && !unfolded && (newest?.image ?? "") !== ""
    // Set once the group is made, so its brackets grow; cleared as it leaves.
    property bool arrived: false
    property bool leaving: false

    implicitHeight: card.height
    onGroupChanged: {
        if (group)
            kept = group;
    }
    hoverEnabled: true
    onContainsMouseChanged: Notifications.holdPopups(notifications.map(row => row.notificationId), containsMouse)
    Component.onCompleted: {
        kept = group;
        arrived = true;
        (critical ? stutter : appear).start();
    }

    function toggleUnfolded() {
        unfolded = !unfolded;
    }

    function dismissWithAnimation() {
        card.x = card.x; // keeps where the drag left it
        leave.dismisses = true;
        leave.start();
    }

    // The list removes the group once it has collapsed; a group that collapsed already goes at once.
    ListView.onRemove: {
        if (leave.running || !listShown)
            return;
        if (leaving)
            return;
        ListView.delayRemove = true;
        leave.dismisses = false;
        leave.start();
    }

    SequentialAnimation {
        id: appear

        PropertyAction {
            target: panel
            property: "opacity"
            value: 0
        }
        PauseAnimation {
            duration: Motion.bracketGrow / 2
        }
        NumberAnimation {
            target: panel
            property: "opacity"
            to: 1
            duration: Motion.bracketGrow / 2
        }
    }

    Stutter {
        id: stutter
        target: panel
    }

    SequentialAnimation {
        id: leave

        property bool dismisses: false

        PropertyAction {
            target: root
            property: "leaving"
            value: true
        }
        NumberAnimation {
            target: panel
            property: "opacity"
            to: 0
            duration: Motion.flicker
        }
        PauseAnimation {
            duration: Math.max(0, Motion.bracketCollapse - Motion.flicker)
        }
        ScriptAction {
            script: {
                if (leave.dismisses)
                    root.notifications.forEach(row => Notifications.dismiss(row.notificationId));
                else
                    root.ListView.delayRemove = false;
            }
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
            if (dragArea.throwsRight(diffX, root.dragConfirmThreshold))
                root.dismissWithAnimation();
            else
                dragArea.resetDrag();
        }
    }

    Item {
        id: card

        x: Math.max(0, dragArea.dragDiffX)
        width: root.width
        height: content.implicitHeight + (root.incoming ? 28 : 25)

        Behavior on x {
            enabled: !dragArea.dragging && !leave.running
            NumberAnimation {
                duration: Motion.hover
                easing.type: Motion.hoverEasing
            }
        }

        CutFrame {
            id: panel
            anchors.fill: parent
            objectName: "plate"
            cut: 8
            cutTopRight: false
            cutBottomRight: root.critical
            borderWidth: 0
            fill: root.critical ? Neon.redHi : Neon.panel

            RowLayout {
                id: content

                x: root.incoming ? 16 : 14
                y: root.incoming ? 14 : 12
                width: parent.width - 2 * x
                spacing: 10

                Avatar {
                    objectName: "avatar"
                    Layout.alignment: root.imageShown ? Qt.AlignVCenter : Qt.AlignTop
                    image: root.imageShown ? root.newest.image : ""
                    appIcon: root.kept?.appIcon ?? ""
                    symbol: root.critical && DomainScripts.notificationUtils.findSuitableMaterialSymbol(root.newest?.summary) === "chat" ? "release_alert" : DomainScripts.notificationUtils.findSuitableMaterialSymbol(root.newest?.summary)
                    onPlate: root.critical
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: root.imageShown ? 4 : 0
                    spacing: root.unfolded ? 7 : root.single ? 6 : 5

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Lbl {
                            objectName: "appLabel"
                            text: (root.critical ? "Critical · " : root.incoming ? "Incoming · " : "") + (root.kept?.appName ?? "")
                            tone: "cy"
                            onPlate: root.critical
                            Layout.maximumWidth: content.width * 0.6
                        }

                        Lbl {
                            objectName: "time"
                            visible: !root.single
                            text: DomainScripts.notificationUtils.friendlyTime(root.kept?.time, Axon.now || Date.now())
                            tone: "ink"
                            onPlate: root.critical
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Lbl {
                            visible: root.single
                            text: DomainScripts.notificationUtils.friendlyTime(root.kept?.time, Axon.now || Date.now())
                            tone: "ink"
                            onPlate: root.critical
                        }

                        // The count and the fold. A single notification shows it only under the pointer.
                        GlyphButton {
                            objectName: "unfold"
                            visible: !root.single || root.containsMouse || root.unfolded || activeFocus
                            Layout.topMargin: -4
                            Layout.bottomMargin: -2
                            implicitHeight: 28
                            look: ({
                                    tone: root.critical ? "plate" : "quiet"
                                })
                            figure: root.single ? "" : root.count
                            symbol: root.unfolded ? "keyboard_arrow_up" : "keyboard_arrow_down"
                            Accessible.name: root.unfolded ? "Fold" : "Unfold"
                            onClicked: root.toggleUnfolded()
                        }
                    }

                    // Folded, several: a line each for the two newest.
                    Repeater {
                        model: !root.single && !root.unfolded ? root.notifications.slice().reverse().slice(0, 2) : []

                        RowLayout {
                            id: line

                            required property var modelData
                            required property int index
                            readonly property bool older: index === 1 && root.count > 2
                            readonly property string body: DomainScripts.notificationUtils.shownBody(modelData.body, modelData.appName || modelData.summary).replace(/\s*\n\s*/g, " ")

                            objectName: "line"
                            Layout.fillWidth: true
                            spacing: 7

                            Text {
                                objectName: "lineSummary"
                                Layout.maximumWidth: content.width * 0.45
                                text: line.modelData.summary
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                font.family: Type.ui
                                font.weight: Font.Bold
                                font.pixelSize: 14
                                color: root.critical ? Neon.void0 : line.older ? Neon.ink3 : Neon.ink
                            }

                            Text {
                                objectName: "lineBody"
                                Layout.fillWidth: true
                                text: line.body
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                font.family: Type.ui
                                font.weight: Font.Medium
                                font.pixelSize: 14
                                color: root.critical ? Neon.void0 : line.older ? Neon.ink3 : Neon.ink2
                            }
                        }
                    }

                    // Folded, one: its summary, its body and its own actions.
                    Text {
                        objectName: "summary"
                        visible: root.single && !root.unfolded && !root.critical
                        Layout.fillWidth: true
                        text: root.newest?.summary ?? ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: Type.ui
                        font.weight: Font.Bold
                        font.pixelSize: 15
                        font.letterSpacing: Type.tracking(0.02, 15)
                        color: Neon.ink
                    }

                    PlateGlitch {
                        objectName: "criticalSummary"
                        visible: root.single && !root.unfolded && root.critical
                        Layout.fillWidth: true
                        text: root.newest?.summary ?? ""
                        font.family: Type.ui
                        font.weight: Font.Bold
                        font.pixelSize: 18
                        font.letterSpacing: Type.tracking(0.01, 18)
                    }

                    Text {
                        objectName: "body"
                        visible: root.single && !root.unfolded && text !== ""
                        Layout.fillWidth: true
                        text: root.single ? DomainScripts.notificationUtils.shownBody(root.newest.body, root.newest.appName || root.newest.summary).replace(/\s*\n\s*/g, " ") : ""
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        elide: Text.ElideRight
                        maximumLineCount: 3
                        lineHeight: 1.35
                        font.family: Type.ui
                        font.weight: root.critical ? Font.DemiBold : Font.Medium
                        font.pixelSize: root.imageShown ? 13 : root.critical ? 14 : 15
                        color: root.critical ? Neon.void0 : Neon.ink2
                    }

                    Row {
                        objectName: "ownActions"
                        visible: root.single && !root.unfolded && (root.newest?.actions.length ?? 0) > 0
                        Layout.topMargin: 6
                        spacing: 8

                        Repeater {
                            model: root.single ? root.newest.actions : []

                            TextButton {
                                required property var modelData
                                required property int index

                                look: ({
                                        compact: true,
                                        tone: root.critical ? "plate" : index === 0 ? "cy" : "dim"
                                    })
                                text: modelData.text
                                needsAxon: true
                                onClicked: Notifications.invokeAction(root.newest.notificationId, modelData.identifier)
                            }
                        }
                    }

                    // Unfolded: every notification, newest first.
                    Repeater {
                        model: root.unfolded ? root.notifications.slice().reverse() : []

                        Note {
                            required property var modelData

                            Layout.fillWidth: true
                            notification: modelData
                            onPlate: root.critical
                        }
                    }
                }
            }
        }

        // Cyan round the newest, the low cyan round the older ones; a critical plate has none.
        Brackets {
            objectName: "brackets"
            visible: !root.critical
            anchors.fill: parent
            arm: 10
            strobe: true
            shown: root.arrived && !root.leaving
            colour: root.index === 0 ? Neon.cy : Neon.cyLo
        }
    }
}
