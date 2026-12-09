import QtQuick
import qs.lib.axon
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.theme_menu as Base

// One theme of the topic's `themes` (axon 40.9; ThemeMenu board .tc): its preview cut at the top right,
// its tier (T<n> and the palette kind), CURRENT on the active one, its name in Orbitron, the palette line
// and its wallpaper count. An incomplete theme says why in red and takes no click. The selection gets the
// red frame and brackets. The preview is the folder's preview.png thumbnail, else the thumbnail of the
// wallpaper the theme restores, from theme.list.
MouseArea {
    id: root

    required property var theme
    required property int index
    property bool current: false // the keyboard selection, which the pointer moves too
    property bool active: false // the theme axon renders
    readonly property bool ready: theme.state === "ready"
    readonly property string thumbnail: theme.preview ?? wallpaperRow?.thumbnail ?? ""
    readonly property var wallpaperRow: (wallpapers.items ?? []).find(row => row.name === theme.wallpaper) ?? null

    signal hovered
    signal chosen

    implicitWidth: 268
    implicitHeight: 280
    hoverEnabled: true
    cursorShape: ready && !active && Axon.up ? Qt.PointingHandCursor : Qt.ArrowCursor
    onEntered: hovered()
    onClicked: chosen()

    // The wallpaper the theme restores, for its thumbnail, while it has no preview.
    AxonList {
        id: wallpapers
        method: "theme.list"
        collection: "wallpapers"
        args: ({
                theme: root.theme.id,
                query: root.theme.wallpaper ?? ""
            })
        collectionRev: root.theme.wallpapers?.rev ?? null
        active: root.theme.preview === null && (root.theme.wallpaper ?? "") !== ""
    }

    Brackets {
        objectName: "focusBrackets"
        anchors.fill: parent
        arm: 12
        shown: root.current
    }

    CutFrame {
        id: card
        x: 6
        y: 6
        width: 256
        height: parent.height - 12
        cut: 12
        fill: Neon.void1
        border: root.current ? Neon.red : Neon.line
        opacity: root.ready ? 1 : 0.75

        Thumb {
            objectName: "preview"
            x: 1
            y: 1
            width: 254
            height: 159
            cut: 11
            cutTopRight: true
            path: root.thumbnail
            border: "transparent"
            glyph: root.ready ? "image" : "warning"
        }

        Rectangle {
            x: 1
            y: 160
            width: 254
            height: 1
            color: Neon.line2
        }

        Column {
            x: 12
            y: 171
            width: 232
            spacing: 6

            Item {
                width: parent.width
                height: 14

                Lbl {
                    objectName: "tier"
                    anchors.verticalCenter: parent.verticalCenter
                    tone: root.ready ? "ink" : "red"
                    text: `T${root.index + 1} · ${root.ready ? (root.theme.palette ?? "") : "INCOMPLETE"}`
                }

                Tag {
                    objectName: "currentTag"
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.active
                    text: "CURRENT"
                }
            }

            Line {
                objectName: "name"
                width: parent.width
                text: root.theme.name
                elide: Text.ElideRight
                font.family: Type.deco
                font.weight: Font.Bold
                font.pixelSize: 16
                font.letterSpacing: Type.tracking(0.14, 16)
                color: root.current ? Neon.redHi : Neon.red
            }

            Text {
                objectName: "line"
                width: parent.width
                height: 32
                text: root.ready ? Base.ThemeMenuScripts.themeMenu.paletteLine(root.theme) : Base.ThemeMenuScripts.themeMenu.reasonsText(root.theme)
                wrapMode: Text.Wrap
                elide: Text.ElideRight
                maximumLineCount: 2
                lineHeight: 16
                lineHeightMode: Text.FixedHeight
                font.family: Type.ui
                font.weight: Font.Medium
                font.pixelSize: 13
                color: root.ready ? Neon.ink2 : Neon.redHi
                textFormat: Text.PlainText
            }

            Item {
                width: parent.width
                height: 13

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Lbl {
                        anchors.verticalCenter: parent.verticalCenter
                        tone: "ink"
                        text: "WALLS"
                    }

                    Line {
                        objectName: "wallpaperCount"
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${root.theme.wallpapers?.count ?? 0}`
                        font.family: Type.mono
                        font.pixelSize: 13
                        color: Neon.ink
                    }
                }
            }
        }
    }
}
