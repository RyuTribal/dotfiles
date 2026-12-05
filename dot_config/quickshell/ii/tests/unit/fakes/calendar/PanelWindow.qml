import QtQuick

// Stands in for Quickshell's PanelWindow in calendar_root (backend_tests.sh): a Rectangle of the
// window's size inside the test's own window, so a test clicks it and types into it as the
// compositor would deliver input. `screen` is a 1920 by 1200 screen unless a test sets another.
Rectangle {
    property int exclusiveZone: 0
    property QtObject mask: null
    property var screen: ({
            name: "test",
            width: 1920,
            height: 1200
        })

    width: implicitWidth
    height: implicitHeight
}
