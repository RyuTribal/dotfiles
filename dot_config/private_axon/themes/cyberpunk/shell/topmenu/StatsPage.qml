pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.themes.cyberpunk.shell.kit

// The Stats tab (Stats board): the Claude pane on the left, a rule, the system pane on the right. The
// foot says the stats are read only while the tab shows.
RowLayout {
    id: root

    property bool showing: false
    readonly property var foot: [
        {
            keys: [],
            label: "Stats read only while this tab is open"
        }
    ]

    spacing: 20

    ClaudePane {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
        showing: root.showing
    }

    VRule {
        Layout.fillHeight: true
    }

    SystemPane {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredWidth: 1
    }
}
