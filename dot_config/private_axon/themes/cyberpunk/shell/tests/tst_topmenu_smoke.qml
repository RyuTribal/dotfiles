import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell
import "cyberpunk.js" as Cyberpunk

// The cyberpunk top menu loads on axon's goldens and shows each tab without a warning.
TestCase {
    id: tc
    name: "TopMenuSmoke"
    when: windowShown

    Component {
        id: menuComponent
        TopMenu {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Popups.close(Popups.current);
        Axon.up = true;
    }

    function test_eachTabLoads() {
        for (const topic of ["media", "calendar", "weather", "claude", "claude.stats", "resources", "config"])
            Axon.serve(topic);
        const menu = createTemporaryObject(menuComponent, tc);
        for (const tab of ["media", "calendar", "weather", "stats"]) {
            Popups.open("top_menu", {
                tab: tab
            });
            tryVerify(() => menu.visible);
            wait(600);
        }
        Popups.close("top_menu");
    }
}
