pragma ComponentBehavior: Bound

import qs.modules.common
import Qt5Compat.GraphicalEffects
import QtQuick

Rectangle {
    id: root
    required property var entry
    property real maxWidth
    property real maxHeight

    readonly property int imageWidth: entry.width ?? 0
    readonly property int imageHeight: entry.height ?? 0
    readonly property real fitScale: Math.min(root.maxWidth / imageWidth, root.maxHeight / imageHeight, 1)

    color: Appearance.colors.colLayer1
    radius: Appearance.rounding.small
    implicitHeight: imageHeight * fitScale
    implicitWidth: imageWidth * fitScale

    Image {
        id: image
        anchors.fill: parent

        source: root.entry.image_path ? "file://" + root.entry.image_path : ""
        fillMode: Image.PreserveAspectFit
        antialiasing: true
        asynchronous: true

        width: root.imageWidth * root.fitScale
        height: root.imageHeight * root.fitScale
        sourceSize.width: width
        sourceSize.height: height

        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: image.width
                height: image.height
                radius: root.radius
            }
        }
    }
}
