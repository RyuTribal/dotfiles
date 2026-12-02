pragma Singleton

import QtQuick

QtObject {
    id: root

    property var colors: new Proxy({}, {
        get: () => "#808080"
    })
    property var m3colors: colors
    property var rounding: new Proxy({}, {
        get: () => 4
    })
    property var font: ({
            family: new Proxy({}, {
                get: () => "sans-serif"
            }),
            pixelSize: new Proxy({}, {
                get: () => 14
            })
        })
    property var sizes: ({
            elevationMargin: 10,
            searchWidthCollapsed: 260,
            searchWidth: 450
        })
    property QtObject animationCurves: QtObject {
        readonly property list<real> expressiveFastSpatial: [0.42, 1.67, 0.21, 0.90, 1, 1]
    }
    property QtObject animation: QtObject {
        property QtObject elementMove: QtObject {
            property int duration: 1
            property int type: Easing.Linear
            property list<real> bezierCurve: [0, 0, 1, 1, 1, 1]
            property Component numberAnimation: Component {
                NumberAnimation {
                    duration: 1
                }
            }
        }
        property QtObject elementMoveFast: elementMove
    }
}
