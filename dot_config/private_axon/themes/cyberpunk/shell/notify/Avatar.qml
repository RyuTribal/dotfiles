// A notification's mark (Notifications board .av): the app's icon, or the symbol its summary suggests, in
// cyan on a 36 px square of the second void cut at the bottom right; with an image, the image at 56 px and
// the app's mark on a badge at its corner. On a danger plate the square is void and the symbol red.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.themes.cyberpunk.shell.kit

Item {
    id: root

    property string image // a file the notification sent, "" for none
    property string appIcon // a theme icon name, "" for none
    property string symbol // the Material Symbol shown when there is no app icon
    property bool onPlate: false
    readonly property bool hasImage: image !== ""
    readonly property string iconSource: appIcon !== "" ? Quickshell.iconPath(appIcon, true) : ""

    implicitWidth: hasImage ? 56 : 36
    implicitHeight: implicitWidth

    CutFrame {
        visible: !root.hasImage
        anchors.fill: parent
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        borderWidth: 0
        fill: root.onPlate ? Neon.void0 : Neon.void2
    }

    Mark {
        visible: !root.hasImage
        anchors.centerIn: parent
        size: 20
        iconSource: root.iconSource
        symbol: root.symbol
        inverted: root.onPlate
    }

    Image {
        objectName: "image"
        visible: root.hasImage
        anchors.fill: parent
        source: root.image
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: width
        sourceSize.height: height
    }

    Rectangle {
        objectName: "badge"
        visible: root.hasImage
        x: parent.width - 14
        y: parent.height - 14
        width: 20
        height: 20
        color: Neon.void0
        border.color: Neon.line2

        Mark {
            anchors.centerIn: parent
            size: 13
            iconSource: root.iconSource
            symbol: root.symbol
            inverted: root.onPlate
        }
    }

    // The app's theme icon when it has one, else the symbol.
    component Mark: Item {
        id: mark

        property real size
        property string iconSource
        property string symbol
        property bool inverted

        implicitWidth: size
        implicitHeight: size

        IconImage {
            visible: mark.iconSource !== ""
            anchors.centerIn: parent
            implicitSize: mark.size
            source: mark.iconSource
        }

        Glyph {
            objectName: "symbol"
            visible: mark.iconSource === ""
            anchors.centerIn: parent
            name: mark.symbol
            fill: mark.inverted ? 1 : 0
            font.pixelSize: mark.size
            color: mark.inverted ? Neon.redHi : Neon.cy
        }
    }
}
