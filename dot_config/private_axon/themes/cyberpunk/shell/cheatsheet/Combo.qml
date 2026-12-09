pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.ui
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.cheatsheet as Base

// A bind's keys (Cheatsheet board .ks): key caps cut at the bottom right with the names in capitals, the
// modifiers side by side, Super in any case as the red diamond, then a plus and the bind's own key, the
// main one in its red frame. A bind on Super_L alone shows its modifiers only, as the base sheet does.
Row {
    id: root

    required property var modelData
    readonly property bool showsKey: Base.CheatsheetScripts.cheatsheet.showsKey(modelData.key)
    // The board writes punctuation as itself and long names short; the rest are the base's names.
    readonly property var shortNames: ({
            "Period": ".",
            "Comma": ",",
            "Minus": "-",
            "Equal": "=",
            "BracketLeft": "[",
            "BracketRight": "]",
            "Delete": "Del",
            "Escape": "Esc",
            "Page_↑/↓": "PG↑↓",
            "Scroll ↑/↓": "Scroll↑↓"
        })

    function capText(name) {
        return (shortNames[name] ?? Base.CheatsheetScripts.cheatsheet.keyLabel(name)).toUpperCase();
    }

    spacing: 3

    Repeater {
        model: root.modelData.mods

        Loader {
            id: cap

            required property string modelData

            sourceComponent: modelData.toLowerCase() === "super" ? superKey : modKey

            Component {
                id: superKey
                SuperKey {}
            }

            Component {
                id: modKey
                KeyCap {
                    objectName: "key"
                    look: ({
                            cut: 4,
                            minWidth: 20
                        })
                    text: root.capText(cap.modelData)
                }
            }
        }
    }

    Line {
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showsKey && root.modelData.mods.length > 0
        leftPadding: 2
        rightPadding: 2
        text: "+"
        font.family: Type.mono
        font.pixelSize: 11
        color: Neon.ink3
    }

    KeyCap {
        objectName: "key"
        anchors.verticalCenter: parent.verticalCenter
        visible: root.showsKey
        look: ({
                cut: 4,
                minWidth: 20,
                main: true
            })
        text: root.capText(root.modelData.key)
    }
}
