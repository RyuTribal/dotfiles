import QtQuick
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.sweep_panel as Base

// One entry of the listed directory (Sweep board .row): its share of the largest entry as a bar behind
// it, its size in mono, its name, a directory's in cyan, and the chip that stages it in the trash or takes
// it back. A staged row is struck through in hot red over red stripes, its chip an undo in cyan. Hovered
// the row takes a red frame and red ground. A click on a directory that is not staged opens it.
Item {
    id: root

    required property var modelData
    property real largest: 1
    property bool canStage: false
    readonly property string sizeText: Base.SweepPanelScripts.sweepPanel.human(modelData.size)
    readonly property string nameText: modelData.name + (modelData.dir ? "/" : "")
    readonly property bool marked: modelData.marked
    readonly property bool hot: area.containsMouse || mark.hovered

    signal opened(string id)
    signal markToggled(string id, bool marked)

    objectName: `row:${modelData.id}`
    implicitHeight: 36

    Rectangle {
        anchors.fill: parent
        color: root.hot ? Theme.faded(Neon.redFill, 0.75) : Theme.faded(Neon.void2, 0.6)
        border.width: 1
        border.color: root.hot ? Neon.red : "transparent"
    }

    Rectangle {
        objectName: "share"
        visible: !root.marked
        width: parent.width * (root.modelData.size / root.largest)
        height: parent.height
        color: Theme.faded(Neon.cyLo, 0.3)
    }

    Hatch {
        objectName: "stagedShare"
        visible: root.marked
        width: parent.width * (root.modelData.size / root.largest)
        height: parent.height
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.modelData.dir && !root.marked ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.modelData.dir && !root.marked)
                root.opened(root.modelData.id);
        }
    }

    Line {
        objectName: "size"
        x: 8
        width: 76
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: root.sizeText
        font.family: Type.mono
        font.pixelSize: 12
        color: root.marked ? Neon.redHi : Neon.ink
    }

    Line {
        objectName: "name"
        x: 8 + 76 + 12
        width: mark.x - 12 - x
        anchors.verticalCenter: parent.verticalCenter
        text: root.nameText
        textFormat: Text.PlainText
        elide: Text.ElideMiddle
        font.family: Type.ui
        font.weight: Font.DemiBold
        font.pixelSize: 14
        font.letterSpacing: Type.tracking(0.02, 14)
        font.strikeout: root.marked
        color: root.marked ? Neon.redHi : root.modelData.dir ? Neon.cy : Neon.ink
    }

    GlyphButton {
        id: mark
        objectName: `mark:${root.modelData.id}`
        anchors.right: parent.right
        anchors.rightMargin: 1
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: 36
        look: root.hot ? ({
                tone: "quiet",
                cut: 6,
                ink: Neon.redHi,
                edge: Neon.red
            }) : root.marked ? ({
                tone: "cy",
                cut: 6,
                edge: Neon.cyLo
            }) : ({
                tone: "dim",
                cut: 6
            })
        symbol: root.marked ? "undo" : "close"
        symbolSize: 16
        needsAxon: true
        enabled: root.canStage
        Accessible.name: root.marked ? `Unstage ${root.modelData.name}` : `Stage ${root.modelData.name} for deletion`
        onClicked: root.markToggled(root.modelData.id, root.marked)
    }
}
