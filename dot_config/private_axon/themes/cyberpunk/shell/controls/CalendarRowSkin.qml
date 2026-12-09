pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// lib/ui's CalendarRow in the skin (Skin.qml calendarRow), the Calendar board's agenda and undated rows:
// the row's own plate in the second line, cut at the bottom right, with an event's bar (EventChipSkin) in
// its colour down the left side; the edge lights in that colour under the pointer, and Next up takes the
// objective's yellow edge. The tick of my own row is the board's square check box: a 16 px box edged in
// the third ink, cyan with a void check once done.
EventChipSkin {
    function look(row) {
        const lit = row.next ? Neon.yel : markColour(row);
        return {
            edge: row.next ? Neon.yel : Neon.line2,
            hoverEdge: lit,
            pressEdge: lit,
            cut: 6
        };
    }

    readonly property Component tick: Component {
        Item {
            id: tick

            required property CalendarRow.CheckCircle control
            readonly property bool done: control.done

            anchors.fill: parent

            Rectangle {
                objectName: "tickBox"
                anchors.centerIn: parent
                width: 16
                height: 16
                color: tick.done ? Neon.cy : "transparent"
                border.width: tick.done ? 0 : 1
                border.color: Neon.ink3
            }
            Icon {
                anchors.centerIn: parent
                visible: tick.done
                name: "check"
                font.pixelSize: 14
                color: Neon.void0
                Accessible.ignored: true
            }
        }
    }
}
