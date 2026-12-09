pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.axon
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// A month cell's first event: a strip of the red fill with a 2 px mark at its left, red for my own
// events and the third ink for a calendar's, whose glyph leads the title; cyan framed while it is Next
// up, dim once past. It only shows: the cell is the target.
CutFrame {
    id: root

    required property var row
    property var feed: null
    property bool next: false
    property bool onToday: false
    property double now: Axon.now
    readonly property bool past: row.end_at !== null && row.end_at <= now
    readonly property var style: feed === null ? null : DomainScripts.calendar.slotStyle(feed.slot)

    cut: 4
    cutTopRight: false
    cutBottomRight: true
    fill: onToday ? Theme.faded(Neon.void0, 0.35) : past ? Theme.faded(Neon.void3, 0.5) : Neon.redFill
    border: next ? Neon.cy : "transparent"
    Accessible.ignored: true

    Rectangle {
        x: 1
        y: 1
        width: 2
        height: parent.height - 2
        color: root.feed === null ? Neon.red : Neon.ink3
    }

    Row {
        x: 7
        width: parent.width - 11
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Glyph {
            visible: root.style !== null
            anchors.verticalCenter: parent.verticalCenter
            name: root.style?.glyph ?? ""
            fill: 1
            font.pixelSize: 10
            color: Neon.ink3
        }

        Line {
            width: parent.width - (root.style !== null ? 14 : 0)
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.title === "" ? "(No title)" : root.row.title
            textFormat: Text.PlainText
            font.family: Type.ui
            font.weight: Font.DemiBold
            font.pixelSize: 11
            font.strikeout: root.row.done_at !== null && root.row.source === "local"
            color: root.onToday ? Neon.void0 : root.past ? Neon.ink3 : Neon.ink
            elide: Text.ElideRight
        }
    }
}
