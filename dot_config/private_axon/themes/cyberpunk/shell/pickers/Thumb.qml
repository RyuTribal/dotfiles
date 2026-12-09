import QtQuick
import QtQuick.Shapes
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// A thumbnail in a frame with one cut corner (WallpaperPicker board .th.cut-br, ThemeMenu board .pv): the
// image cropped to fill and clipped to the cut, on the second ground, with a 1 px `border` round it and
// along the cut. Without an image it shows `glyph`, a thumbnail axon has not made yet.
Item {
    id: root

    property string path: "" // the thumbnail file, "" while there is none
    property color border: Neon.line2
    property real cut: 9
    property bool cutTopRight: false // else the bottom right
    property string glyph: "image"
    readonly property bool hasImage: path !== "" && image.status === Image.Ready

    // The image as the shape's fill, so it stops at the cut.
    Item {
        id: picture
        anchors.fill: parent
        visible: false

        Image {
            id: image
            objectName: "thumbnail"
            anchors.fill: parent
            source: root.path === "" ? "" : Theme.fileUrl(root.path)
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: width
            sourceSize.height: height
        }
    }

    ShaderEffectSource {
        id: texture
        sourceItem: picture
        hideSource: true
        visible: false
        live: true
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: Neon.void2
            fillItem: root.hasImage ? texture : null
            strokeColor: "transparent"
            startX: 0
            startY: 0

            PathPolyline {
                path: root.cutTopRight ? [Qt.point(0, 0), Qt.point(root.width - root.cut, 0), Qt.point(root.width, root.cut), Qt.point(root.width, root.height), Qt.point(0, root.height), Qt.point(0, 0)] : [Qt.point(0, 0), Qt.point(root.width, 0), Qt.point(root.width, root.height - root.cut), Qt.point(root.width - root.cut, root.height), Qt.point(0, root.height), Qt.point(0, 0)]
            }
        }
    }

    Glyph {
        objectName: "placeholder"
        anchors.centerIn: parent
        visible: !root.hasImage
        name: root.glyph
        font.pixelSize: 16
        color: Neon.ink3
    }

    CutFrame {
        anchors.fill: parent
        cut: root.cut
        cutTopRight: root.cutTopRight
        cutBottomRight: !root.cutTopRight
        fill: "transparent"
        border: root.border
    }
}
