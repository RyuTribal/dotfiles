import QtQuick

Item {
    id: root

    property Item hoverTarget
    default property Item contentItem
    property bool active: false
    property real popupBackgroundMargin: 0

    readonly property QtObject qsProxy: QtObject {
        readonly property Item contentItem: root
        readonly property bool visible: root.visible
        readonly property real width: root.width
        readonly property real height: root.height
        readonly property var anchors: ({
                top: true,
                bottom: false,
                left: true,
                right: false
            })
        readonly property var margins: ({
                top: 40,
                bottom: 0,
                left: 0,
                right: 0
            })
        readonly property QtObject screen: QtObject {
            readonly property real height: 1080
        }
    }

    visible: active
    implicitWidth: root.contentItem.implicitWidth
    implicitHeight: root.contentItem.implicitHeight
    children: [root.contentItem]
}
