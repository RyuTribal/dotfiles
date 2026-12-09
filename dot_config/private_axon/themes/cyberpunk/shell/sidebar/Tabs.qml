pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.ui as UI
import qs.themes.cyberpunk.shell.kit

// The sidebar's tab tiers (Sidebar board .tiers): each tab a frame cut at the top right with a small
// "T1 · 42 ITEMS" over its name, the current one a red plate, then the keys that switch them, all over a
// red line. A click picks a tab; the tab that becomes current stutters on [motion 7].
Item {
    id: root

    required property var tabs // [{ name, note }]
    property int currentIndex: 0

    signal picked(int index)

    implicitHeight: tiers.implicitHeight + 1

    RowLayout {
        id: tiers
        width: parent.width
        spacing: 2

        Repeater {
            model: root.tabs

            CutFrame {
                id: tab

                required property var modelData
                required property int index
                readonly property bool current: index === root.currentIndex
                readonly property bool hovered: area.containsMouse

                objectName: `tab${index}`
                Layout.alignment: Qt.AlignBottom
                implicitWidth: Math.max(148, words.implicitWidth + 28)
                implicitHeight: words.implicitHeight + 15
                Accessible.role: Accessible.PageTab
                Accessible.name: modelData.name
                cut: 10
                fill: tab.current ? Neon.red : tab.hovered ? Neon.redFill : "transparent"
                border: tab.current ? Neon.red : Neon.line

                onCurrentChanged: {
                    if (current)
                        stutter.restart();
                }

                Column {
                    id: words
                    x: 14
                    y: 7
                    spacing: 4

                    Lbl {
                        id: note
                        objectName: "tabNote"
                        text: tab.modelData.note
                        size: 8
                        font.letterSpacing: Type.tracking(0.2, 8)
                        color: tab.current ? Neon.redFill : Neon.ink3
                    }

                    Line {
                        objectName: "tabName"
                        text: tab.modelData.name
                        font.family: Type.ui
                        font.weight: Font.Bold
                        font.pixelSize: 17
                        font.letterSpacing: Type.tracking(0.14, 17)
                        font.capitalization: Font.AllUppercase
                        color: tab.current ? Neon.void0 : tab.hovered ? Neon.redHi : Neon.redMid
                    }
                }

                Stutter {
                    id: stutter
                    target: note
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(tab.index)
                }
            }
        }

        Item {
            Layout.fillWidth: true
        }

        Row {
            Layout.alignment: Qt.AlignBottom
            Layout.bottomMargin: 8
            spacing: 4

            UI.KeyCap {
                text: "Ctrl"
            }

            UI.KeyCap {
                text: "Tab"
            }
        }
    }

    Rectangle {
        objectName: "tabLine"
        y: tiers.height - 1
        width: parent.width
        height: 1
        color: Neon.red
    }
}
