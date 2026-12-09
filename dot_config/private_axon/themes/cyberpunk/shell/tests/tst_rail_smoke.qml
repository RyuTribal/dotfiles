import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell.rail
import "cyberpunk.js" as Cyberpunk

TestCase {
    id: tc
    name: "RailSmoke"
    when: windowShown

    Component {
        id: windowComponent
        RailWindow {
            shellScreen: Quickshell.screens[0]
            width: 1920
        }
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
    }

    function test_loads() {
        for (const topic of ["power.battery", "resources", "claude", "hypr", "calendar", "media", "weather", "tray", "input", "audio", "network", "bluetooth", "notify", "power.mode"])
            Axon.serve(topic);
        const window = createTemporaryObject(windowComponent, tc);
        verify(window);
        wait(500);
    }
}
