pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.screenshot as Base

// One screen's capture under the void scrim with the regions scanned on it (Screenshot board). The
// pointer is a crosshair and targets the region under it; pressing and moving drags a selection instead,
// which lifts the scrim off the area it holds and reads its size under its corner. The instruction
// stands on the frozen rail until a button goes down.
ShellWindow {
    id: window

    required property var modelData // the screen, from Quickshell.screens
    required property var capture // { image, found }, or null until the screen is captured
    property var hyprData: null

    readonly property var monitor: Base.ScreenshotScripts.screenshot.monitorOf(hyprData, modelData.name)
    readonly property var layerRegions: Base.ScreenshotScripts.screenshot.layerRegions(hyprData, monitor)
    readonly property var windowRegions: Base.ScreenshotScripts.screenshot.windowRegions(hyprData, monitor, layerRegions)
    readonly property real pixelRatio: picture.implicitWidth > 0 && width > 0 ? picture.implicitWidth / width : 1
    readonly property var contentRegions: Base.ScreenshotScripts.screenshot.contentRegions(capture?.found ?? [], pixelRatio, windowRegions)
    readonly property var regions: contentRegions.concat(layerRegions, windowRegions)

    property var press: null // { x, y, button } while a button is down
    property point pointer
    property bool pointed: false // the pointer has been over the window
    readonly property var dragged: press ? Base.ScreenshotScripts.screenshot.dragRect(press, pointer) : null
    readonly property bool draggedAway: dragged !== null && (dragged.width > 0 || dragged.height > 0)
    readonly property int targetedIndex: draggedAway ? -1 : Base.ScreenshotScripts.screenshot.regionAt(regions, pointer.x, pointer.y)
    readonly property var targeted: regions[targetedIndex] ?? null
    // The area the scrim leaves clear: the selection while dragging, else none.
    readonly property rect clear: draggedAway ? Qt.rect(dragged.x, dragged.y, dragged.width, dragged.height) : Qt.rect(0, 0, 0, 0)

    signal chosen(var crop, bool edit)
    signal cancelled

    function release() {
        const picked = draggedAway ? dragged : targeted;
        const edit = press.button === Qt.RightButton;
        press = null;
        if (picked === null || picked.width <= 0 || picked.height <= 0)
            cancelled();
        else
            chosen(Base.ScreenshotScripts.screenshot.crop(picked, pixelRatio), edit);
    }

    slot: "screenshot"
    layer: WlrLayer.Overlay
    keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    screen: modelData
    implicitWidth: modelData.width
    implicitHeight: modelData.height
    visible: capture !== null

    Image {
        id: picture
        objectName: "capture"
        anchors.fill: parent
        source: window.capture?.image ?? ""
        fillMode: Image.Stretch
        cache: false
        focus: true
        Keys.onEscapePressed: window.cancelled()
    }

    // The scrim in four parts round the clear area.
    Item {
        objectName: "scrim"
        anchors.fill: parent

        Shade {
            width: parent.width
            height: window.clear.y
        }
        Shade {
            y: window.clear.y + window.clear.height
            width: parent.width
            height: parent.height - y
        }
        Shade {
            y: window.clear.y
            width: window.clear.x
            height: window.clear.height
        }
        Shade {
            x: window.clear.x + window.clear.width
            y: window.clear.y
            width: parent.width - x
            height: window.clear.height
        }
    }

    component Shade: Rectangle {
        color: Theme.faded(Neon.void0, 0.6)
    }

    Repeater {
        model: window.regions

        Target {
            required property var modelData
            required property int index

            region: modelData
            targeted: index === window.targetedIndex
            opacity: window.draggedAway ? 0 : 1
        }
    }

    Item {
        objectName: "selection"
        visible: window.draggedAway
        x: window.clear.x
        y: window.clear.y
        width: window.clear.width
        height: window.clear.height

        Rectangle {
            anchors.fill: parent
            color: "transparent"
            border.width: 1
            border.color: Neon.redHi
        }

        Corners {
            anchors.fill: parent
            colour: Neon.redHi
            arm: 14
            thickness: 3
            inset: 3
        }

        SizeReadout {
            objectName: "sizeReadout"
            x: parent.width - width
            y: parent.height + 12
            areaWidth: window.clear.width
            areaHeight: window.clear.height
            edit: window.press?.button === Qt.RightButton
        }
    }

    Hint {
        objectName: "hint"
        anchors.top: parent.top
        anchors.topMargin: 5
        anchors.horizontalCenter: parent.horizontalCenter
        opacity: window.press ? 0 : 1
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: Motion.tipIn
            }
        }
    }

    Crosshair {
        objectName: "crosshair"
        visible: window.pointed
        x: Math.round(window.pointer.x - width / 2)
        y: Math.round(window.pointer.y - height / 2)
    }

    MouseArea {
        objectName: "picker"
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        onContainsMouseChanged: window.pointed = window.pointed || containsMouse
        onPressed: mouse => {
            window.pointer = Qt.point(mouse.x, mouse.y);
            window.press = {
                x: mouse.x,
                y: mouse.y,
                button: mouse.button
            };
        }
        onPositionChanged: mouse => {
            window.pointer = Qt.point(mouse.x, mouse.y);
            window.pointed = true;
        }
        onReleased: mouse => {
            window.pointer = Qt.point(mouse.x, mouse.y);
            window.release();
        }
    }
}
