import QtQuick
import QtQuick.Effects
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// One choice of the session grid (Session board .tile): 200 x 168, cut at the top right and bottom
// left, a thin glyph and its number on top, its name and what it does to the session at the bottom; a
// choice that closes the windows says so in red. With the keyboard it turns into the red selection with
// the glow, hovered it takes a red border; unavailable it goes quiet and says why in its last line.
// Enter or a click runs it.
FocusScope {
    id: root

    required property string name
    required property int number
    required property string glyph
    required property string title
    property string consequence
    property bool kills: false // closes the windows
    property bool available: true
    property string unavailable: "UNAVAILABLE" // the last line while it cannot run
    property bool keyboardDown: false
    readonly property alias hovered: pointer.containsMouse
    readonly property bool selected: activeFocus
    readonly property bool held: keyboardDown || pointer.pressed

    signal run

    implicitWidth: 200
    implicitHeight: 168

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = true;
            root.run();
            event.accepted = true;
        }
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            keyboardDown = false;
            event.accepted = true;
        }
    }

    // The glow of the selection (Session board .glow, a 9 px red drop shadow), behind the translucent plate.
    RectangularShadow {
        objectName: "selectionGlow"
        visible: root.selected && root.available
        anchors.fill: parent
        color: Neon.redGlow
        blur: 12
    }

    CutFrame {
        id: plate
        anchors.fill: parent
        cut: 14
        cutBottomLeft: true
        fill: !root.available ? Theme.faded(Neon.void0, 0.6) : root.selected ? Theme.faded(root.held ? Neon.redLo : Neon.redFill, 0.78) : Theme.faded(Neon.void1, 0.82)
        border: root.available && (root.selected || root.hovered) ? (root.held ? Neon.redHi : Neon.red) : Neon.line2
    }

    Glyph {
        x: 16
        y: 14
        name: root.glyph
        font.pixelSize: 38
        font.variableAxes: ({
                "FILL": 0,
                "wght": 250,
                "opsz": 40
            })
        color: !root.available ? Neon.ink3 : root.selected ? Neon.redHi : Neon.ink2
    }

    Line {
        objectName: "number"
        anchors.right: parent.right
        anchors.rightMargin: 16
        y: 16
        text: String(root.number).padStart(2, "0")
        font.family: Type.mono
        font.pixelSize: 12
        color: root.selected && root.available ? Neon.redHi : Neon.ink3
    }

    Column {
        x: 16
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        width: parent.width - 32
        spacing: 7

        Text {
            objectName: "title"
            width: parent.width
            text: root.title
            wrapMode: Text.WordWrap
            lineHeight: 1.05
            font.family: Type.ui
            font.weight: Font.DemiBold
            font.pixelSize: 18
            font.letterSpacing: Type.tracking(0.08, 18)
            font.capitalization: Font.AllUppercase
            color: root.available ? Neon.ink : Neon.ink3
        }

        Lbl {
            objectName: "consequence"
            width: parent.width
            text: root.available ? root.consequence : root.unavailable
            tone: root.available && root.kills ? "red" : "ink"
            color: root.available && root.kills && root.selected ? Neon.redHi : Neon.label(tone)
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.available ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.run()
    }
}
