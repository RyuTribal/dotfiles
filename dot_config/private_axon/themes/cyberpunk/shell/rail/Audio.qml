import QtQuick
import qs.lib.axon
import qs.lib.shell
import qs.lib.topics
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// The active media player (Main board AUDIO): the player's name in a cyan label, a glyph for playing or
// paused, the title and artist, and a 2 px seek line. Paused it quiets to the darker cyan and the third
// ink; without a player it says No media. A click opens the top menu's Media tab; the middle button
// plays or pauses, back goes to the previous track, forward and the right button to the next.
Readout {
    id: root

    readonly property var player: Media.active
    readonly property bool playing: player?.status === "playing"
    readonly property string title: DomainScripts.media.cleanTitle(player?.title) || "No media"
    property real fullWidth: 170 // the room the rail gives it

    spacing: 5
    stale: Media.topic.hasData && !Media.topic.live
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton | Qt.BackButton | Qt.ForwardButton
    onClicked: mouse => {
        if (mouse === null || mouse.button === Qt.LeftButton) {
            Popups.open("top_menu", {
                tab: "media"
            });
            return;
        }
        if (root.player === null)
            return;
        const player = root.player.id;
        if (mouse.button === Qt.MiddleButton)
            Axon.call("media.play_pause", {
                player
            });
        else if (mouse.button === Qt.BackButton)
            Axon.call("media.previous", {
                player
            });
        else
            Axon.call("media.next", {
                player
            });
    }

    Lbl {
        objectName: "audioLabel"
        width: root.fullWidth
        tone: root.player ? "cy" : "ink"
        text: root.player ? `AUDIO · ${root.player.identity}` : "AUDIO"
    }

    Row {
        spacing: 7

        Glyph {
            objectName: "audioGlyph"
            anchors.verticalCenter: parent.verticalCenter
            name: root.player === null ? "music_note" : root.playing ? "graphic_eq" : "pause"
            font.pixelSize: 15
            color: root.player === null ? Neon.ink3 : root.playing ? Neon.cy : Neon.cyMid
        }

        Words {
            objectName: "audioTitle"
            anchors.verticalCenter: parent.verticalCenter
            width: root.fullWidth - 22
            text: `${root.title}${root.player?.artist ? " — " + root.player.artist : ""}`
            color: root.playing ? Neon.ink2 : Neon.ink3
        }
    }

    Meter {
        objectName: "audioSeek"
        visible: root.player !== null
        width: root.fullWidth
        height: 2
        tone: "cy"
        lit: root.playing ? Neon.cy : Neon.cyMid
        value: root.player?.length_ms > 0 ? Media.positionMs(root.player) / root.player.length_ms : 0
    }
}
