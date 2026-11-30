import QtQuick

Item {
    id: root

    property bool anchoredTop: true
    property bool anchoredBottom: false
    property real marginTop: 0
    property real marginBottom: 0
    property real screenHeight: 1080

    readonly property QtObject qsProxy: QtObject {
        readonly property Item contentItem: root
        readonly property bool visible: root.visible
        readonly property real width: root.width
        readonly property real height: root.height
        readonly property var anchors: ({
                top: root.anchoredTop,
                bottom: root.anchoredBottom,
                left: true,
                right: true
            })
        readonly property var margins: ({
                top: root.marginTop,
                bottom: root.marginBottom,
                left: 0,
                right: 0
            })
        readonly property QtObject screen: QtObject {
            readonly property real height: root.screenHeight
        }
    }
}
