import QtQuick
import qs.themes.cyberpunk.shell.kit

// lib/ui's Heading in the skin (Skin.qml heading), the Settings board's .sec: a 20 px red icon and the
// title in Orbitron 700, tracked wide, upper case in red (24 px for a page, 15 for a section, 12 for a side
// panel's), then a 1 px rule to the end of the row, the red line under a page title, the quiet one else.
QtObject {
    function spacing(control) {
        return 10;
    }
    function iconSize(control) {
        return 20;
    }
    function iconColour(control) {
        return Neon.red;
    }
    function font_family(control) {
        return Type.deco;
    }
    function font_pixelSize(control) {
        return control.level === "page" ? 24 : control.section ? 15 : 12;
    }
    function font_weight(control) {
        return Font.Bold;
    }
    function font_letterSpacing(control) {
        return Type.tracking(0.18, font_pixelSize(control));
    }
    function font_capitalization(control) {
        return Font.AllUppercase;
    }
    function color(control) {
        return Neon.red;
    }

    readonly property Component rule: Component {
        Item {
            required property Item control
            anchors.fill: parent
            implicitHeight: 1

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 1
                color: control.level === "page" ? Neon.line : Neon.line2
            }
        }
    }
}
