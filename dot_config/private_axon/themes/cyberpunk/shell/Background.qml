// The cyberpunk override of the background slot (Main board .desk): each screen's wallpaper on the void
// ground, panned by the active workspace and the open sidebar as the base pans it (lib/ui/Backdrop.qml),
// with the clock as a readout plate in the theme's fixed ink on the spot axon finds least busy. Always
// on, on the bottom layer, hidden under a fullscreen window when background.hideWhenFullscreen says so.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lib.config
import qs.lib.shell
import qs.lib.ui
import qs.themes.cyberpunk.shell.desk
import qs.themes.cyberpunk.shell.kit

Scope {
    id: root

    readonly property alias windows: variants.instances

    Variants {
        id: variants
        model: Quickshell.screens

        ShellWindow {
            id: window

            required property var modelData
            readonly property Backdrop backdrop: view

            slot: "background"
            screen: modelData
            layer: WlrLayer.Bottom
            exclusionMode: ExclusionMode.Ignore
            visible: !view.fullscreen || !Config.options.background.hideWhenFullscreen
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: Neon.void0

            Backdrop {
                id: view
                anchors.fill: parent
                screen: window.modelData
                clockFace: Component {
                    DeskClock {
                        backdrop: view
                    }
                }
            }
        }
    }
}
