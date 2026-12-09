import QtQuick

// One readout of the rail (cyber.css .vit): its children stacked 5 px apart, centred on the row. It
// takes the pointer: hovered it draws red brackets round itself [motion 13], pressed they turn the hot
// red, and with keyboard focus they are cyan, the colour of what is yours. `danger` inverts it onto a red
// plate cut at the top right, 9 px wider each side so the rail never reflows (Rail board .vit.plate);
// `stale` dims it to half, as the Rail board's stale Claude readout.
FocusScope {
    id: root

    default property alias content: column.data
    property bool danger: false
    property bool stale: false
    property alias spacing: column.spacing
    readonly property alias hovered: pointer.containsMouse
    readonly property alias pressed: pointer.pressed
    readonly property bool hot: hovered || activeFocus
    property alias acceptedButtons: pointer.acceptedButtons
    property alias cursorShape: pointer.cursorShape
    property bool takesWheel: false // else the wheel goes on to what is under the readout

    signal clicked(var mouse)
    signal wheel(var wheel)

    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight
    opacity: stale ? 0.5 : 1
    activeFocusOnTab: true

    Keys.onReturnPressed: root.clicked(null)
    Keys.onSpacePressed: root.clicked(null)

    CutFrame {
        objectName: "dangerPlate"
        visible: root.danger
        anchors.verticalCenter: parent.verticalCenter
        x: -9
        width: parent.width + 18
        height: 34
        cut: 7
        borderWidth: 0
        fill: Neon.redHi
    }

    Column {
        id: column
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5
    }

    Brackets {
        objectName: "hoverBrackets"
        x: -7
        y: -0.5
        width: parent.width + 14
        height: parent.height + 1
        arm: 6
        shown: root.hot
        colour: root.pressed ? Neon.redHi : root.activeFocus && !root.hovered ? Neon.cy : Neon.red
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        anchors.margins: -7
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse)
        onWheel: wheel => {
            wheel.accepted = root.takesWheel;
            if (root.takesWheel)
                root.wheel(wheel);
        }
    }
}
