import QtQuick

// Stands in for Quickshell.Hyprland's HyprlandFocusGrab in calendar_root: it holds its windows and
// whether it is active; a test emits `cleared` as Hyprland does when a click lands outside them.
QtObject {
    property var windows: []
    property bool active: false

    signal cleared
}
