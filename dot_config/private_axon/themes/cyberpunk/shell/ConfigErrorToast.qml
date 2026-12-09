// The cyberpunk override of the config_error_toast slot (SystemDialogs board, the failed toast's danger
// plate): ~/.config/iris/config.json does not parse, with the parser's message. It shows while the file
// is broken and hides once a fixed file loads; until then iris keeps the last good values. No countdown:
// it stays as long as the file is broken.
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.lib.config
import qs.lib.shell
import qs.themes.cyberpunk.shell.dialogs

Scope {
    id: root

    readonly property bool shown: Config.ready && !Config.fileValid
    readonly property string text: `config.json has an error; changes are not saved until it is fixed: ${Config.parseError}`
    readonly property QtObject window: loader.item

    Loader {
        id: loader
        active: root.shown

        sourceComponent: ShellWindow {
            slot: "config_error_toast"
            anchors.top: true
            exclusiveZone: 0
            implicitWidth: toast.implicitWidth + 40
            implicitHeight: toast.implicitHeight + 20

            SlideIn {
                id: toast
                objectName: "toast"
                x: 20
                y: 10
                cardWidth: 540
                danger: true
                glyph: "warning"
                kicker: "iris · config"
                headline: "config.json invalid"
                detail: root.text
            }
        }
    }
}
