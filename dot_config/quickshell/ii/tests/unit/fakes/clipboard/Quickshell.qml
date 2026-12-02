pragma Singleton

import QtQuick

// Stands in for Quickshell's global object in tst_clipboard_views.qml: execDetached records each
// command in `launched` instead of starting it, and clipboardText is a plain property the test reads,
// so a copy that bypassed axon shows up there and nothing reaches the compositor's clipboard.
QtObject {
    property string clipboardText: ""
    property var launched: []

    function execDetached(command) {
        launched.push(command);
    }

    function iconPath(name, check) {
        return "";
    }
}
