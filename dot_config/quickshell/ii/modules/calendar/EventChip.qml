import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// `acted(kind, row, opener)` asks the host to "open", "tick", "edit" or "delete" the row.
Item {
    id: root

    required property var row
    property var feed: null
    property string variant: "grid" // "grid", "allday" or "month"
    property bool narrow: false
    property bool showStart: true
    property bool next: false
    property double now: Backend.now

    readonly property bool own: row.source === "local"
    readonly property bool done: row.done_at !== null
    readonly property bool past: row.end_at !== null && row.end_at <= now
    readonly property var style: feed === null ? null : CalendarText.slotStyle(feed.slot)
    readonly property bool outlined: style !== null && style.fill !== style.role
    readonly property color markColor: style === null ? Appearance.colors.colPrimary : Appearance.m3colors[style.role]
    readonly property color fillColor: past ? Appearance.colors.colLayer2 : style === null ? Appearance.colors.colSecondaryContainer : Appearance.m3colors[style.fill]
    readonly property color textColor: past ? Appearance.colors.colSubtext : style === null ? Appearance.colors.colOnSecondaryContainer : Appearance.m3colors[style.on]
    readonly property string calendarName: feed?.label ?? Translation.tr("My events")
    readonly property string title: row.title === "" ? Translation.tr("(No title)") : row.title
    readonly property string timeLine: row.all_day ? "" : CalendarText.fill(Translation.tr("%1 to %2"), [CalendarText.timeText(row.start_at), CalendarText.timeText(row.end_at)])
    readonly property bool showsTimeLine: variant === "grid" && !narrow && row.end_at - row.start_at >= 3600000
    readonly property bool showsLead: !narrow && (!own || done)
    readonly property bool cut: titleText.truncated
    readonly property alias button: button

    signal acted(string kind, var row, Item opener)

    property var _rowAtPress: null

    function _act(kind) {
        const pressed = _rowAtPress ?? row;
        _rowAtPress = null;
        acted(kind, pressed, button);
    }

    implicitHeight: variant === "month" ? 26 : Math.max(26, lineMetrics.height + 8)

    FontMetrics {
        id: lineMetrics
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.weight: Font.Medium
    }

    RippleButton {
        id: button
        anchors.fill: parent
        padding: 0
        buttonRadius: 4
        colBackground: root.fillColor
        colBackgroundHover: ColorUtils.mix(root.fillColor, root.textColor, 0.88)
        colRipple: ColorUtils.mix(root.fillColor, root.textColor, 0.8)
        Accessible.name: CalendarText.fill(root.done ? Translation.tr("%1, %2, done") : Translation.tr("%1, %2"), [root.title, root.calendarName])
        downAction: () => root._rowAtPress = root.row
        onClicked: root._act("open")
        Keys.onPressed: event => {
            const kinds = {
                [Qt.Key_Return]: "open",
                [Qt.Key_Enter]: "open",
                [Qt.Key_Space]: "tick",
                [Qt.Key_X]: "tick",
                [Qt.Key_E]: "edit",
                [Qt.Key_Delete]: "delete",
                [Qt.Key_Backspace]: "delete"
            };
            const kind = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier) ? undefined : kinds[event.key];
            if (kind === undefined)
                return;
            root.acted(kind, root.row, button);
            event.accepted = true;
        }

        contentItem: Item {
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 4
                anchors.topMargin: root.variant === "month" ? 0 : 4
                anchors.bottomMargin: root.variant === "month" ? 0 : 4
                spacing: 4

                MaterialSymbol {
                    Layout.alignment: root.variant === "month" ? Qt.AlignVCenter : Qt.AlignTop
                    visible: root.showsLead
                    text: root.done ? "check_circle" : root.style?.glyph ?? ""
                    fill: 1
                    iconSize: 14
                    color: root.style === null ? root.textColor : root.markColor
                    Accessible.ignored: true
                }
                StyledText {
                    Layout.alignment: Qt.AlignVCenter
                    visible: root.variant === "month" && root.showStart && !root.row.all_day
                    text: CalendarText.timeText(root.row.start_at)
                    color: root.textColor
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.strikeout: root.done
                    Accessible.ignored: true
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 0

                    StyledText {
                        id: titleText
                        Layout.fillWidth: true
                        Layout.fillHeight: root.variant === "month"
                        text: root.title
                        color: root.textColor
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: Font.Medium
                        font.strikeout: root.done
                        wrapMode: root.variant === "grid" ? Text.WordWrap : Text.NoWrap
                        maximumLineCount: root.variant === "grid" ? Math.max(1, Math.floor((root.height - 8 - (root.showsTimeLine ? timeText.implicitHeight : 0)) / lineMetrics.height)) : 1
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignTop
                        Accessible.ignored: true
                    }
                    StyledText {
                        id: timeText
                        visible: root.showsTimeLine
                        text: root.timeLine
                        color: root.textColor
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.strikeout: root.done
                        Accessible.ignored: true
                    }
                    Item {
                        Layout.fillHeight: true
                        visible: root.variant !== "month"
                    }
                }
                MaterialSymbol {
                    Layout.alignment: Qt.AlignTop
                    visible: root.next
                    text: "arrow_forward"
                    iconSize: 14
                    color: root.textColor
                    Accessible.ignored: true
                }
            }
        }

        StyledToolTip {
            content: root.row.title
            extraVisibleCondition: root.cut
            alternativeVisibleCondition: root.cut && button.activeFocus
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: root.outlined || root.past || root.next
        radius: 4
        color: "transparent"
        border.width: 2
        border.color: root.next ? Appearance.colors.colPrimary : root.markColor
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 3
        visible: button.visualFocus
        radius: 3
        color: "transparent"
        border.width: 2
        border.color: root.textColor
    }
}
