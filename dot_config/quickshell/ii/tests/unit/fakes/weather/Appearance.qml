pragma Singleton

import QtQuick

// Stands in for modules/common/Appearance.qml in tst_weather_views.qml: the keys the weather views,
// WeatherTab and its Appear, the calendar's StatusLine, RippleButton, StyledToolTip, BarGroup and
// TopMenuContent read.
QtObject {
    property QtObject colors: QtObject {
        property color colError: "#b00020"
        property color colLayer1: "#f0f0f0"
        property color colLayer1Hover: "#e0e0e0"
        property color colLayer1Active: "#d0d0d0"
        property color colLayer2: "#e8e8e8"
        property color colLayer2Hover: "#d8d8d8"
        property color colLayer2Active: "#c8c8c8"
        property color colOnLayer1: "#111111"
        property color colOnSurfaceVariant: "#222222"
        property color colOnTooltip: "#ffffff"
        property color colTooltip: "#333333"
        property color colPrimary: "#65558f"
        property color colPrimaryContainer: "#e8def8"
        property color colOnPrimaryContainer: "#1d192b"
        property color colSecondaryContainer: "#e8def8"
        property color colPrimaryHover: "#77699c"
        property color colPrimaryActive: "#d6cee2"
        property color colSubtext: "#777777"
        property color colSurfaceContainerHigh: "#eeeeee"
    }
    property QtObject font: QtObject {
        property QtObject pixelSize: QtObject {
            property real smallest: 10
            property real smaller: 12
            property real small: 15
            property real normal: 16
            property real large: 17
            property real larger: 19
            property real huge: 22
        }
    }
    property QtObject rounding: QtObject {
        property real verysmall: 8
        property real small: 12
        property real normal: 17
        property real full: 9999
    }
    property QtObject sizes: QtObject {
        property real barHeight: 40
        property real baseBarHeight: 40
    }
    // Every duration is 0 unless a test sets it, so a view test never waits for motion it does not test.
    property QtObject animation: QtObject {
        property QtObject elementMove: QtObject {
            property real velocity: 650
        }
        property QtObject elementMoveEnter: QtObject {
            property int duration: 0
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1]
        }
        property QtObject elementMoveFast: QtObject {
            property int duration: 0
            property int type: Easing.BezierSpline
            property list<real> bezierCurve: [0.34, 0.80, 0.34, 1.00, 1, 1]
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
    }
    property QtObject animationCurves: QtObject {
        property list<real> standardDecel: [0, 0, 0, 1, 1, 1]
        property real expressiveFastSpatialDuration: 0
        property real expressiveDefaultSpatialDuration: 0
        property real expressiveSlowSpatialDuration: 0
        property real expressiveEffectsDuration: 0
    }
}
