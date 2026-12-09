// The cyberpunk override of the reload_popup slot (SystemDialogs board, the reload toast): whether a
// reload of iris worked, at the top centre. A success is the quiet toast with a cyan tick for a second; a
// failure is the danger plate with the error, held ten seconds. The bar under it counts down, hovering
// pauses it and holds the toast, a click dismisses it. It slides in and fades as a panel does and closes
// fast [motion 4, 9].
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.lib.shell
import qs.themes.cyberpunk.shell.dialogs
import qs.themes.cyberpunk.shell.kit

Scope {
    id: root

    property bool shown: false
    property bool failed: false
    property string errorString: ""
    property bool hovered: false
    readonly property string title: failed ? "iris: reload failed" : "iris reloaded"
    readonly property int duration: failed ? 10000 : 1000
    readonly property QtObject window: windowLoader.item

    // A new result replaces the window, so its countdown starts over.
    function showResult(failed, errorString) {
        root.shown = false;
        root.failed = failed;
        root.errorString = errorString;
        root.shown = true;
        timer.restart();
    }

    function dismiss() {
        root.shown = false;
    }

    Connections {
        target: Quickshell

        function onReloadCompleted() {
            root.showResult(false, "");
        }

        function onReloadFailed(errorString) {
            root.showResult(true, errorString);
        }
    }

    Timer {
        id: timer
        interval: root.duration
        running: root.shown && !root.hovered
        onTriggered: root.dismiss()
    }

    Loader {
        id: windowLoader
        active: root.shown

        sourceComponent: ShellWindow {
            slot: "reload_popup"
            anchors.top: true
            exclusiveZone: 0
            implicitWidth: toast.implicitWidth + 40
            implicitHeight: toast.implicitHeight + 20

            SlideIn {
                id: toast
                objectName: "toast"
                x: 20
                y: 10
                cardWidth: root.failed ? 540 : 300
                danger: root.failed
                glyph: root.failed ? "warning" : "check"
                kicker: root.failed ? "iris" : "reload"
                headline: root.failed ? "Reload failed" : "iris reloaded"
                detail: root.errorString
                remaining: progress.remaining

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onContainsMouseChanged: root.hovered = containsMouse
                    onClicked: root.dismiss()
                }
            }

            QtObject {
                id: progress
                objectName: "progress"

                property real remaining

                NumberAnimation on remaining {
                    from: 1
                    to: 0
                    duration: root.duration
                    paused: root.hovered
                }
            }
        }
    }
}
