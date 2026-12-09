import QtQuick
import qs.lib.axon
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit

// The notification count (Main board .msg): a bell and the count in a frame cut at the top right, cyan
// because a message is for you, quiet with none, 99+ past 99, and a danger plate while a critical one is
// unread. Its border turns red while the right sidebar is open. A click toggles the sidebar.
Readout {
    id: root

    property var screen: null
    readonly property int count: notify.data?.count ?? 0
    readonly property bool critical: (notify.data?.items ?? []).some(item => item.urgency === "critical")
    readonly property bool open: Popups.current === "sidebar_right"
    readonly property color ink: critical ? Neon.void0 : count > 0 ? Neon.cy : Neon.ink3

    objectName: "inbox"
    stale: notify.hasData && !notify.live
    onClicked: Popups.toggle("sidebar_right")

    AxonTopic {
        id: notify
        name: "notify"
    }

    CutFrame {
        implicitWidth: row.implicitWidth + 19
        implicitHeight: 30
        objectName: "inboxFrame"
        cut: 10
        fill: root.critical ? Neon.redHi : Neon.panel
        border: root.critical ? Neon.redHi : root.open ? Neon.red : root.count > 0 ? Neon.cyMid : Neon.line2

        Row {
            id: row
            x: 9
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                name: root.critical ? "notification_important" : "notifications"
                fill: root.critical ? 1 : 0
                font.pixelSize: 16
                color: root.ink
            }

            Fig {
                objectName: "inboxCount"
                anchors.verticalCenter: parent.verticalCenter
                text: root.count > 99 ? "99+" : `${root.count}`
                color: root.ink
            }
        }
    }

    Tip {
        target: root
        screen: root.screen
        wanted: root.hovered
        label: "Notif"
        value: root.critical ? "critical unread" : root.count > 0 ? `${root.count} unread` : "none"
    }
}
