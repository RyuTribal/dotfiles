import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.overview as Base
import qs.lib.domain
import "scan.js" as ScanJs

// One window on the scan (Overview board .w): its live picture at its place on its workspace, scaled by
// overview.scale, under a tag naming its class, its title and its workspace, and its app's icon in the
// bottom right corner. The focused window's tag and brackets are yellow; the pointer's are red. A window
// of another screen is dimmed. It can be dragged; `dropped` says where the scan should put it. Until
// axon's window row has `at` and `size` (hypr.geometry), it has no size.
Item {
    id: root

    required property var window
    required property var toplevel // null: the picture stays empty
    required property var monitor // the window's monitor row, null when the row names none known
    required property real zoom
    required property bool onThisScreen
    property bool focused: false
    property real xOffset: 0
    property real yOffset: 0
    readonly property real homeX: Math.max(((window.at?.[0] ?? 0) - (monitor?.x ?? 0) - (monitor?.reserved[0] ?? 0)) * zoom, 0) + xOffset
    readonly property real homeY: Math.max(((window.at?.[1] ?? 0) - (monitor?.y ?? 0) - (monitor?.reserved[1] ?? 0)) * zoom, 0) + yOffset
    readonly property real fullWidth: (window.size?.[0] ?? 0) * zoom
    readonly property real fullHeight: (window.size?.[1] ?? 0) * zoom
    readonly property bool hovered: area.containsMouse
    // Too small for the tag: the icon alone, in the middle.
    readonly property bool compact: fullWidth < 110 || fullHeight < 64
    readonly property string icon: {
        const entries = Array.from(DesktopEntries.applications.values);
        const exists = name => Quickshell.iconPath(name, true).length > 0 && !name.includes("image-missing");
        const guess = DomainScripts.apps.guessIcon(window.class, name => DesktopEntries.heuristicLookup(name)?.icon ?? null, exists);
        return Base.OverviewScripts.overview.iconBySearch(guess, window.class, entries, exists);
    }
    property bool dragging: false

    signal picked
    signal dropped
    signal clicked
    signal middleClicked

    // Back to the window's own place, which a drag that dropped nowhere left.
    function goHome() {
        x = Qt.binding(() => homeX);
        y = Qt.binding(() => homeY);
    }

    x: homeX
    y: homeY
    z: dragging || x !== homeX || y !== homeY ? 99999 : 1
    width: fullWidth
    height: fullHeight
    opacity: onThisScreen ? 1 : 0.4
    Drag.hotSpot.x: width / 2
    Drag.hotSpot.y: height / 2

    // A drag ends the x and y bindings. Each new row puts them back, so the row after a move places the
    // window in its new slot; not while it is being dragged.
    onWindowChanged: {
        if (!dragging)
            goHome();
    }

    Rectangle {
        objectName: "frame"
        anchors.fill: parent
        color: Theme.faded(Neon.void2, 0.7)
        border.width: 1
        border.color: root.focused ? Neon.yelMid : root.hovered ? Neon.red : Theme.faded(Neon.ink3, 0.45)
        clip: true

        ScreencopyView {
            objectName: "picture"
            anchors.fill: parent
            anchors.margins: 1
            captureSource: root.toplevel
            live: true
        }

        // A press tints the picture red.
        Rectangle {
            anchors.fill: parent
            color: Neon.redFill
            opacity: area.pressed ? 0.5 : 0
        }

        // The tag: as wide as its longest line, never past the picture's own edge less 5 px each side.
        CutFrame {
            id: tag
            objectName: "tag"
            readonly property real room: root.width - 10 - 16
            visible: !root.compact
            x: 5
            y: 5
            width: Math.min(Math.max(classRow.implicitWidth, title.implicitWidth, meta.implicitWidth), room) + 16
            height: column.implicitHeight + 11
            cut: 8
            cutTopRight: false
            cutBottomRight: true
            fill: root.focused ? Qt.tint(Theme.faded(Neon.void2, 0.95), Theme.faded(Neon.yel, 0.13)) : Theme.faded(Neon.void2, 0.95)
            border: root.focused ? Neon.yelMid : root.hovered ? Neon.red : Neon.line

            Column {
                id: column
                x: 7
                y: 5
                spacing: 4

                Row {
                    id: classRow
                    spacing: 6

                    Lbl {
                        objectName: "class"
                        width: Math.min(implicitWidth, tag.room - (chip.visible ? chip.width + 6 : 0))
                        text: root.window.class ?? ""
                        color: root.focused ? Neon.yelMid : root.hovered ? Neon.redHi : Neon.redMid
                    }

                    Rectangle {
                        id: chip
                        objectName: "xwayland"
                        visible: root.window.xwayland === true
                        width: chipText.implicitWidth + 8
                        height: chipText.implicitHeight + 4
                        anchors.verticalCenter: parent.verticalCenter
                        color: "transparent"
                        border.width: 1
                        border.color: Neon.line2

                        Line {
                            id: chipText
                            anchors.centerIn: parent
                            text: "XWAYLAND"
                            font.family: Type.mono
                            font.pixelSize: 10
                            color: Neon.ink2
                        }
                    }
                }

                Words {
                    id: title
                    objectName: "title"
                    width: Math.min(implicitWidth, tag.room)
                    text: root.window.title ?? ""
                    color: root.focused || root.hovered ? Neon.ink : Neon.ink2
                }

                Line {
                    id: meta
                    objectName: "meta"
                    width: Math.min(implicitWidth, tag.room)
                    elide: Text.ElideRight
                    text: ScanJs.meta(root.window)
                    font.family: Type.mono
                    font.pixelSize: 11
                    color: root.focused ? Neon.yel : Neon.ink3
                }
            }
        }

        IconImage {
            readonly property real size: root.compact ? Math.min(root.width, root.height) * 0.6 : 16
            x: root.compact ? (root.width - size) / 2 : root.width - size - 6
            y: root.compact ? (root.height - size) / 2 : root.height - size - 5
            implicitSize: size
            source: Quickshell.iconPath(root.icon, "image-missing")
        }
    }

    Brackets {
        objectName: "brackets"
        anchors.fill: parent
        arm: 12
        shown: root.focused || root.hovered
        colour: root.focused ? Neon.yel : Neon.red
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        drag.target: root
        onPressed: mouse => {
            root.dragging = true;
            root.Drag.hotSpot.x = mouse.x;
            root.Drag.hotSpot.y = mouse.y;
            root.Drag.active = true;
            root.picked();
        }
        onReleased: {
            root.Drag.active = false;
            root.dragging = false;
            root.dropped();
        }
        onClicked: mouse => {
            if (mouse.button === Qt.MiddleButton)
                root.middleClicked();
            else
                root.clicked();
        }
    }
}
