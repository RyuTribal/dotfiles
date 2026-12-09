import QtQuick
import qs.lib.axon
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit

// The search's notice line under the field: a refused call or the trouble of the mode's topic, as
// content a person can select and whose links open. While axon is down it leads with a glitched LINK
// DOWN, the theme's one sign of a compromised state.
Item {
    id: root

    property string text

    visible: text !== ""
    implicitHeight: visible ? Math.max(body.implicitHeight, down.implicitHeight) + 12 : 0

    Glitch {
        id: down
        objectName: "linkDown"
        visible: !Axon.up
        x: 16
        y: 2
        text: "LINK DOWN"
        font.family: Type.deco
        font.weight: Font.DemiBold
        font.pixelSize: 12
        font.letterSpacing: Type.tracking(0.22, 12)
    }

    ContentText {
        id: body
        x: down.visible ? down.x + down.width + 12 : 16
        y: 0
        width: parent.width - x - 16
        content: root.text
        wrapMode: TextEdit.Wrap
        color: Axon.up ? Neon.ink3 : Neon.redHi
        font.family: Type.ui
        font.weight: Font.Medium
        font.pixelSize: 14
        selectionColor: Neon.redLo
    }
}
