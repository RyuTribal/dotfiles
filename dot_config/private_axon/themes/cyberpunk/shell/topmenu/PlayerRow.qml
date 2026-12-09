pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain

// A row of the Media tab's Players list (Media board .pc): the cover, the player's name and track, a
// cyan equaliser while it plays, and a cyan frame while the big deck shows it. A click picks it.
Controls.AbstractButton {
    id: root

    required property var player // a row of the media topic
    property bool selected: false

    Layout.fillWidth: true
    implicitHeight: 64
    focusPolicy: Qt.TabFocus
    hoverEnabled: true
    padding: 0
    Accessible.name: `${player?.identity || "Unknown player"}, ${DomainScripts.media.cleanTitle(player?.title) || "Unknown title"}`
    Accessible.selected: selected
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()

    background: CutFrame {
        cut: 10
        cutTopRight: false
        cutBottomRight: true
        fill: root.selected ? Neon.cyFill : Theme.faded(Neon.void1, 0.6)
        border: root.selected ? Neon.cyMid : root.hovered ? Neon.line : Neon.line2
    }

    contentItem: RowLayout {
        spacing: 12

        Art {
            Layout.leftMargin: 10
            Layout.preferredWidth: 44
            Layout.preferredHeight: 44
            source: root.player?.art_path ? "file://" + root.player.art_path : ""
            cut: 7
            cutAll: false
            noteSize: 18
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4

            Line {
                Layout.fillWidth: true
                text: root.player?.identity || "Unknown player"
                textFormat: Text.PlainText
                font.family: Type.ui
                font.weight: Font.Bold
                font.pixelSize: 15
                font.letterSpacing: Type.tracking(0.02, 15)
                color: Neon.ink
                elide: Text.ElideRight
            }
            Words {
                Layout.fillWidth: true
                text: DomainScripts.media.cleanTitle(root.player?.title) || "Unknown title"
                font.weight: Font.Medium
            }
        }

        Glyph {
            objectName: "playingMark"
            Layout.rightMargin: 12
            visible: root.player?.status === "playing"
            name: "graphic_eq"
            fill: 1
            color: Neon.cy
        }
    }

    Brackets {
        x: -4
        y: -4
        width: root.width + 8
        height: root.height + 8
        arm: 6
        shown: root.visualFocus
        colour: Neon.cy
    }

    HoverHandler {
        cursorShape: Qt.PointingHandCursor
    }
}
