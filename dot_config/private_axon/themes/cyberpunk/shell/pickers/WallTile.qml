import QtQuick
import qs.lib.axon
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.theme_menu as Base

// One wallpaper, a row of `theme.list` (axon 40.9; WallpaperPicker board .cell): its thumbnail 16:10 in a
// frame cut at the bottom right, its name under it. The theme's wallpaper has a cyan frame and an ACTIVE
// tag; the selection a red one, the hot red name and brackets round it. A click chooses it.
MouseArea {
    id: root

    required property var modelData
    readonly property var row: modelData
    property bool current: false // the keyboard selection, which the pointer moves too

    signal hovered
    signal chosen

    // Choosing calls axon, so a tile takes no click while axon is down (design 20, "States").
    enabled: Axon.up
    opacity: enabled ? 1 : 0.4
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onEntered: hovered()
    onClicked: chosen()

    Thumb {
        id: thumb
        objectName: "thumb"
        width: parent.width
        height: width * 10 / 16
        path: typeof root.row.thumbnail === "string" ? root.row.thumbnail : ""
        border: root.current ? Neon.red : root.row.active ? Neon.cyMid : Neon.line2
    }

    Row {
        anchors.top: thumb.bottom
        anchors.topMargin: 7
        width: parent.width
        spacing: 6

        Words {
            objectName: "name"
            width: Math.min(implicitWidth, parent.width - (active.visible ? active.width + 6 : 0))
            anchors.verticalCenter: parent.verticalCenter
            text: Base.ThemeMenuScripts.themeMenu.wallpaperTitle(root.row.name).toLowerCase()
            color: root.current ? Neon.redHi : root.row.active ? Neon.ink : Neon.ink2
        }

        Tag {
            id: active
            objectName: "activeTag"
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.active === true
            text: "ACTIVE"
        }
    }

    Brackets {
        objectName: "focusBrackets"
        x: -6
        y: -6
        width: parent.width + 12
        height: thumb.height + 12
        arm: 12
        shown: root.current
    }
}
