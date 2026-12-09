import QtQuick
import QtQuick.Shapes
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit

// The rail's mark (Main board .mark): a diamond outline round an arrowhead, in red. A click opens the top
// menu, as the base bar's left strip does.
Readout {
    id: root

    property var screen: null

    onClicked: Popups.toggle("top_menu")

    Shape {
        width: 28
        height: 28
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: Neon.red
            strokeWidth: 1.4
            startX: 14
            startY: 1
            PathPolyline {
                path: [Qt.point(14, 1), Qt.point(27, 14), Qt.point(14, 27), Qt.point(1, 14), Qt.point(14, 1)]
            }
        }

        ShapePath {
            fillColor: Neon.red
            strokeWidth: 0
            strokeColor: "transparent"
            startX: 14
            startY: 8
            PathPolyline {
                path: [Qt.point(14, 8), Qt.point(19, 18), Qt.point(14, 15.5), Qt.point(9, 18), Qt.point(14, 8)]
            }
        }
    }

    Tip {
        target: root
        screen: root.screen
        wanted: root.hovered
        label: "Menu"
        value: "top"
    }
}
