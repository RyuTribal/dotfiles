import QtQuick

// A thin meter (cyber.css .bar): a track 3 px tall with the `value` share of it lit from the left.
Rectangle {
    id: root

    property real value: 0 // 0 to 1
    property string tone: "red"
    property bool onPlate: false
    property color lit: onPlate ? Neon.void0 : Neon.lit(tone)

    implicitWidth: 96
    implicitHeight: 3
    color: onPlate ? Neon.plateOff : Neon.unlit(tone)

    Rectangle {
        objectName: "meterFill"
        height: parent.height
        width: parent.width * Math.max(0, Math.min(1, root.value))
        color: root.lit
    }
}
