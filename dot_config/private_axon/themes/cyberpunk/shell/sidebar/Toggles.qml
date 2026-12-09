import QtQuick
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.domain
import qs.surfaces.sidebar_right as Base
import "sidebar.js" as Sidebar

// The quick toggles (Sidebar board .qt): network, Bluetooth, night light, game mode, power mode and keep
// awake, one fixed-size tile each, centred, so a toggle whose topic says the hardware or the engine is
// not there drops out without the others growing. Their calls are the base sidebar's: a right click on
// network or Bluetooth opens its dialog (network without Wi-Fi starts the network app), on night light
// it switches the schedule.
Item {
    id: root

    readonly property var bluetoothState: Base.SidebarRightScripts.sidebarRight.bluetoothState(bluetooth.status, bluetooth.errorCode, bluetooth.data)
    readonly property real tileSize: Math.floor((width - 5 * row.spacing) / 6)

    signal dialogWanted(string name)

    function power(on) {
        const args = Base.SidebarRightScripts.sidebarRight.bluetoothPower(root.bluetoothState, on);
        if (args !== null)
            Axon.call("bluetooth.set_powered", args);
    }

    implicitHeight: row.implicitHeight

    AxonTopic {
        id: network
        name: "network"
    }

    AxonTopic {
        id: bluetooth
        name: "bluetooth"
    }

    AxonTopic {
        id: nightlight
        name: "nightlight"
    }

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    AxonTopic {
        id: mode
        name: "power.mode"
    }

    AxonTopic {
        id: idle
        name: "power.idle"
    }

    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        Tile {
            objectName: "network"
            size: root.tileSize
            name: "Network"
            icon: Base.SidebarRightScripts.sidebarRight.networkIcon(network.data)
            tip: `${network.data?.primary?.name ?? ""} | Right-click to configure`
            status: Sidebar.networkStatus(network.data).text
            statusTone: Sidebar.networkStatus(network.data).tone
            toggled: network.data?.wifi.enabled ?? false
            altAction: true
            needsAxon: true
            onActivated: {
                const args = Base.SidebarRightScripts.sidebarRight.wifiToggle(network.data);
                if (args !== null)
                    Axon.call("network.set_wifi", args);
            }
            onAltActivated: {
                if (!(network.data?.wifi.present ?? false)) {
                    Launch.run(Base.SidebarRightScripts.sidebarRight.networkApp(network.data, Config.options.apps));
                    Popups.close("sidebar_right");
                    return;
                }
                Axon.call("network.set_wifi", {
                    on: true
                });
                Axon.call("network.rescan", {});
                root.dialogWanted("wifi");
            }
        }

        Tile {
            objectName: "bluetooth"
            visible: root.bluetoothState.present
            size: root.tileSize
            name: "Bluetooth"
            icon: Base.SidebarRightScripts.sidebarRight.bluetoothIcon(root.bluetoothState)
            tip: Base.SidebarRightScripts.sidebarRight.bluetoothTooltip(root.bluetoothState, bluetooth.data?.first_connected_name)
            status: Sidebar.bluetoothStatus(root.bluetoothState, bluetooth.data?.first_connected_name).text
            statusTone: Sidebar.bluetoothStatus(root.bluetoothState, bluetooth.data?.first_connected_name).tone
            toggled: root.bluetoothState.enabled
            altAction: true
            needsAxon: true
            onActivated: root.power(!root.bluetoothState.enabled)
            onAltActivated: {
                root.power(true);
                root.dialogWanted("bluetooth");
            }
        }

        Tile {
            objectName: "nightLight"
            visible: AxonScripts.axon.isAvailable(nightlight.status)
            size: root.tileSize
            name: "Night light"
            icon: Base.SidebarRightScripts.sidebarRight.nightLightIcon(nightlight.data?.automatic ?? false)
            tip: "Night light | Right-click to toggle the schedule"
            status: Sidebar.nightLightStatus(nightlight.data)
            toggled: nightlight.data?.active ?? false
            automatic: Sidebar.nightLightState(nightlight.data) === "auto"
            altAction: true
            needsAxon: true
            onActivated: Axon.call("nightlight.toggle", {})
            onAltActivated: Axon.call("nightlight.set_automatic", {
                on: !(nightlight.data?.automatic ?? false)
            })
        }

        Tile {
            objectName: "gameMode"
            size: root.tileSize
            name: "Game mode"
            icon: "gamepad"
            tip: "Game mode"
            status: hypr.data?.game_mode === true ? "ON" : "OFF"
            toggled: hypr.data?.game_mode === true
            needsAxon: true
            onActivated: Axon.call("hypr.set_game_mode", {
                on: hypr.data?.game_mode !== true
            })
        }

        // axon applies the mode and puts it back when the firmware moves it.
        Tile {
            objectName: "powerMode"
            visible: AxonScripts.axon.isAvailable(mode.status)
            size: root.tileSize
            name: "Power mode"
            icon: Base.SidebarRightScripts.sidebarRight.powerModeIcon(mode.data?.mode)
            tip: `Power mode: ${mode.data?.mode ?? "--"} (${mode.data?.actual.pl1_w ?? "--"} W)`
            status: Sidebar.modeStatus(mode.data)
            toggled: (mode.data?.mode ?? "balanced") !== "balanced"
            steps: 3
            step: Sidebar.modeIndex(mode.data?.mode)
            needsAxon: true
            onActivated: Axon.call("power.set_mode", {
                mode: DomainScripts.power.nextMode(mode.data?.mode)
            })
        }

        Tile {
            objectName: "idleInhibit"
            visible: AxonScripts.axon.isAvailable(idle.status)
            size: root.tileSize
            name: "Keep awake"
            icon: "coffee"
            tip: "Keep the system awake"
            status: idle.data?.inhibit ? "ON" : "OFF"
            toggled: idle.data?.inhibit ?? false
            needsAxon: true
            onActivated: Axon.call("power.set_idle_inhibit", {
                inhibit: !(idle.data?.inhibit ?? false)
            })
        }
    }
}
