pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// A key hint (the boards' .hint): its keys, then what they do as a third-ink label.
Row {
    id: root

    property var keys: [] // key texts; one that starts with "arrow" is drawn as that Material Symbol
    property string what

    spacing: 6

    Repeater {
        model: root.keys

        KeyCap {
            required property string modelData
            text: modelData.startsWith("arrow") ? "" : modelData
            symbol: modelData.startsWith("arrow") ? modelData : ""
        }
    }

    Lbl {
        anchors.verticalCenter: parent.verticalCenter
        tone: "ink"
        text: root.what
    }
}
