pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.cyberpunk.shell.kit

// The top menu's segmented meter (the boards' .sgm): cells `cell` px wide every `pitch` px, `height`
// tall, as many whole cells as the width holds, the first round(value * count) lit in the tone. With a
// `warn` share (0 to 1) the cells past it are hatched in the hot red (.gz) and a 1 px tick marks it
// (.gt); lit cells past it turn the hot red, the over-threshold state. `partial` adds one half-lit cell
// after the lit ones (.part), for a value between cells.
Item {
    id: root

    property real value: 0 // 0 to 1
    property real warn: -1 // 0 to 1, or -1 for none
    property string tone: "red"
    property int cell: 4
    property int pitch: 6
    property bool partial: false
    readonly property int count: Math.max(0, Math.floor((width + pitch - cell) / pitch))
    readonly property real clamped: Math.max(0, Math.min(1, value))
    readonly property int lit: Math.round(clamped * count)
    readonly property int warnAt: warn < 0 ? count : Math.round(Math.max(0, Math.min(1, warn)) * count)

    implicitWidth: 20 * pitch
    implicitHeight: 10

    Repeater {
        model: root.count

        Rectangle {
            required property int index
            readonly property bool over: index >= root.warnAt

            x: index * root.pitch
            width: root.cell
            height: root.height
            color: {
                if (index < root.lit)
                    return over ? Neon.redHi : Neon.lit(root.tone);
                if (root.partial && index === root.lit && root.clamped < 1)
                    return Neon.redMid;
                return over ? Neon.redOff : Neon.unlit(root.tone);
            }
        }
    }

    Rectangle {
        objectName: "warnTick"
        visible: root.warn >= 0
        x: root.warnAt * root.pitch - 2
        y: -4
        width: 1
        height: root.height + 8
        color: Neon.redHi
    }
}
