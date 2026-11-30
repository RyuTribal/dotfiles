pragma Singleton

import QtQuick

QtObject {
    property QtObject colors: QtObject {
        property color colSecondaryContainer: "#cccccc"
        property color colSecondaryContainerHover: "#bbbbbb"
        property color colSecondaryContainerActive: "#aaaaaa"
        property color colOnSecondaryContainer: "#111111"
        property color colOnLayer0: "#222222"
        property color colOnLayer2: "#333333"
        property color colSubtext: "#777777"
        property color colSurfaceContainer: "#f0f0f0"
        property color colLayer0Border: "#999999"
        property color colLayer1Hover: "#e0e0e0"
    }
    property QtObject sizes: QtObject {
        property real barHeight: 40
        property real verticalBarWidth: 46
    }
    property QtObject rounding: QtObject {
        property real small: 8
    }
    property QtObject font: QtObject {
        property QtObject pixelSize: QtObject {
            property real larger: 17
        }
    }
    property QtObject animation: QtObject {
        property QtObject elementMoveFast: QtObject {
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: 0
                }
            }
        }
    }
}
