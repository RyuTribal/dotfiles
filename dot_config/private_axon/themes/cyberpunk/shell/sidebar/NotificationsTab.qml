pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.lib.axon
import qs.lib.shell
import qs.lib.topics
import qs.lib.ui as UI
import qs.themes.cyberpunk.shell.kit

// Every notification axon holds, grouped by app, newest app first (Sidebar board .list), fading out
// over its last 56 px while more is below, with a 2 px scroll rail; or one line saying there are none. Under them the count
// in large figures, Silent (Do Not Disturb) and Clear (.status). A group that comes in slides in
// [motion 5]; one that leaves fades in its place before the groups below close up. While the sidebar is
// closed a group leaves at once, so a hidden list never keeps one.
ColumnLayout {
    id: root

    readonly property int count: Notifications.list.length
    readonly property bool shown: Popups.current === "sidebar_right"

    spacing: 0

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        ListView {
            id: list

            objectName: "notificationList"
            anchors.fill: parent
            anchors.rightMargin: 12
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            add: null
            addDisplaced: null
            displaced: null
            move: null
            moveDisplaced: null
            remove: null
            removeDisplaced: null

            ScrollBar.vertical: ScrollBar {
                id: scroll
                parent: list.parent
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 12
                anchors.bottomMargin: 12
                width: 2
                padding: 0
                policy: list.contentHeight > list.height ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff

                background: Rectangle {
                    color: Neon.line2
                }

                contentItem: Rectangle {
                    implicitWidth: 2
                    color: scroll.pressed ? Neon.red : Neon.ink3
                }
            }

            model: ScriptModel {
                values: Notifications.appNameList
                onValuesChanged: {
                    if (!root.shown)
                        Qt.callLater(list.forceLayout);
                }
            }

            delegate: NotificationGroup {
                id: entry

                required property string modelData

                width: list.width
                group: Notifications.groupsByAppName[modelData] ?? null

                // ListView announces add only for rows inserted while the list exists, so the groups there
                // when it is made show as they are.
                ListView.onAdd: entry.enter()
                // The group keeps its space until it has faded out [motion 9].
                ListView.onRemove: {
                    if (!root.shown)
                        return;
                    entry.ListView.delayRemove = true;
                    disappear.restart();
                }

                NumberAnimation {
                    id: disappear
                    target: entry
                    property: "opacity"
                    to: 0
                    duration: Motion.close
                    onStopped: entry.ListView.delayRemove = false
                }
            }
        }

        // The board's mask over the list's last 56 px, drawn as the panel's ground fading in.
        Rectangle {
            objectName: "fade"
            anchors.bottom: list.bottom
            width: list.width
            height: 56
            visible: list.contentHeight > list.height && !list.atYEnd
            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "transparent"
                }
                GradientStop {
                    position: 1
                    color: Neon.panel
                }
            }
        }

        Column {
            objectName: "empty"
            anchors.centerIn: parent
            visible: root.count === 0
            spacing: 10
            opacity: Notifications.topic.hasData && !Notifications.topic.live ? 0.5 : 1

            Glyph {
                anchors.horizontalCenter: parent.horizontalCenter
                name: "notifications_paused"
                font.pixelSize: 40
                color: Neon.ink3
            }

            Lbl {
                objectName: "emptyText"
                anchors.horizontalCenter: parent.horizontalCenter
                tone: "ink"
                size: 10
                text: Notifications.topic.hasData ? "No notifications" : "--"
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 4
        implicitHeight: 1
        color: Neon.line2
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: 52
        spacing: 10

        Fig {
            objectName: "count"
            visible: root.count > 0
            big: true
            text: `${root.count}`
        }

        Lbl {
            visible: root.count > 0
            tone: "ink"
            text: "Notifications"
        }

        Item {
            Layout.fillWidth: true
        }

        UI.TextButton {
            objectName: "dnd"
            look: ({
                    tone: "quiet"
                })
            symbol: "notifications_paused"
            text: "Silent"
            toggled: Notifications.topic.data?.dnd ?? false
            needsAxon: true
            onClicked: Notifications.setDnd(!(Notifications.topic.data?.dnd ?? false))

            Hint {
                tip: "Do not disturb"
            }
        }

        UI.TextButton {
            objectName: "clear"
            look: ({
                    tone: "quiet"
                })
            symbol: "clear_all"
            text: "Clear"
            needsAxon: true
            onClicked: Notifications.dismissAll()

            Hint {}
        }
    }
}
