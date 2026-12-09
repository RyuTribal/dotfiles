pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.lib.axon
import qs.lib.config
import qs.surfaces.bar as Base
import qs.themes.cyberpunk.shell.kit

// One tray item on the rail (Main board .tray): its icon (the attention icon while it needs attention)
// drawn in the third ink, so the tray reads as one quiet group, with the readout's brackets on hover and
// its name in a tip. A left click activates it, a right click opens its menu, the base bar's TrayMenu.
Readout {
    id: root

    required property var item // the tray topic row
    property bool onBar: true
    property var screen: null

    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: mouse => {
        if (mouse === null || mouse.button === Qt.LeftButton)
            Axon.call("tray.activate", {
                item: root.item.id
            });
        else if (root.item.menu !== null)
            menu.open();
    }

    Base.TrayMenu {
        id: menu
        trayItem: root.item
        againstBar: root.onBar
        anchorItem: root
    }

    Item {
        objectName: "trayIcon"
        width: 16
        height: 16
        layer.enabled: true
        layer.effect: MultiEffect {
            saturation: -1
            colorization: 1
            colorizationColor: root.item.status === "needs_attention" ? Neon.redHi : Neon.ink3
        }

        IconImage {
            anchors.fill: parent
            source: Base.BarScripts.bar.iconUrl(Base.BarScripts.bar.rowIcon(root.item), name => Quickshell.iconPath(name, true))
        }

        IconImage {
            anchors.fill: parent
            visible: root.item.overlay_icon !== null && root.item.status !== "needs_attention"
            source: Base.BarScripts.bar.iconUrl(root.item.overlay_icon, name => Quickshell.iconPath(name, true))
        }
    }

    Tip {
        target: root
        screen: root.screen
        wanted: root.hovered && !menu.isOpen
        value: Base.BarScripts.bar.trayTooltip(root.item, Config.options.bar.tray.showItemId)
    }
}
