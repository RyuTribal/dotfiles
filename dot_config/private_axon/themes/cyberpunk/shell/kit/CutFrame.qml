import QtQuick
import QtQuick.Shapes

// A chamfered panel (cyber.css .cut-* with .frame): a fill and a 1 px border whose cut corners are
// diagonals, so a translucent fill never shows past them. `cut` is the size of each cut corner, and the
// corner flags pick which are cut: cut-tr is the top right alone, cut-2 the top right and bottom left,
// cut-4 all four. The border is drawn half a pixel in, so it lands on whole pixels. The frame is an Item
// whose Shape fills it: a Shape takes its implicit size from its path, which follows the size, so one used
// as a Control's background or sized by its own implicit size would feed its size back into itself.
Item {
    id: root

    property real cut: 10
    property bool cutTopLeft: false
    property bool cutTopRight: true
    property bool cutBottomRight: false
    property bool cutBottomLeft: false
    property color fill: Neon.panel
    property color border: Neon.line
    property real borderWidth: 1

    readonly property real inset: borderWidth / 2
    readonly property real farX: width - inset
    readonly property real farY: height - inset
    readonly property real tl: cutTopLeft ? cut : 0
    readonly property real tr: cutTopRight ? cut : 0
    readonly property real br: cutBottomRight ? cut : 0
    readonly property real bl: cutBottomLeft ? cut : 0

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: root.fill
            strokeColor: root.borderWidth > 0 ? root.border : "transparent"
            strokeWidth: root.borderWidth
            joinStyle: ShapePath.MiterJoin
            startX: root.inset + root.tl
            startY: root.inset

            PathPolyline {
                path: [Qt.point(root.inset + root.tl, root.inset), Qt.point(root.farX - root.tr, root.inset), Qt.point(root.farX, root.inset + root.tr), Qt.point(root.farX, root.farY - root.br), Qt.point(root.farX - root.br, root.farY), Qt.point(root.inset + root.bl, root.farY), Qt.point(root.inset, root.farY - root.bl), Qt.point(root.inset, root.inset + root.tl), Qt.point(root.inset + root.tl, root.inset)]
            }
        }
    }
}
