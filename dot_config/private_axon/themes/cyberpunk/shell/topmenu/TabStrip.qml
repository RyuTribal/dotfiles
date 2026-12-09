pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// The top menu's tab strip (the TopMenu boards' .tabbar): one framed tab per entry of `tabs`, each cut
// at the top right with its number (T1...), its name and its glyph, the selected one filled red, over a
// red line; a hot red underline slides to the selected tab [motion 14] over Motion.underline, or
// Motion.underlineFloor when tabs are switched faster than that. A click picks a tab; keyboard focus
// draws cyan brackets round it.
Item {
    id: root

    required property var tabs // [{id, icon, name}]
    property int currentIndex: 0
    readonly property real gap: 4
    readonly property real tabWidth: tabs.length === 0 ? 0 : (width - gap * (tabs.length - 1)) / tabs.length
    readonly property alias underline: underline

    signal picked(int index)

    // When the underline last set off: a switch before it lands takes the short duration.
    property double _movedAt: 0
    property int _moveDuration: Motion.underline

    implicitHeight: 47
    onCurrentIndexChanged: {
        const now = Date.now();
        _moveDuration = now - _movedAt < Motion.underline ? Motion.underlineFloor : Motion.underline;
        _movedAt = now;
    }

    Row {
        spacing: root.gap

        Repeater {
            model: root.tabs

            Controls.AbstractButton {
                id: tab

                required property var modelData
                required property int index
                readonly property bool selected: index === root.currentIndex

                y: 1
                width: root.tabWidth
                height: 46
                focusPolicy: Qt.TabFocus
                hoverEnabled: true
                padding: 0
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.name
                Accessible.selected: selected
                onClicked: root.picked(index)
                Keys.onReturnPressed: root.picked(index)
                Keys.onEnterPressed: root.picked(index)

                background: CutFrame {
                    cut: 10
                    fill: tab.selected ? Theme.faded(Neon.redFill, 0.45) : "transparent"
                    border: tab.selected || tab.hovered ? Neon.line : Neon.line2
                }

                contentItem: Item {
                    Lbl {
                        x: 12
                        y: 9
                        text: "T" + (tab.index + 1)
                        tone: tab.selected ? "red" : "ink"
                    }

                    Line {
                        objectName: "tabName"
                        x: 12
                        y: 25
                        width: tab.width - 24
                        text: tab.modelData.name
                        font.family: Type.ui
                        font.weight: Font.Bold
                        font.pixelSize: 18
                        font.letterSpacing: Type.tracking(0.16, 18)
                        font.capitalization: Font.AllUppercase
                        color: tab.selected ? Neon.red : tab.hovered ? Neon.ink2 : Neon.ink3
                        elide: Text.ElideRight
                    }

                    Glyph {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        y: 9
                        name: tab.modelData.icon
                        font.pixelSize: 16
                        color: tab.selected ? Neon.redMid : Neon.ink3
                    }
                }

                Brackets {
                    x: -3
                    y: -3
                    width: tab.width + 6
                    height: tab.height + 2
                    arm: 6
                    shown: tab.visualFocus
                    colour: Neon.cy
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Neon.line
    }

    Rectangle {
        id: underline
        objectName: "underline"
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -1
        x: root.currentIndex * (root.tabWidth + root.gap)
        width: root.tabWidth
        height: 2
        color: Neon.redHi

        Behavior on x {
            NumberAnimation {
                duration: root._moveDuration
                easing.type: Motion.underlineEasing
            }
        }
    }
}
