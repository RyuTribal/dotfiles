pragma Singleton

import QtQuick

// Stands in for modules/common/Appearance.qml in calendar_root (backend_tests.sh): every colour role,
// font, size and rounding the calendar views read answers with a fixed value, and every animation runs
// in 0 ms, so a view test never waits for motion it does not test.
QtObject {
    id: root

    property var colors: new Proxy({}, {
        get: () => "#808080"
    })
    property var m3colors: colors
    property var rounding: new Proxy({}, {
        get: () => 12
    })
    property var font: ({
            family: new Proxy({}, {
                get: () => "sans-serif"
            }),
            pixelSize: new Proxy({}, {
                get: () => 15
            })
        })
    property var sizes: new Proxy({}, {
        get: () => 40
    })
    // The live curves' keys, each linear, and its four durations, each 0 unless a test sets it.
    property QtObject animationCurves: QtObject {
        property list<real> expressiveFastSpatial: [0, 0, 1, 1, 1, 1]
        property list<real> expressiveDefaultSpatial: [0, 0, 1, 1, 1, 1]
        property list<real> expressiveSlowSpatial: [0, 0, 1, 1, 1, 1]
        property list<real> expressiveEffects: [0, 0, 1, 1, 1, 1]
        property list<real> emphasized: [0, 0, 1, 1, 1, 1]
        property list<real> emphasizedFirstHalf: [0, 0, 1, 1]
        property list<real> emphasizedLastHalf: [0, 0, 1, 1]
        property list<real> emphasizedAccel: [0, 0, 1, 1, 1, 1]
        property list<real> emphasizedDecel: [0, 0, 1, 1, 1, 1]
        property list<real> standard: [0, 0, 1, 1, 1, 1]
        property list<real> standardAccel: [0, 0, 1, 1, 1, 1]
        property list<real> standardDecel: [0, 0, 1, 1, 1, 1]
        property real expressiveFastSpatialDuration: 0
        property real expressiveDefaultSpatialDuration: 0
        property real expressiveSlowSpatialDuration: 0
        property real expressiveEffectsDuration: 0
    }
    property QtObject motion: QtObject {
        property int duration: 0
        property int type: Easing.Linear
        property list<real> bezierCurve: [0, 0, 1, 1, 1, 1]
        property real velocity: 650
        property Component numberAnimation: Component {
            NumberAnimation {
                duration: 0
            }
        }
        property Component colorAnimation: Component {
            ColorAnimation {
                duration: 0
            }
        }
    }
    property var animation: new Proxy({}, {
        get: () => root.motion
    })
}
