import qs
import qs.modules.common
import qs.modules.common.widgets
import QtQuick

// The tick of an own row (06 specs "Check circle"). Space or a click is the tick; the host acts on it.
RippleButton {
    id: root

    property bool done: false
    property string title: ""

    implicitWidth: 24
    implicitHeight: 24
    padding: 0
    buttonRadius: Appearance.rounding.full
    Accessible.role: Accessible.CheckBox
    Accessible.checkable: true
    Accessible.checked: done
    Accessible.name: done ? Translation.tr("Mark %1 not done").arg(title) : Translation.tr("Mark %1 done").arg(title)

    contentItem: Item {
        Rectangle {
            anchors.centerIn: parent
            width: 20
            height: 20
            radius: width / 2
            color: root.done ? Appearance.colors.colPrimary : Appearance.colors.colLayer1
            border.width: root.done ? 0 : 2
            border.color: Appearance.colors.colOutline
        }
        MaterialSymbol {
            anchors.centerIn: parent
            visible: root.done
            text: "check"
            iconSize: 16
            color: Appearance.colors.colOnPrimary
            Accessible.ignored: true
        }
        Rectangle {
            anchors.fill: parent
            visible: root.visualFocus
            radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: Appearance.colors.colPrimary
        }
    }
}
