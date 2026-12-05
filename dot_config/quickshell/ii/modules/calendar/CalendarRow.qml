import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One row of a calendar list (06 specs "List row").
Item {
    id: root

    required property var row
    property var feed: null // the FeedRow of a feed's row, for its tag
    property bool next: false
    property double now: Backend.now

    readonly property bool own: row.source === "local"
    readonly property bool done: row.done_at !== null
    readonly property bool past: row.end_at !== null && row.end_at <= now
    readonly property var style: feed === null ? null : CalendarText.slotStyle(feed.slot)

    signal openRequested(var row)
    signal tickRequested(var row)
    signal readOnlyRequested(var row)

    readonly property alias titleButton: tile

    property var _rowAtPress: null

    function _takeRowAtPress() {
        const pressed = _rowAtPress ?? row;
        _rowAtPress = null;
        return pressed;
    }

    function _space(pressed) {
        if (own)
            tickRequested(pressed);
        else
            readOnlyRequested(pressed);
    }

    implicitHeight: Math.max(36, content.implicitHeight + 8)
    implicitWidth: content.implicitWidth + 16

    RowLayout {
        id: content
        z: 1
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 8

        CheckCircle {
            visible: root.own
            done: root.done
            title: root.row.title
            downAction: () => root._rowAtPress = root.row
            onClicked: root.tickRequested(root._takeRowAtPress())
        }
        StyledText {
            Layout.preferredWidth: 104
            visible: root.row.start_at !== null
            text: root.row.all_day ? Translation.tr("All day") : root.row.start_at === null ? "" : CalendarText.timeText(root.row.start_at) + " – " + CalendarText.timeText(root.row.end_at)
            font.features: {
                "tnum": 1
            }
            color: Appearance.colors.colSubtext
            Accessible.ignored: true
        }
        StyledText {
            Layout.fillWidth: true
            text: root.row.title
            wrapMode: Text.Wrap
            font.strikeout: root.done && root.own
            color: root.done || root.past ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
            Accessible.ignored: true
        }
        StyledText {
            visible: root.next
            text: Translation.tr("Next")
            color: Appearance.colors.colPrimary
            Accessible.ignored: true
        }
        RowLayout {
            visible: root.feed !== null
            spacing: 4
            MaterialSymbol {
                text: root.style?.glyph ?? ""
                fill: 1
                iconSize: 14
                color: root.style === null ? "transparent" : Appearance.m3colors[root.style.role]
                Accessible.ignored: true
            }
            StyledText {
                text: root.feed?.label ?? ""
                color: Appearance.colors.colSubtext
                Accessible.ignored: true
            }
        }
        MaterialSymbol {
            visible: root.row.reminder
            text: "notifications"
            iconSize: 16
            color: Appearance.colors.colSubtext
            Accessible.ignored: true
        }
    }

    RippleButton {
        id: tile
        anchors.fill: parent
        padding: 0
        colBackground: Appearance.colors.colLayer2
        Accessible.name: root.feed === null ? root.row.title : CalendarText.fill(Translation.tr("%1, %2"), [root.row.title, root.feed.label])
        downAction: () => root._rowAtPress = root.row
        onClicked: root.openRequested(root._takeRowAtPress())
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Space || event.key === Qt.Key_X) {
                root._space(root.row);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.openRequested(root.row);
                event.accepted = true;
            }
        }
        contentItem: Item {}
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: root.next ? -4 : 0
        visible: root.next || tile.visualFocus
        radius: Appearance.rounding.small
        color: "transparent"
        border.width: 2
        border.color: Appearance.colors.colPrimary
    }
}
