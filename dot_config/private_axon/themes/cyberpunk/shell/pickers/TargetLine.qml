import QtQuick
import qs.themes.cyberpunk.shell.kit

// One group of apply targets (theme_menu.js groups(); ThemeMenu board .tg and .li). As a `listed` row of a
// switch it has six cells that fill as it gets on, and its state at the right: DONE, RUNNING on the red
// ground, QUEUED in the third ink, FAILED or NEEDS SETUP as a danger tag. Unlisted (what a switch would
// touch) it is a row over a rule with READY, or NEXT LOGIN in cyan.
Item {
    id: root

    required property var modelData
    property bool listed: false
    readonly property string phase: modelData.state
    readonly property bool bad: phase === "failed" || phase === "setup"
    readonly property string statusText: (modelData.note !== "" && !bad ? modelData.note : {
            done: "DONE",
            running: "RUNNING",
            pending: "QUEUED",
            failed: "FAILED",
            setup: "NEEDS SETUP",
            ready: "READY"
        }[phase]).toUpperCase()

    implicitHeight: listed ? 17 : 22

    Rectangle {
        visible: root.listed && root.phase === "running"
        x: -6
        width: parent.width + 12
        height: parent.height
        color: Neon.redFill
    }

    Rectangle {
        visible: !root.listed
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Neon.line2
    }

    Glyph {
        id: glyph
        anchors.verticalCenter: parent.verticalCenter
        width: root.listed ? 14 : implicitWidth
        name: root.modelData.icon
        font.pixelSize: root.listed ? 13 : 15
        color: root.listed && (root.bad || root.phase === "running") ? Neon.redHi : Neon.ink3
    }

    Words {
        id: name
        objectName: "targetName"
        anchors.left: glyph.right
        anchors.leftMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        size: 13
        text: root.modelData.label
        color: root.listed && root.phase === "pending" ? Neon.ink3 : root.listed && (root.bad || root.phase === "running") ? Neon.ink : Neon.ink2
    }

    Words {
        objectName: "targetDetail"
        anchors.left: name.right
        anchors.leftMargin: 8
        anchors.right: cells.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        size: 12
        font.weight: Font.Medium
        text: root.modelData.detail
        color: Neon.ink3
    }

    Seg {
        id: cells
        anchors.right: status.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: root.listed
        width: root.listed ? 34 : 0 // 4 px cells, as the board's rows
        count: 6
        value: root.phase === "pending" ? 0 : root.phase === "running" ? 0.5 : 1
        tone: "red"
    }

    Item {
        id: status
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: root.listed ? 72 : statusLine.implicitWidth
        height: parent.height

        Line {
            id: statusLine
            objectName: "targetStatus"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: !root.bad
            text: root.statusText
            font.family: Type.mono
            font.pixelSize: 11
            font.letterSpacing: Type.tracking(0.06, 11)
            color: root.modelData.note !== "" ? Neon.cy : root.phase === "running" ? Neon.redHi : root.listed && root.phase === "done" ? Neon.ink2 : Neon.ink3
        }

        // The danger tag: a red plate with void text (cyber.css .ftag.danger).
        Rectangle {
            objectName: "failedTag"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.bad
            width: tag.implicitWidth + 8
            height: 13
            color: Neon.redHi

            Line {
                id: tag
                anchors.centerIn: parent
                text: root.statusText
                font.family: Type.mono
                font.pixelSize: 10
                font.letterSpacing: Type.tracking(0.08, 10)
                color: Neon.void0
            }
        }
    }
}
