import QtQuick
import qs.lib.axon
import qs.themes.cyberpunk.shell.kit

// axon unreachable (the base bar's axon-down icon): once the shell has had no hello from axon for 3 s,
// LINK · DOWN on a glitch, the theme's mark of a compromised state; gone with the next hello. Hovering
// says why and which command tells more.
Readout {
    id: root

    property var screen: null

    objectName: "linkDown"
    visible: Axon.downShown

    Lbl {
        text: "Link"
    }

    Glitch {
        objectName: "linkDownGlitch"
        text: "DOWN"
        font.family: Type.deco
        font.weight: Font.Bold
        font.pixelSize: 13
        font.letterSpacing: Type.tracking(0.12, 13)
    }

    HoverCard {
        target: root
        screen: root.screen
        wanted: root.hovered
        hot: true
        kicker: "LINK · AXON"
        title: "Unreachable"

        CardNote {
            objectName: "linkDownReason"
            text: Axon.lastError || "waiting for axon to answer"
        }

        Line {
            text: "systemctl --user status axond.socket axond"
            font.family: Type.mono
            font.pixelSize: 12
            color: Neon.ink2
        }
    }
}
