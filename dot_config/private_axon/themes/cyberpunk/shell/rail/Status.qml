import QtQuick
import qs.lib.axon
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.bar as Base

// Volume, network and bluetooth (Main board .icons, right): a glyph each in the second ink, dimmed while
// its topic is not live, with a tip that says the value. Bluetooth hides without an adapter. A click on
// any toggles the right sidebar, as the base bar's indicators do.
Row {
    id: root

    property var screen: null
    readonly property bool volumeReady: audio.data?.ready === true && (audio.data?.sink ?? null) !== null
    readonly property int volume: audio.data?.sink?.volume_percent ?? 0
    readonly property bool muted: audio.data?.sink?.muted ?? false

    spacing: 10

    AxonTopic {
        id: audio
        name: "audio"
    }

    AxonTopic {
        id: network
        name: "network"
    }

    AxonTopic {
        id: bluetooth
        name: "bluetooth"
    }

    IconButton {
        objectName: "volumeIndicator"
        screen: root.screen
        name: Base.BarScripts.bar.volumeIcon(root.volumeReady, root.muted, root.volume)
        stale: !audio.live
        tipLabel: "Vol"
        tipValue: !root.volumeReady ? "unavailable" : root.muted ? "muted" : `${root.volume}%`
        onClicked: Popups.toggle("sidebar_right")
    }

    IconButton {
        objectName: "networkIndicator"
        screen: root.screen
        name: Base.BarScripts.bar.networkIcon(network.data)
        stale: !network.live
        tipLabel: "Net"
        tipValue: Base.BarScripts.bar.sourceDown(network.status, network.errorCode) ? "NetworkManager not running" : network.data?.primary?.name ?? "offline"
        onClicked: Popups.toggle("sidebar_right")
    }

    IconButton {
        objectName: "bluetoothIndicator"
        visible: bluetooth.status !== "unconfigured"
        screen: root.screen
        name: Base.BarScripts.bar.bluetoothIcon(bluetooth.status, bluetooth.errorCode, bluetooth.data)
        stale: !bluetooth.live
        tipLabel: "BT"
        tipValue: Base.BarScripts.bar.bluetoothTooltip(bluetooth.status, bluetooth.errorCode, bluetooth.data).replace(/^(BT|Bluetooth): /, "")
        onClicked: Popups.toggle("sidebar_right")
    }
}
