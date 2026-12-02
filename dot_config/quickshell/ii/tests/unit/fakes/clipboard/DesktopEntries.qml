pragma Singleton

import QtQuick

// Stands in for Quickshell's desktop entries: tst_search_matcher.qml sets applications.values to its
// own DesktopEntry objects for AppSearch to list. heuristicLookup, used only by AppSearch.guessIcon,
// finds nothing.
QtObject {
    property QtObject applications: QtObject {
        property var values: []
    }

    function heuristicLookup(name) {
        return null;
    }
}
