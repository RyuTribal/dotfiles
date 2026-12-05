import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// What a list or view says while it has nothing (06 specs "Empty state"): an icon, the sentence from
// copy.md and an optional button.
ColumnLayout {
    id: root

    property string icon: "event_available"
    property string text: ""
    property string actionText: ""

    signal action

    spacing: 8

    MaterialSymbol {
        Layout.alignment: Qt.AlignHCenter
        text: root.icon
        iconSize: 22
        color: Appearance.colors.colSubtext
        Accessible.ignored: true
    }
    StyledText {
        Layout.fillWidth: true
        Layout.maximumWidth: 560
        Layout.alignment: Qt.AlignHCenter
        horizontalAlignment: Text.AlignHCenter
        text: root.text
        wrapMode: Text.Wrap
    }
    RippleButton {
        Layout.alignment: Qt.AlignHCenter
        visible: root.actionText !== ""
        colBackground: Appearance.colors.colPrimary
        colBackgroundHover: Appearance.colors.colPrimaryHover
        colRipple: Appearance.colors.colPrimaryActive
        Accessible.name: root.actionText
        onClicked: root.action()
        contentItem: StyledText {
            text: root.actionText
            color: Appearance.colors.colOnPrimary
        }
    }
}
