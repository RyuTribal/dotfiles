import QtQuick
import QtQuick.Shapes
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// The Super key (Cheatsheet board .key.sup): a key cap cut at the bottom right with a red diamond and an
// arrow in it, in place of the logo glyph the base sheet prints.
KeyCap {
    objectName: "superKey"
    look: ({
            cut: 4,
            minWidth: 22
        })

    Shape {
        id: diamond

        anchors.centerIn: parent
        width: 11
        height: 11
        preferredRendererType: Shape.CurveRenderer

        // The board's 12-unit viewBox drawn at 11 px.
        readonly property real unit: 11 / 12

        ShapePath {
            fillColor: "transparent"
            strokeColor: Neon.red
            strokeWidth: 1.1
            joinStyle: ShapePath.MiterJoin
            scale: Qt.size(diamond.unit, diamond.unit)
            startX: 6
            startY: 0.9

            PathPolyline {
                path: [Qt.point(6, 0.9), Qt.point(11.1, 6), Qt.point(6, 11.1), Qt.point(0.9, 6), Qt.point(6, 0.9)]
            }
        }

        ShapePath {
            fillColor: Neon.red
            strokeWidth: 0
            scale: Qt.size(diamond.unit, diamond.unit)
            startX: 6
            startY: 3.5

            PathPolyline {
                path: [Qt.point(6, 3.5), Qt.point(8.3, 7.8), Qt.point(6, 6.7), Qt.point(3.7, 7.8), Qt.point(6, 3.5)]
            }
        }
    }
}
