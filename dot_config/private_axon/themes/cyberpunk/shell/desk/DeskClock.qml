import QtQuick
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// The desktop clock as a readout plate (the rail clock's type at desk size, Main board .clock): a panel
// cut at the top right and bottom left holding a kicker, the time in Orbitron, a rule with a red lead
// and the date, lined up on the side of the screen it sits on. While locked a LOCKED line closes it. The
// palette is fixed, so the plate keeps the theme's ink whatever the wallpaper behind it is.
CutFrame {
    id: root

    required property Backdrop backdrop
    readonly property int alignment: backdrop.clockAlignment
    readonly property real padX: 22
    readonly property real padY: 16

    implicitWidth: column.implicitWidth + 2 * padX
    implicitHeight: column.implicitHeight + 2 * padY
    cut: 14
    cutTopRight: true
    cutBottomLeft: true
    fill: Neon.panel
    border: Neon.line

    function along(item) {
        return root.alignment === Text.AlignLeft ? 0 : root.alignment === Text.AlignRight ? column.width - item.width : (column.width - item.width) / 2;
    }

    Column {
        id: column
        x: root.padX
        y: root.padY
        width: Math.max(kicker.implicitWidth, time.implicitWidth, date.implicitWidth, locked.visible ? locked.implicitWidth : 0)
        spacing: 10

        Lbl {
            id: kicker
            objectName: "deskKicker"
            x: root.along(kicker)
            text: "Local · Time"
        }

        Line {
            id: time
            objectName: "deskTime"
            x: root.along(time)
            text: root.backdrop.time
            font.family: Type.deco
            font.weight: Font.DemiBold
            font.pixelSize: 72
            font.letterSpacing: Type.tracking(0.08, 72)
            color: Neon.ink
        }

        Item {
            width: column.width
            height: 1

            Rectangle {
                anchors.fill: parent
                color: Neon.line
            }

            Rectangle {
                x: root.alignment === Text.AlignRight ? parent.width - width : root.alignment === Text.AlignLeft ? 0 : (parent.width - width) / 2
                width: 28
                height: 1
                color: Neon.red
            }
        }

        Lbl {
            id: date
            objectName: "deskDate"
            x: root.along(date)
            size: 13
            tone: "ink"
            color: Neon.ink2
            text: root.backdrop.date
        }

        Row {
            id: locked
            objectName: "lockedLine"
            x: root.along(locked)
            visible: root.backdrop.locked
            spacing: 6

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                name: "lock"
                font.pixelSize: 15
                color: Neon.red
            }

            Lbl {
                anchors.verticalCenter: parent.verticalCenter
                size: 11
                text: "Locked"
            }
        }
    }
}
