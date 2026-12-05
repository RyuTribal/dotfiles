import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// `hidden` holds the keys of the calendars whose chips the views leave out ("local" for the own events).
ColumnLayout {
    id: root

    property var hidden: ({})
    readonly property alias addButton: addButton
    readonly property alias boxes: boxes

    signal toggled(string key, bool shown)
    signal editRequested(var feed, Item opener)
    signal addRequested(Item opener)

    function ageText(feed) {
        if (feed.fetched_at === null)
            return "";
        const time = CalendarText.timeText(feed.fetched_at);
        if (feed.status === "ok")
            return Translation.tr("as of %1").arg(time);
        if (feed.status === "offline")
            return Translation.tr("offline, as of %1").arg(time);
        const error = feed.error ?? {};
        return CalendarText.fill(Translation.tr("%1, as of %2"), [CalendarText.refusalText(error.code ?? "", error.details?.reason ?? "", error.message ?? "", Translation.tr), time]);
    }

    spacing: 4

    StyledText {
        text: Translation.tr("Calendars")
        font.pixelSize: Appearance.font.pixelSize.smaller
        font.weight: Font.Medium
        Accessible.role: Accessible.Heading
    }

    CalendarCheckBox {
        Layout.fillWidth: true
        label: Translation.tr("My events")
        slot: -1
        checked: !root.hidden.local
        onToggled: root.toggled("local", checked)
    }

    Repeater {
        id: boxes
        model: RowModel {
            rows: Calendar.feeds
        }
        delegate: RowLayout {
            id: feedRow
            required property var modelData
            readonly property string age: root.ageText(modelData)
            Layout.fillWidth: true
            spacing: 2

            CalendarCheckBox {
                Layout.fillWidth: true
                label: feedRow.age === "" ? feedRow.modelData.label : CalendarText.fill(Translation.tr("%1, %2"), [feedRow.modelData.label, feedRow.age])
                slot: feedRow.modelData.slot
                checked: !root.hidden[feedRow.modelData.id]
                onToggled: root.toggled(feedRow.modelData.id, checked)
            }
            RippleButton {
                id: edit
                implicitWidth: 30
                implicitHeight: 30
                buttonRadius: Appearance.rounding.full
                Accessible.name: Translation.tr("Edit %1").arg(feedRow.modelData.label)
                onClicked: root.editRequested(feedRow.modelData, edit)
                contentItem: MaterialSymbol {
                    text: "edit"
                    iconSize: 19
                    horizontalAlignment: Text.AlignHCenter
                    color: Appearance.colors.colOnLayer1
                    Accessible.ignored: true
                }
            }
        }
    }

    RippleButtonWithIcon {
        id: addButton
        materialIcon: "add"
        mainText: Translation.tr("Add calendar")
        Accessible.name: mainText
        onClicked: root.addRequested(addButton)
    }
}
