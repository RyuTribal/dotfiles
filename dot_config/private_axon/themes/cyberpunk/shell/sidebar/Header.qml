import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.lib.axon
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.sidebar_right as Base
import "sidebar.js" as Sidebar

// The sidebar's top line (Sidebar board .head): the distro's symbol in red, the host and its uptime, then
// reload, settings and the session screen in quiet frames, the session one in red. The uptime dims while
// the system topic is not live, as the rail's stale readouts do. `mark` is the accent the sidebar
// stutters on as it opens.
RowLayout {
    id: root

    readonly property alias mark: distro

    spacing: 12
    implicitHeight: 40

    AxonTopic {
        id: system
        name: "system"
    }

    // The base sidebar's symbols of the distro families (ii's assets), Tux until axon names the distro.
    Item {
        id: distro

        readonly property url source: Base.SidebarRightScripts.sidebarRight.distroIconUrl(system.data?.os)

        objectName: "distroIcon"
        implicitWidth: 26
        implicitHeight: 26

        Rectangle {
            id: ink
            anchors.fill: parent
            color: Neon.red
            visible: false
        }

        Image {
            id: shape
            anchors.fill: parent
            source: distro.source
            sourceSize.width: width
            sourceSize.height: height
            visible: false
            layer.enabled: true
        }

        MultiEffect {
            anchors.fill: parent
            source: ink
            maskEnabled: true
            maskSource: shape
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
    }

    Column {
        spacing: 5
        opacity: system.hasData && !system.live ? 0.5 : 1

        Lbl {
            objectName: "hostLabel"
            text: system.data?.hostname ? `${system.data.hostname} · UPTIME` : "UPTIME"
        }

        Fig {
            objectName: "uptime"
            text: Sidebar.uptimeShort(AxonScripts.axon.uptime(system.data?.boot_at ?? null, Axon.now))
        }
    }

    Item {
        Layout.fillWidth: true
    }

    // The shell reloads once axon answered, so its reload never drops the request.
    GlyphButton {
        objectName: "reload"
        Layout.preferredWidth: 36
        Layout.preferredHeight: 36
        symbol: "restart_alt"
        symbolSize: 20
        needsAxon: true
        Accessible.name: "Reload Hyprland and iris"
        onClicked: Axon.call("hypr.reload", {
            token: "user"
        }, Quickshell, () => Quickshell.reload(true))

        Hint {
            tip: "Reload Hyprland and iris"
        }
    }

    GlyphButton {
        objectName: "settings"
        Layout.preferredWidth: 36
        Layout.preferredHeight: 36
        symbol: "settings"
        symbolSize: 20
        Accessible.name: "Settings"
        onClicked: {
            Session.settingsOpen = true;
            Popups.close("sidebar_right");
        }

        Hint {
            tip: "Settings"
        }
    }

    GlyphButton {
        objectName: "sessionButton"
        Layout.preferredWidth: 36
        Layout.preferredHeight: 36
        look: ({
                tone: "quiet",
                ink: Neon.red
            })
        symbol: "power_settings_new"
        symbolSize: 20
        Accessible.name: "Session"
        onClicked: Popups.open("session_screen")

        Hint {
            tip: "Session"
        }
    }
}
