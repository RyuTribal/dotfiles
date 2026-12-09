pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.lib.axon
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.bar as Base

// The rail of one screen (Main board .rail): 40 px of the translucent rail ground over a red line, in
// three zones. Left: the mark and the vitals (battery, RAM, CPU · TMP · DSK, Claude) and the quick
// actions. Centre: the workspace compass and the clock. Right: axon's link when it is down, the
// objective, the media player, the weather, the tray, volume, network and bluetooth, and the
// notifications. A click on the left zone's ground opens the top menu and its wheel steps this screen's
// brightness; on the right zone's ground a click toggles the sidebar and the wheel steps the volume, as
// the base bar's strips do. The window is listed in Session.barWindows while it exists, so an open popup
// lets clicks on it through.
ShellWindow {
    id: window

    required property var shellScreen
    readonly property real railHeight: Base.BarScripts.bar.barHeight

    slot: "bar"
    screen: shellScreen
    anchors.top: true
    anchors.left: true
    anchors.right: true
    exclusiveZone: railHeight
    implicitWidth: shellScreen.width
    implicitHeight: railHeight

    Component.onCompleted: Session.barWindows = Session.barWindows.concat([window])
    Component.onDestruction: Session.barWindows = Session.barWindows.filter(other => other !== window)

    AxonTopic {
        id: audio
        name: "audio"
    }

    AxonTopic {
        id: brightness
        name: "brightness"
    }

    Rectangle {
        objectName: "railGround"
        anchors.fill: parent
        color: Neon.rail

        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Neon.line
        }
    }

    MouseArea {
        id: leftGround
        objectName: "leftGround"
        x: 0
        width: centre.x
        height: window.railHeight
        onPressed: Popups.toggle("top_menu")
        onWheel: event => {
            if (event.angleDelta.y !== 0 && (brightness.data?.outputs ?? []).some(row => row.id === window.shellScreen.name))
                Axon.call("brightness.step", {
                    output: window.shellScreen.name,
                    delta: event.angleDelta.y > 0 ? 5 : -5
                });
        }
    }

    MouseArea {
        id: rightGround
        objectName: "rightGround"
        x: centre.x + centre.width
        width: window.width - x
        height: window.railHeight
        onPressed: Popups.toggle("sidebar_right")
        onWheel: event => {
            const volume = audio.data?.sink?.volume_percent;
            if (event.angleDelta.y !== 0 && typeof volume === "number")
                Axon.call("audio.nudge", {
                    target: "sink",
                    delta: (event.angleDelta.y > 0 ? 1 : -1) * Base.BarScripts.bar.scrollStep(volume)
                });
        }
    }

    RowLayout {
        objectName: "leftZone"
        x: 16
        width: centre.x - 32
        height: window.railHeight
        spacing: 18

        Mark {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        Power {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: leastWidth
            Layout.preferredWidth: naturalWidth
            Layout.maximumWidth: naturalWidth
            screen: window.shellScreen
        }

        Memory {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: leastWidth
            Layout.preferredWidth: naturalWidth
            Layout.maximumWidth: naturalWidth
            screen: window.shellScreen
        }

        Load {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        VRule {
            Layout.fillHeight: true
        }

        Claude {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: leastWidth
            Layout.preferredWidth: naturalWidth
            Layout.maximumWidth: naturalWidth
            screen: window.shellScreen
        }

        VRule {
            Layout.fillHeight: true
        }

        QuickActions {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        Item {
            Layout.fillWidth: true
        }
    }

    Row {
        id: centre
        objectName: "centre"
        x: Math.round((window.width - width) / 2)
        height: window.railHeight

        Compass {
            monitorName: window.shellScreen.name
        }

        RailClock {
            screen: window.shellScreen
        }
    }

    RowLayout {
        objectName: "rightZone"
        x: centre.x + centre.width + 16
        width: window.width - x - 16
        height: window.railHeight
        spacing: 14

        Item {
            Layout.fillWidth: true
        }

        LinkDown {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        Objective {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        Audio {
            id: media
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: 90
            Layout.maximumWidth: 170
            Layout.preferredWidth: 170
            fullWidth: width
        }

        Weather {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        Tray {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        VRule {
            Layout.fillHeight: true
        }

        Status {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }

        Inbox {
            Layout.alignment: Qt.AlignVCenter
            screen: window.shellScreen
        }
    }
}
