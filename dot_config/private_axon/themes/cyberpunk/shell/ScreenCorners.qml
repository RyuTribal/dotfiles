// The cyberpunk override of the screen_corners slot: four cut corners per screen (desk/Corner.qml), on
// the same rule as the base's rounded ones: appearance.fakeScreenRounding draws them never (0), always
// (1) or while the screen's active workspace has no fullscreen window (2). They take no input.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.lib.axon
import qs.lib.config
import qs.themes.cyberpunk.shell.desk

Scope {
    id: root

    readonly property alias screens: variants.instances

    function fullscreenOn(screen) {
        const monitor = hypr.data?.monitors.find(row => row.id === screen.name);
        const workspace = hypr.data?.workspaces.find(row => row.ws_id === monitor?.active_workspace);
        return workspace?.has_fullscreen ?? false;
    }

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    Variants {
        id: variants
        model: Quickshell.screens

        Scope {
            id: perScreen

            required property var modelData
            readonly property int mode: Config.options.appearance.fakeScreenRounding
            readonly property bool shown: mode === 1 || (mode === 2 && !root.fullscreenOn(modelData))
            readonly property list<QtObject> windows: [topLeft, topRight, bottomLeft, bottomRight]

            Corner {
                id: topLeft
                screen: perScreen.modelData
                visible: perScreen.shown
                top: true
                left: true
            }
            Corner {
                id: topRight
                screen: perScreen.modelData
                visible: perScreen.shown
                top: true
                left: false
            }
            Corner {
                id: bottomLeft
                screen: perScreen.modelData
                visible: perScreen.shown
                top: false
                left: true
            }
            Corner {
                id: bottomRight
                screen: perScreen.modelData
                visible: perScreen.shown
                top: false
                left: false
            }
        }
    }
}
