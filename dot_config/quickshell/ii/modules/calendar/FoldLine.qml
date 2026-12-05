import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// The fold of a list (06 specs "Fold"): how many rows it holds back ("3 earlier today") and one
// link-like button, Show earlier or Hide earlier for rows it expands in place, Open calendar for rows
// shown elsewhere.
RowLayout {
    id: root

    property string text: ""
    property string actionText: ""
    property bool expandable: true
    property bool expanded: false

    signal activated

    spacing: 8

    StyledText {
        text: root.text
        color: Appearance.colors.colSubtext
    }
    RippleButton {
        id: link
        visible: root.actionText !== ""
        Accessible.name: root.actionText
        Accessible.expandable: root.expandable
        Accessible.expanded: root.expanded
        onClicked: root.activated()
        contentItem: StyledText {
            text: root.actionText
            color: Appearance.colors.colPrimary
            font.underline: link.visualFocus
        }
    }
}
