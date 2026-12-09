// The cyberpunk override of the screenshot slot (Screenshot board): every screen frozen on its capture
// under the void scrim, with the windows, the shell's top layers and the content regions found in the
// capture scanned as targets. A drag, or a click on a target, picks the area; the left button copies
// it, the right one opens it in swappy, and Esc cancels. screenshot.qml loads it in a qs process of its
// own, through the same theme override as the shell's slots, takes the captures and runs the tools.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.lib.axon
import qs.themes.cyberpunk.shell.snip

Scope {
    id: root

    // Screen name -> { image (the capture's URL), found (find_regions.py's regions, in image pixels) },
    // for each screen captured so far. A screen's window shows once its capture is in.
    property var captures: ({})
    readonly property alias windows: variants.instances

    // crop is { x, y, width, height } in the capture's pixels.
    signal chosen(string screen, var crop, bool edit)
    signal cancelled

    AxonTopic {
        id: hypr
        name: "hypr"
    }

    // A subscriber arms axon's geometry check, which gives window rows at and size and lists the layers.
    AxonTopic {
        name: "hypr.geometry"
    }

    Variants {
        id: variants
        model: Quickshell.screens

        ShotWindow {
            capture: root.captures[modelData.name] ?? null
            hyprData: hypr.data
            onChosen: (crop, edit) => root.chosen(modelData.name, crop, edit)
            onCancelled: root.cancelled()
        }
    }
}
