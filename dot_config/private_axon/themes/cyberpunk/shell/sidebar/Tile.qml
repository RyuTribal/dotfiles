pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.lib.theme
import qs.lib.ui as UI
import qs.themes.cyberpunk.shell.kit

// One quick toggle (Sidebar board .qc): a square tile cut at the bottom right, its name and a line of
// state under it. The tile's pip and its icon say the state: `toggled` is on (a red tile, the pip lit),
// `automatic` is run by a schedule and not on now (the red-mid frame, the pip half lit), else off. A
// toggle with a second action on the right click (`altAction`) carries a corner flag; `steps` draws one
// pip per step of a cycle with `step` lit (power mode). Hovered the tile lights red; with keyboard focus
// cyan brackets frame it.
Column {
    id: root

    property string icon
    property string tip
    property string name
    property string status
    property string statusTone: "ink"
    property bool toggled: false
    property bool automatic: false
    property bool altAction: false
    property bool needsAxon: false
    property int steps: 0
    property int step: -1
    property real size: 64
    readonly property alias hovered: tile.hovered
    readonly property string look: toggled ? "on" : automatic ? "auto" : "off"
    readonly property color ink: look === "on" ? Neon.redHi : look === "auto" ? Neon.ink2 : hovered && tile.usable ? Neon.redHi : Neon.ink3

    signal clicked(int button)
    signal activated
    signal altActivated

    spacing: 6

    UI.Button {
        id: tile
        objectName: "tileButton"
        anchors.horizontalCenter: parent.horizontalCenter
        width: root.size
        height: root.size
        look: ({
                tone: "bare"
            })
        focusable: true
        needsAxon: root.needsAxon
        acceptedButtons: root.altAction ? Qt.LeftButton | Qt.RightButton : Qt.LeftButton
        Accessible.name: root.name
        onClicked: button => {
            root.clicked(button);
            if (button === Qt.RightButton)
                root.altActivated();
            else
                root.activated();
        }

        CutFrame {
            anchors.fill: parent
            cut: 8
            cutTopRight: false
            cutBottomRight: true
            fill: root.look === "on" ? Neon.redFill : root.look === "auto" ? Theme.faded(Neon.void2, 0.7) : root.hovered && tile.usable ? Neon.redFill : Theme.faded(Neon.void1, 0.55)
            border: root.look === "on" ? Neon.red : root.look === "auto" ? Neon.redMid : root.hovered && tile.usable ? Neon.red : Neon.line2
        }

        // The state pip at the top left: lit while on, half lit while automatic.
        Rectangle {
            objectName: "pip"
            x: 6
            y: 6
            width: 6
            height: 6
            color: root.look === "on" ? Neon.redHi : "transparent"
            border.width: 1
            border.color: root.look === "on" ? Neon.redHi : root.look === "auto" ? Neon.redMid : Neon.ink3

            Shape {
                anchors.fill: parent
                visible: root.look === "auto"
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: Neon.redMid
                    strokeWidth: -1
                    PathPolyline {
                        path: [Qt.point(0, 0), Qt.point(6, 0), Qt.point(0, 6), Qt.point(0, 0)]
                    }
                }
            }
        }

        // The corner flag of a toggle with a right-click action.
        Shape {
            objectName: "more"
            visible: root.altAction
            x: parent.width - 11
            y: 5
            width: 6
            height: 6
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: root.look === "on" ? Neon.redHi : root.look === "auto" ? Neon.redMid : Neon.ink3
                strokeWidth: -1
                PathPolyline {
                    path: [Qt.point(0, 0), Qt.point(6, 0), Qt.point(6, 6), Qt.point(0, 0)]
                }
            }
        }

        Glyph {
            objectName: "tileIcon"
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.steps > 0 ? -4 : 0
            name: root.icon
            fill: root.look === "on" ? 1 : 0
            font.pixelSize: 26
            color: root.ink
        }

        Row {
            objectName: "steps"
            visible: root.steps > 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 7
            spacing: 3

            Repeater {
                model: root.steps

                Rectangle {
                    required property int index

                    width: 9
                    height: 4
                    color: index === root.step ? Neon.ink2 : "transparent"
                    border.width: 1
                    border.color: index === root.step ? Neon.ink2 : Neon.ink3
                }
            }
        }

        Hint {
            tip: root.tip
        }
    }

    Words {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, root.size + 8)
        text: root.name
        size: 11
        font.letterSpacing: Type.tracking(0.05, 11)
        font.capitalization: Font.AllUppercase
        color: Neon.ink2
    }

    Words {
        objectName: "status"
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, root.size + 8)
        text: root.status
        size: 11
        font.family: Type.mono
        font.weight: Font.Normal
        font.letterSpacing: Type.tracking(0.02, 11)
        font.capitalization: Font.AllUppercase
        color: root.statusTone === "cy" ? Neon.cyMid : Neon.ink3
    }
}
