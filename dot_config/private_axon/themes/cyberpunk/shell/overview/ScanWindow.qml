pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lib.shell
import qs.surfaces.overview as Base
import qs.themes.cyberpunk.shell.kit

// One screen in scan mode (Overview board): the scrim dims the whole desktop, the rail included, and over
// it sit the query and, while nothing is typed, the scan of the screen's workspaces. The window spans the
// screen and takes every click: one on the scrim closes the overview, as a click outside the base's
// cards does. Esc closes it from the field too, with text typed or not.
ShellWindow {
    id: root

    required property var modelData
    required property Base.Overview overview
    readonly property Base.Search search: overview.search

    screen: modelData
    slot: "overview"
    layer: WlrLayer.Overlay
    keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore // over the rail's zone: scan mode dims the rail with the rest
    visible: search !== null
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    implicitWidth: modelData.width
    implicitHeight: modelData.height

    Shortcut {
        sequences: [StandardKey.Cancel]
        enabled: root.visible
        onActivated: Popups.close("overview")
    }

    Rectangle {
        id: scrim
        objectName: "scrim"
        anchors.fill: parent
        color: Neon.scrim
        opacity: root.visible ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Motion.panelIn
                easing.type: Motion.panelFadeEasing
            }
        }

        MouseArea {
            objectName: "outside"
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: Popups.close("overview")
        }
    }

    Query {
        id: query
        anchors.horizontalCenter: parent.horizontalCenter
        y: 48 // the board has it at 34, its label 6 px into the rail; here it clears the rail's text
        search: root.search
        overview: root.overview
        focus: true
    }

    Loader {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 170 // 21 px under the prefixes, as the board's 156 under its query at 34
        active: root.search !== null
        visible: root.search?.query === ""
        sourceComponent: Scan {
            screenName: root.modelData.name
        }
    }
}
