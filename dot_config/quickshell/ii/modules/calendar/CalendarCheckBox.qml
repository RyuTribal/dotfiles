import "../../services/calendar.js" as CalendarText
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// A calendar's show box in the Calendars list (06 specs "Checkbox"). `slot` is the calendar's slot
// (calendar.js slotStyle); slot -1 is the own events' accent.
RippleButton {
    id: root

    property string label: ""
    property int slot: -1
    readonly property var style: slot < 0 ? null : CalendarText.slotStyle(slot)

    checkable: true
    padding: 4
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: checked
    Accessible.name: label

    contentItem: RowLayout {
        spacing: 8

        Rectangle {
            implicitWidth: 24
            implicitHeight: 24
            radius: 2
            color: !root.checked ? Appearance.colors.colLayer1 : root.style === null ? Appearance.colors.colPrimary : Appearance.m3colors[root.style.fill]
            border.width: !root.checked || (root.style !== null && root.style.fill !== root.style.role) ? 2 : 0
            border.color: root.checked && root.style !== null ? Appearance.m3colors[root.style.role] : Appearance.colors.colOutline

            MaterialSymbol {
                anchors.centerIn: parent
                visible: root.checked
                text: "check"
                iconSize: 18
                color: root.style === null ? Appearance.colors.colOnPrimary : Appearance.m3colors[root.style.on]
                Accessible.ignored: true
            }
            Rectangle {
                anchors.fill: parent
                anchors.margins: -3
                visible: root.visualFocus
                radius: 4
                color: "transparent"
                border.width: 2
                border.color: Appearance.colors.colPrimary
            }
        }
        MaterialSymbol {
            visible: root.style !== null
            text: root.style?.glyph ?? ""
            iconSize: 16
            fill: 1
            color: root.style === null ? "transparent" : Appearance.m3colors[root.style.role]
            Accessible.ignored: true
        }
        StyledText {
            Layout.fillWidth: true
            text: root.label
            wrapMode: Text.Wrap
            Accessible.ignored: true
        }
    }
}
