import QtQuick

// A tick scale (cyber.css .ticks): a 1 px tick of the second line colour every 8 px, 6 px tall.
Item {
    implicitHeight: 6

    Repeater {
        model: Math.max(0, Math.ceil(parent.width / 8))

        Rectangle {
            required property int index

            x: index * 8
            width: 1
            height: parent.height
            color: Neon.line2
        }
    }
}
