// The cyberpunk override of the notification_popup slot (Notifications board, live stack): the popups
// in the bottom-left corner of the focused screen, 28 px off both edges, the newest app at the corner and
// the older ones above it. When it shows is the base surface's rule: while axon's notify topic has popups
// showing and until the last group has left, never while the screen is locked, and never with the
// sidebar open (Notifications.popupList is empty then). It never takes focus, and only the groups take
// input, so the screen around them stays usable.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lib.axon
import qs.lib.shell
import qs.lib.topics
import qs.themes.cyberpunk.shell.notify

ShellWindow {
    id: root

    property alias list: groups

    slot: "notification_popup"
    layer: WlrLayer.Overlay
    // Shown until the list has given its space back, as the base popup: a hidden window does not run the
    // list's polish, so it would keep the last group.
    visible: (Notifications.popupList.length > 0 || groups.contentHeight > 0) && !Session.locked
    screen: Quickshell.screens.find(screen => screen.name === hypr.data?.focused_monitor) ?? null
    anchors.top: true
    anchors.left: true
    anchors.bottom: true
    exclusiveZone: 0
    implicitWidth: 28 + 412
    mask: Region {
        item: drawnGroups
    }

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    // Where the groups are drawn: the list stacks them from its bottom edge, so they fill its last
    // contentHeight pixels, or all of it once they overflow.
    Item {
        id: drawnGroups
        x: groups.x
        y: groups.y + groups.height - height
        width: groups.width
        height: Math.min(groups.height, groups.contentHeight)
    }

    ListView {
        id: groups

        property bool shown: root.visible

        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.topMargin: 56 // under the 40 px rail
        anchors.bottomMargin: 28
        anchors.leftMargin: 28
        width: 412
        spacing: 8
        verticalLayoutDirection: ListView.BottomToTop
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        add: null
        addDisplaced: null
        displaced: null
        move: null
        moveDisplaced: null
        remove: null
        removeDisplaced: null
        onShownChanged: {
            if (!shown)
                Qt.callLater(groups.forceLayout);
        }

        model: ScriptModel {
            values: Notifications.popupAppNameList
            onValuesChanged: {
                if (!groups.shown)
                    Qt.callLater(groups.forceLayout);
            }
        }

        delegate: Group {
            required property string modelData

            width: groups.width
            listShown: groups.shown
            group: Notifications.popupGroupsByAppName[modelData] ?? null
        }
    }
}
