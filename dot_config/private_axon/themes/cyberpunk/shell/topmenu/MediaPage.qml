pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.theme
import qs.lib.topics
import qs.surfaces.top_menu as Base
import qs.themes.cyberpunk.shell.kit

// The Media tab (Media board), drawn on the base MediaTabState: the deck of the player it follows, a rule,
// and the list of every player beside it. With no player the tab holds one empty plate (the board's NO
// PLAYER state).
Base.MediaTabState {
    id: root

    readonly property var foot: [
        {
            keys: ["WHEEL"],
            label: "On seek bar · ±5 s"
        }
    ]

    CutFrame {
        objectName: "noPlayer"
        anchors.centerIn: parent
        width: 320
        height: 92
        visible: Media.players.length === 0
        cut: 10
        cutTopRight: false
        cutBottomRight: true
        fill: Theme.faded(Neon.void1, 0.5)
        border: Neon.line2

        Column {
            anchors.centerIn: parent
            spacing: 12

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2

                Repeater {
                    model: 28

                    Rectangle {
                        width: 5
                        height: 4
                        color: Neon.cyOff
                    }
                }
            }

            Line {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "No active player"
                font.family: Type.ui
                font.weight: Font.DemiBold
                font.pixelSize: 15
                color: Neon.ink3
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 20
        visible: Media.players.length > 0

        // A new deck per player, so a seek preview never carries over to another player.
        Repeater {
            model: root.playerId === "" ? [] : [root.playerId]

            PlayerDeck {
                objectName: "playerDeck"
                Layout.fillWidth: true
                Layout.fillHeight: true
                player: root.player
                spectrum: root.bars
            }
        }

        VRule {
            Layout.fillHeight: true
        }

        ColumnLayout {
            Layout.fillWidth: false
            Layout.preferredWidth: 262
            Layout.fillHeight: true
            spacing: 10

            RowLayout {
                Layout.fillWidth: true

                Lbl {
                    Layout.fillWidth: true
                    text: "Players"
                }
                Line {
                    objectName: "playerCount"
                    text: String(Media.players.length)
                    font.family: Type.mono
                    font.pixelSize: 13
                    color: Neon.ink3
                }
            }

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: others.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: others
                    width: parent.width
                    spacing: 8

                    Repeater {
                        model: Media.playerIds

                        PlayerRow {
                            required property string modelData
                            player: Media.byId[modelData] ?? null
                            selected: modelData === root.playerId
                            onClicked: root.pick(modelData)
                        }
                    }
                }
            }
        }
    }
}
