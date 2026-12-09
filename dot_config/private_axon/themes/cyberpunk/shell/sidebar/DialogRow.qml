import QtQuick
import QtQuick.Layouts
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// One row of a dialog's list (SidebarDialogs board .wr): 44 px at least, 18 px in from each side, over a
// line of the second line colour. `linked` is the row that is yours now (the joined network, the
// connected device), on the cyan fill; `open` is the row that unfolded or asks for a secret, on the
// raised ground. Its children are laid out in a column and stay clickable themselves: a click anywhere
// else is the row's.
Item {
    id: root

    default property alias content: column.data
    property bool active: false // the row stands for the current one: lib/ui ListRow's name
    property bool linked: active
    property bool open: false
    property int acceptedButtons: Qt.LeftButton
    readonly property bool hovered: area.containsMouse

    signal clicked(int button)

    implicitHeight: Math.max(44, column.implicitHeight + (open ? 26 : 20))

    Rectangle {
        anchors.fill: parent
        color: root.linked && !root.open ? Neon.cyFill : root.open ? Theme.faded(Neon.void2, 0.7) : area.pressed ? Neon.redFill : root.hovered ? Neon.void1 : "transparent"
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: root.open ? Neon.line : Neon.line2
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: root.acceptedButtons
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse.button)
    }

    ColumnLayout {
        id: column
        x: 18
        y: root.open ? 12 : (root.height - implicitHeight) / 2
        width: root.width - 36
        spacing: 12
    }
}
