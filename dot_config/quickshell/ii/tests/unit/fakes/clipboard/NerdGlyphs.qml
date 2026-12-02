pragma Singleton

import QtQuick

// Stands in for services/NerdGlyphs.qml in tst_clipboard_views.qml: the test sets `list`, fuzzyQuery
// returns all of it unfiltered so the test decides the glyph rows, and load starts no process.
QtObject {
    property bool loading: false
    property var list: []

    function load(force) {
    }

    function fuzzyQuery(search) {
        return list;
    }
}
