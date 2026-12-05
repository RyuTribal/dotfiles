pragma Singleton

import QtQuick

// Stands in for services/Clipboard.qml in calendar_root: only the current entry's id, which the Add
// calendar dialog sends with a pasted link. A test sets it to the entry its paste stands for.
QtObject {
    property string currentId: ""
}
