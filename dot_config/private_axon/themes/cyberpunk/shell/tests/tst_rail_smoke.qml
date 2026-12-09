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

    // Each zone keeps its blocks inside it, also on a narrow screen: a block never reaches past its zone's
    // edge into the compass.
    function test_noBlockReachesPastItsZone_data() {
        return [
            {
                tag: "1920",
                width: 1920
            },
            {
                tag: "1500",
                width: 1500
            }
        ];
    }

    function test_noBlockReachesPastItsZone(data) {
        for (const topic of ["power.battery", "resources", "claude", "hypr", "calendar", "media", "weather", "tray", "input", "audio", "network", "bluetooth", "notify", "power.mode"])
            Axon.serve(topic);
        const window = createTemporaryObject(windowComponent, tc, {
            width: data.width
        });
        wait(500);
        const zone = findChild(window, "leftZone");
        for (const block of zone.children) {
            if (block.visible && block.width > 0)
                verify(block.x + block.width <= zone.width + 0.5, `a block spans ${block.x} to ${block.x + block.width} of ${zone.width}`);
        }
    }
}
