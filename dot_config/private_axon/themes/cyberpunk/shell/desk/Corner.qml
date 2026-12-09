import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit

// One cut corner of a screen (cyber.css .cut-2, the screen as one more frame): a void triangle with the
// frame's red line along its diagonal, on the overlay layer over the zones of other windows. The theme's
// rounding is 0, so the base corner would draw nothing; the cut is this theme's corner. Its input region
// is empty, so clicks go through.
ShellWindow {
    id: root

    required property bool top
    required property bool left
    readonly property real size: 14

    slot: "screen_corners"
    layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    anchors.top: top
    anchors.bottom: !top
    anchors.left: left
    anchors.right: !left
    implicitWidth: size
    implicitHeight: size
    mask: Region {}

    // The screen's corner, and the two points the diagonal joins on the screen's edges.
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            id: cutPath

            readonly property real cornerX: root.left ? 0 : root.size
            readonly property real cornerY: root.top ? 0 : root.size

            strokeWidth: 0
            fillColor: Neon.void0
            startX: cutPath.cornerX
            startY: cutPath.cornerY

            PathLine {
                x: root.size - cutPath.cornerX
                y: cutPath.cornerY
            }
            PathLine {
                x: cutPath.cornerX
                y: root.size - cutPath.cornerY
            }
            PathLine {
                x: cutPath.cornerX
                y: cutPath.cornerY
            }
        }

        ShapePath {
            strokeWidth: 1
            strokeColor: Neon.line
            fillColor: "transparent"
            startX: root.size - cutPath.cornerX
            startY: cutPath.cornerY

            PathLine {
                x: cutPath.cornerX
                y: root.size - cutPath.cornerY
            }
        }
    }
}
