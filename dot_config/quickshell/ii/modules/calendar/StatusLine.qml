import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// The one line under a view for a status, a refusal or a calendar's trouble (06 specs "Status line").
// An empty message takes no room.
Rectangle {
    id: root

    property string text: ""
    property string kind: "info" // "info", "warn" or "error"
    property string actionText: ""

    signal action

    readonly property var _look: ({
            info: {
                icon: "info",
                iconColor: Appearance.colors.colSubtext,
                textColor: Appearance.colors.colOnLayer1
            },
            warn: {
                icon: "warning",
                iconColor: Appearance.colors.colOnLayer1,
                textColor: Appearance.colors.colOnLayer1
            },
            error: {
                icon: "error",
                iconColor: Appearance.colors.colError,
                textColor: Appearance.colors.colError
            }
        })[kind]

    visible: text !== ""
    implicitHeight: visible ? line.implicitHeight + 16 : 0
    radius: Appearance.rounding.small
    color: Appearance.colors.colLayer2
    Accessible.role: Accessible.StaticText
    Accessible.name: text

    RowLayout {
        id: line
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.topMargin: 8
        anchors.bottomMargin: 8
        spacing: 8

        MaterialSymbol {
            Layout.alignment: Qt.AlignTop
            text: root._look.icon
            iconSize: 19
            color: root._look.iconColor
            Accessible.ignored: true
        }
        StyledText {
            Layout.fillWidth: true
            text: root.text
            wrapMode: Text.Wrap
            color: root._look.textColor
            Accessible.ignored: true
        }
        RippleButton {
            id: actionButton
            visible: root.actionText !== ""
            Accessible.name: root.actionText
            onClicked: root.action()
            contentItem: StyledText {
                text: root.actionText
                color: Appearance.colors.colPrimary
                font.underline: actionButton.visualFocus
            }
        }
    }
}
