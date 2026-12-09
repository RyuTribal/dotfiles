// The cyberpunk override of the bar slot: the rail (Main board), one per screen that
// bar.screenList names, while Session.barVisible and never while the screen is locked, as the base bar.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.lib.config
import qs.lib.shell
import qs.themes.cyberpunk.shell.rail
import qs.surfaces.bar as Base

Scope {
    id: root

    readonly property var screens: Base.BarScripts.bar.barScreens(Config.options.bar.screenList, Quickshell.screens)

    Variants {
        model: root.screens

        Loader {
            id: loader

            required property var modelData

            active: Session.barVisible && !Session.locked
            sourceComponent: RailWindow {
                shellScreen: loader.modelData
            }
        }
    }
}
