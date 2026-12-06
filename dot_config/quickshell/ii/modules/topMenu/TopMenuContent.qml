import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects

Item {
    id: root
    required property var scopeRoot
    anchors.fill: parent
    // Replaces the old file's sidebarPadding, which was scoped to the removed
    // left sidebar and doesn't apply here.
    property int topMenuPadding: 15
    // The tabs in strip order: `id` is the name the tab-jump API takes, `label` what the strip shows.
    // No translated text in here, so a language change never rebuilds the pages made from it.
    readonly property var tabs: [
        {
            "id": "media",
            "icon": "music_note",
            "label": "Media",
            "page": mediaTab
        },
        {
            "id": "calendar",
            "icon": "calendar_month",
            "label": "Calendar",
            "page": calendarTab
        },
        {
            "id": "weather",
            "icon": "partly_cloudy_day",
            "label": "Weather",
            "page": weatherTab
        },
        {
            "id": "stats",
            "icon": "monitoring",
            "label": "Stats",
            "page": statsTab
        }
    ]
    property int selectedTab: 0

    // Tab-jump API: `qs ipc call topMenu openTab <name>` (see TopMenu.qml)
    // sets GlobalStates.topMenuTab, which we consume here and reset right
    // away. One-shot signal semantics: a later manual tab switch doesn't get
    // fought by a stale non-empty value re-triggering this handler.
    Connections {
        target: GlobalStates
        function onTopMenuTabChanged() {
            if (GlobalStates.topMenuTab === "")
                return;
            const index = root.tabs.findIndex(tab => tab.id === GlobalStates.topMenuTab);
            if (index !== -1) {
                root.selectedTab = index;
            } else {
                console.warn("topMenu: unknown tab name:", GlobalStates.topMenuTab);
            }
            GlobalStates.topMenuTab = "";
        }
    }

    // A tab picked while the menu is closed (a bar pill, openTab) sets the SwipeView's index before
    // its window is shown, and its ListView does not move there until a page relayouts: the first open
    // after start showed Media under a selected Calendar or Weather (cutover 17 crops). Opening puts
    // the view at its index.
    Connections {
        target: GlobalStates
        function onTopMenuOpenChanged() {
            if (GlobalStates.topMenuOpen)
                Qt.callLater(() => (swipeView.contentItem as ListView).positionViewAtIndex(swipeView.currentIndex, ListView.Beginning));
        }
    }

    function focusActiveItem() {
        swipeView.currentItem.forceActiveFocus();
    }

    Keys.onPressed: event => {
        if (event.modifiers === Qt.ControlModifier) {
            if (event.key === Qt.Key_PageDown) {
                root.selectedTab = Math.min(root.selectedTab + 1, root.tabs.length - 1);
                event.accepted = true;
            } else if (event.key === Qt.Key_PageUp) {
                root.selectedTab = Math.max(root.selectedTab - 1, 0);
                event.accepted = true;
            } else if (event.key === Qt.Key_Tab) {
                root.selectedTab = (root.selectedTab + 1) % root.tabs.length;
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab) {
                root.selectedTab = (root.selectedTab - 1 + root.tabs.length) % root.tabs.length;
                event.accepted = true;
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: root.topMenuPadding

        spacing: root.topMenuPadding

        PrimaryTabBar { // Tab strip
            id: tabBar
            tabButtonList: root.tabs.map(tab => ({
                        "icon": tab.icon,
                        "name": Translation.tr(tab.label)
                    }))
            externalTrackedTab: root.selectedTab
            function onCurrentIndexChanged(currentIndex) {
                root.selectedTab = currentIndex;
            }
        }

        SwipeView { // Content pages
            id: swipeView
            Layout.topMargin: 5
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 10

            currentIndex: tabBar.externalTrackedTab
            onCurrentIndexChanged: {
                tabBar.enableIndicatorAnimation = true;
                root.selectedTab = currentIndex;
            }

            clip: true
            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: Rectangle {
                    width: swipeView.width
                    height: swipeView.height
                    radius: Appearance.rounding.small
                }
            }

            contentChildren: root.tabs.map(tab => tab.page.createObject())
        }

        Component {
            id: mediaTab
            MediaTab {}
        }
        Component {
            id: calendarTab
            CalendarTab {}
        }
        Component {
            id: weatherTab
            WeatherTab {}
        }
        Component {
            id: statsTab
            StatsTab {}
        }
    }
}
