pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.shell
import qs.lib.topics
import qs.themes.cyberpunk.shell.kit

// The sidebar (Sidebar board .sb): one panel cut at the bottom left, 460 px wide and 5 px off the screen's
// edges, holding the header, the quick toggles, the sliders over a line, and the two tabs, with the Wi-Fi
// or Bluetooth dialog over them. It slides in 12 px from the right and fades in as it opens with the
// distro mark stuttering on [motion 4, 7]. The keys and the state are the base sidebar's: PageUp and
// PageDown, or Ctrl+Tab, move between the tabs; Esc dismisses an open dialog first; the tab and the
// dialog reset on close.
Item {
    id: root

    property string dialog: "" // "wifi", "bluetooth" or "" for none
    property int tab: 0
    readonly property bool open: Popups.current === "sidebar_right"
    readonly property var tabs: [
        {
            name: "Notifications",
            note: `T1 · ${Notifications.list.length} items`
        },
        {
            name: "Audio",
            note: `T2 · ${(audio.data?.streams ?? []).length} streams`
        }
    ]

    implicitWidth: 470
    focus: true
    onOpenChanged: {
        if (open) {
            enter.restart();
            return;
        }
        dialog = "";
        mixer.picking = "";
        tab = 0;
    }

    // Esc dismisses an open dialog first; the next Esc reaches the popup and closes the sidebar.
    function dismissDialog() {
        if (dialog !== "")
            dialog = "";
        else
            mixer.picking = "";
    }

    Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape && (root.dialog !== "" || mixer.picking !== "")
    Keys.onEscapePressed: root.dismissDialog()
    Keys.onPressed: event => {
        if (event.key === Qt.Key_PageDown || (event.key === Qt.Key_Tab && event.modifiers & Qt.ControlModifier))
            root.tab = (root.tab + 1) % root.tabs.length;
        else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_Backtab)
            root.tab = (root.tab + root.tabs.length - 1) % root.tabs.length;
        else
            return;
        event.accepted = true;
    }

    // axon runs Bluetooth discovery while this is held, so only while the Bluetooth dialog is open.
    AxonTopic {
        name: "bluetooth.discovery"
        active: root.open && root.dialog === "bluetooth"
    }

    AxonTopic {
        id: audio
        name: "audio"
    }

    Item {
        id: card

        objectName: "card"
        x: 5
        y: 5
        width: 460
        height: root.height - 10
        transform: Translate {
            id: shift
        }

        CutFrame {
            objectName: "panel"
            anchors.fill: parent
            cut: 18
            cutTopRight: false
            cutBottomLeft: true
            fill: Neon.panel
            border: Neon.line
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 0

            Header {
                id: header
                Layout.fillWidth: true
            }

            Toggles {
                Layout.fillWidth: true
                Layout.topMargin: 20
                onDialogWanted: name => root.dialog = name
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 22
                implicitHeight: 1
                color: Neon.line2
            }

            Sliders {
                Layout.fillWidth: true
                Layout.topMargin: 18
                onMixerWanted: root.tab = 1
            }

            Tabs {
                objectName: "tabs"
                Layout.fillWidth: true
                Layout.topMargin: 24
                tabs: root.tabs
                currentIndex: root.tab
                onPicked: index => root.tab = index
            }

            StackLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                currentIndex: root.tab

                NotificationsTab {}

                MixerTab {
                    id: mixer
                }
            }
        }

        WifiDialog {
            anchors.fill: parent
            show: root.dialog === "wifi"
            onDismiss: root.dialog = ""
        }

        BluetoothDialog {
            anchors.fill: parent
            show: root.dialog === "bluetooth"
            onDismiss: root.dialog = ""
        }
    }

    ParallelAnimation {
        id: enter
        NumberAnimation {
            target: shift
            property: "x"
            from: Motion.panelTravel
            to: 0
            duration: Motion.panelIn
            easing.type: Motion.panelEasing
        }
        NumberAnimation {
            target: card
            property: "opacity"
            from: 0
            to: 1
            duration: Motion.panelIn
            easing.type: Motion.panelFadeEasing
        }
        Stutter {
            target: header.mark
        }
    }
}
