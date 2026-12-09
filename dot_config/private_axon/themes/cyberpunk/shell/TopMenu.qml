// The cyberpunk override of the top_menu slot (TopMenu boards): the base TopMenu itself, its tabs, the
// tab it keeps between opens, the opener's tab and its Ctrl+PgUp/PgDn and Ctrl+Tab keys, with its card
// swapped for this theme's. Each page is drawn on its base tab's state, so the tabs do what the base
// tabs do.
//
// A chamfered panel 5 px under the rail: the tab strip, the page, and a foot of key hints whose right
// side is the page's own (`foot` on each page). Opening, the panel slides down and fades in [motion 4]
// and the underline stutters on [motion 7].
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.surfaces.top_menu as Base
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.topmenu

Base.TopMenu {
    id: root

    Item {
        id: card

        readonly property real gapUnderRail: 5
        readonly property alias pages: pages
        readonly property alias strip: strip
        readonly property alias panel: panel
        property bool reducedMotion: Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion

        implicitWidth: 860
        implicitHeight: 520 + gapUnderRail
        focus: true

        Component.onCompleted: {
            if (!reducedMotion)
                opening.start();
        }

        Keys.onPressed: event => root.switchTab(event)

        Connections {
            target: root
            function onTabChanged() {
                pages.setCurrentIndex(root.tab);
            }
        }

        ParallelAnimation {
            id: opening
            objectName: "opening"
            NumberAnimation {
                target: slide
                property: "y"
                from: -Motion.panelTravel
                to: 0
                duration: Motion.panelIn
                easing.type: Motion.panelEasing
            }
            NumberAnimation {
                target: panel
                property: "opacity"
                from: 0
                to: 1
                duration: Motion.panelIn
                easing.type: Motion.panelFadeEasing
            }
            Stutter {
                target: strip.underline
            }
        }

        CutFrame {
            id: panel
            objectName: "panel"
            y: card.gapUnderRail
            width: parent.width
            height: parent.height - card.gapUnderRail
            cut: 14
            cutTopRight: true
            cutBottomLeft: true
            fill: Neon.panel
            border: Neon.line
            transform: Translate {
                id: slide
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.topMargin: 14
                spacing: 0

                TabStrip {
                    id: strip
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    tabs: root.tabs
                    currentIndex: root.tab
                    onPicked: index => root.tab = index
                }

                Controls.SwipeView {
                    id: pages
                    objectName: "pages"
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.topMargin: 14
                    Layout.bottomMargin: 12
                    spacing: 32
                    clip: true
                    // A swipe moves currentIndex itself, so the tab follows the view and the view the tab.
                    Component.onCompleted: setCurrentIndex(root.tab)
                    // The view is made with no width, so the list inside sits at page 0 whatever the index;
                    // once it has a width it goes to the current page.
                    onWidthChanged: (contentItem as ListView)?.positionViewAtIndex(currentIndex, ListView.Beginning)
                    onCurrentIndexChanged: root.tab = currentIndex

                    MediaPage {
                        id: mediaPage
                        showing: pages.currentIndex === 0
                    }
                    CalendarPage {
                        id: calendarPage
                        showing: pages.currentIndex === 1
                    }
                    WeatherPage {
                        id: weatherPage
                        showing: pages.currentIndex === 2
                    }
                    StatsPage {
                        id: statsPage
                        showing: pages.currentIndex === 3
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Neon.line2
                }

                RowLayout {
                    id: foot
                    objectName: "foot"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 33
                    Layout.leftMargin: 18
                    Layout.rightMargin: 18
                    spacing: 16

                    KeyHint {
                        Layout.minimumWidth: implicitWidth
                        keys: ["CTRL", "+", "PGUP", "/", "PGDN"]
                        label: "Switch tab"
                    }
                    KeyHint {
                        Layout.minimumWidth: implicitWidth
                        keys: ["ESC"]
                        label: "Close"
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                    }
                    Repeater {
                        model: [mediaPage.foot, calendarPage.foot, weatherPage.foot, statsPage.foot][pages.currentIndex] ?? []

                        KeyHint {
                            required property var modelData
                            Layout.minimumWidth: 0
                            Layout.preferredWidth: implicitWidth
                            keys: modelData.keys
                            label: modelData.label
                        }
                    }
                }
            }
        }
    }
}
