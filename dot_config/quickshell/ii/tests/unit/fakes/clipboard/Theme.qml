pragma Singleton

import QtQuick

// SearchWidget's dark and light actions call setMode and its accent colour action setKnob; both do
// nothing here, and hasSeedKnob is false, so the accent colour action is not listed.
QtObject {
    property bool hasSeedKnob: false

    function setMode(mode) {
    }

    function setKnob(key, value) {
    }
}
