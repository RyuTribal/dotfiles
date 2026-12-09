import QtQuick
import qs.lib.config
import qs.themes.cyberpunk.shell.kit

// The lock's clock (Lock board .clock): the time in time.format in Orbitron at 148 px over a tick scale,
// then the weekday and date on the left and a red lock with LOCKED on the right, 600 px wide. The minute
// is the wallpaper's, which the base Backdrop ticks on resume and clock steps.
Column {
    id: root

    property date minute: new Date()

    width: 600

    Line {
        objectName: "lockTime"
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: Qt.locale().toString(root.minute, Config.options.time.format)
        font.family: Type.deco
        font.weight: Font.DemiBold
        font.pixelSize: 148
        font.letterSpacing: Type.tracking(0.04, 148)
        color: Neon.ink
    }

    Item {
        width: 1
        height: 22
    }

    Ticks {
        width: parent.width
    }

    Item {
        width: 1
        height: 12
    }

    Item {
        width: parent.width
        height: date.implicitHeight

        Line {
            id: date
            objectName: "lockDate"
            text: Qt.locale().toString(root.minute, "ddd · dd.MM")
            font.family: Type.deco
            font.weight: Font.DemiBold
            font.pixelSize: 18
            font.letterSpacing: Type.tracking(0.3, 18)
            font.capitalization: Font.AllUppercase
            color: Neon.ink2
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                name: "lock"
                fill: 1
                font.pixelSize: 17
                color: Neon.red
            }

            Lbl {
                anchors.verticalCenter: parent.verticalCenter
                size: 11
                text: "LOCKED"
            }
        }
    }
}
