pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.ui as Ui
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// One media player, large (Media board .player): the cover, NOW PLAYING with the player's name, the
// title and artist, the cava spectrum, a seek bar between the position and the length, and the controls
// (shuffle, previous, play or pause, next, loop). Media is yours, so it is cyan. `player` is a row of the
// media topic. It is drawn on the base PlayerState, which makes the media.* calls as the base PlayerCard. `spectrum` is the
// media.spectrum topic's bars, empty while nobody listens. A press or drag on the seek bar previews the
// position and its release sets it; the wheel on it seeks 5 s.
Ui.PlayerState {
    id: root

    readonly property alias seekArea: seekArea

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            spacing: 20

            Art {
                objectName: "cover"
                Layout.preferredWidth: 240
                Layout.preferredHeight: 240
                source: root.player?.art_path ? "file://" + root.player.art_path : ""
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                Lbl {
                    Layout.fillWidth: true
                    text: `${root.playing ? "Now playing" : root.player?.status === "paused" ? "Paused" : "Stopped"} · ${root.player?.identity || "Unknown player"}`
                    tone: "cy"
                }
                Line {
                    objectName: "playerTitle"
                    Layout.fillWidth: true
                    Layout.topMargin: 12
                    text: DomainScripts.media.cleanTitle(root.player?.title) || "Untitled"
                    textFormat: Text.PlainText
                    font.family: Type.ui
                    font.weight: Font.Bold
                    font.pixelSize: 36
                    font.letterSpacing: Type.tracking(0.01, 36)
                    color: Neon.ink
                    elide: Text.ElideRight
                }
                Line {
                    objectName: "playerArtist"
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    visible: text !== ""
                    text: root.player?.artist ?? ""
                    textFormat: Text.PlainText
                    font.family: Type.ui
                    font.weight: Font.DemiBold
                    font.pixelSize: 19
                    font.letterSpacing: Type.tracking(0.04, 19)
                    font.capitalization: Font.AllUppercase
                    color: Neon.ink2
                    elide: Text.ElideRight
                }
                Item {
                    Layout.fillHeight: true
                }
                Spectrum {
                    objectName: "spectrum"
                    Layout.fillWidth: true
                    Layout.preferredHeight: 96
                    bins: root.spectrum
                    live: root.playing
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 6

                    Lbl {
                        text: "Low"
                        tone: "ink"
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Lbl {
                        text: "Cava"
                        tone: "ink"
                    }
                    Item {
                        Layout.fillWidth: true
                    }
                    Lbl {
                        text: "High"
                        tone: "ink"
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 30
            spacing: 12

            Fig {
                objectName: "playerPosition"
                Layout.preferredWidth: 44
                text: DomainScripts.media.timeText(root.positionMs)
            }

            Sgm {
                id: seekBar
                objectName: "playerSeek"
                Layout.fillWidth: true
                Layout.preferredHeight: 10
                tone: "cy"
                value: root.share
                Accessible.role: Accessible.Slider
                Accessible.name: `Seek, ${DomainScripts.media.timeText(root.positionMs)} of ${DomainScripts.media.timeText(root.player?.length_ms)}`

                Rectangle {
                    objectName: "seekHead"
                    x: Math.round(root.share * seekBar.count) * seekBar.pitch - 1
                    y: -4
                    width: 2
                    height: 18
                    color: Neon.cy
                }

                MouseArea {
                    id: seekArea
                    anchors.fill: parent
                    anchors.topMargin: -8
                    anchors.bottomMargin: -8
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: root.canSeek && Axon.up
                    // The deck sits in a SwipeView: without this a sideways drag would change tabs.
                    preventStealing: true

                    onPressed: mouse => root.seekPreview(mouse.x / width)
                    onPositionChanged: mouse => {
                        if (pressed)
                            root.seekPreview(mouse.x / width);
                    }
                    onReleased: mouse => root.seekTo(mouse.x / width)
                    onWheel: wheel => root.seekStep(wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x)
                }
            }

            Fig {
                objectName: "playerLength"
                Layout.preferredWidth: 44
                horizontalAlignment: Text.AlignRight
                text: DomainScripts.media.timeText(root.player?.length_ms)
                color: Neon.ink2
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 28
            spacing: 10

            GlyphButton {
                objectName: "shuffleButton"
                implicitHeight: 40
                symbolSize: 22
                symbol: "shuffle"
                look: ({
                        tone: root.shuffleOn ? "cy" : "quiet"
                    })
                Accessible.name: root.shuffleOn ? "Shuffle on" : "Shuffle off"
                needsAxon: true
                enabled: root.canShuffle
                onClicked: root.shuffle()
            }
            GlyphButton {
                objectName: "previousButton"
                implicitHeight: 46
                symbolSize: 22
                symbol: "skip_previous"
                look: ({
                        tone: "quiet"
                    })
                Accessible.name: "Previous"
                needsAxon: true
                enabled: root.canPrevious
                onClicked: root.previous()
            }
            GlyphButton {
                objectName: "playPauseButton"
                implicitHeight: 58
                symbolSize: 30
                symbolFill: 1
                symbol: root.playing ? "pause" : "play_arrow"
                look: ({
                        tone: root.playing ? "cyHot" : "cy"
                    })
                Accessible.name: root.playing ? "Pause" : "Play"
                needsAxon: true
                enabled: root.player !== null
                onClicked: root.playPause()
            }
            GlyphButton {
                objectName: "nextButton"
                implicitHeight: 46
                symbolSize: 22
                symbol: "skip_next"
                look: ({
                        tone: "quiet"
                    })
                Accessible.name: "Next"
                needsAxon: true
                enabled: root.canNext
                onClicked: root.next()
            }
            GlyphButton {
                objectName: "loopButton"
                implicitHeight: 40
                symbolSize: 22
                symbol: root.loopIcon
                look: ({
                        tone: root.loop === "none" ? "quiet" : "cy"
                    })
                Accessible.name: `Loop ${root.loop}`
                needsAxon: true
                enabled: root.canLoop
                onClicked: root.cycleLoop()
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
