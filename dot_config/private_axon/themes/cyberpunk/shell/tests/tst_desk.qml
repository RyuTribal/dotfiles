import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.lib.axon
import qs.lib.config
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// What the desk shows under the windows (Main board): the background keeps the base's wallpaper and its
// clock spot, with the clock drawn as the theme's readout plate in fixed ink; the screen corners are cut,
// void triangles with the frame's line on the diagonal, drawn per appearance.fakeScreenRounding.
TestCase {
    id: tc
    name: "CyberpunkDesk"
    when: windowShown

    Component {
        id: backgroundComponent
        Background {}
    }

    Component {
        id: cornersComponent
        ScreenCorners {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.up = true;
        Axon.instance = "one";
        Axon.calls = [];
        Config.options.background.showClock = true;
        Config.options.background.fixedClockPosition = false;
        Config.options.time.format = "hh:mm";
        Config.options.appearance.fakeScreenRounding = 2;
    }

    function serveHypr(fullscreen) {
        const data = Axon.fixture("hypr");
        const monitor = data.monitors[0];
        monitor.id = Quickshell.screens[0].name;
        for (const row of data.workspaces.concat(data.windows))
            row.monitor = monitor.id;
        for (const workspace of data.workspaces)
            workspace.has_fullscreen = fullscreen && workspace.ws_id === monitor.active_workspace;
        data.focused_monitor = monitor.id;
        Axon.serve("hypr", {
            data: data
        });
    }

    function test_theClockIsTheReadoutPlateInFixedInk() {
        const background = createTemporaryObject(backgroundComponent, tc);
        serveHypr(false);
        const backdrop = background.windows[0].backdrop;
        const plate = backdrop.clock;
        verify(plate !== null);
        compare(plate.fill, Neon.panel);
        compare(plate.border, Neon.line);
        compare(findChild(plate, "deskTime").text, backdrop.time);
        compare(findChild(plate, "deskTime").color, Neon.ink);
        compare(findChild(plate, "deskTime").font.family, Type.deco);
        compare(findChild(plate, "deskDate").text, backdrop.date);
        verify(!findChild(plate, "lockedLine").visible);
        compare(background.windows[0].color, Neon.void0);
    }

    // The wallpaper's colour does not reach the plate: the palette is fixed.
    function test_aDominantColourLeavesTheInk() {
        const background = createTemporaryObject(backgroundComponent, tc);
        serveHypr(false);
        const backdrop = background.windows[0].backdrop;
        tryVerify(() => Axon.callsTo("theme.clock_spot").length > 0);
        const spots = Axon.callsTo("theme.clock_spot");
        const spot = spots[spots.length - 1];
        compare(spot.args.box_w, Math.round(backdrop.clock.implicitWidth + 40));
        spot.done({
            ok: true,
            result: {
                center_x: 100,
                center_y: 200,
                dominant_color: "#20ff20"
            }
        });
        compare(backdrop.clockAlignment, Text.AlignLeft);
        compare(findChild(backdrop.clock, "deskTime").color, Neon.ink);
        compare(findChild(backdrop.clock, "deskTime").x, 0);
    }

    function test_theClockGoesWithShowClock() {
        const background = createTemporaryObject(backgroundComponent, tc);
        const backdrop = background.windows[0].backdrop;
        verify(backdrop.clock !== null);
        Config.options.background.showClock = false;
        compare(backdrop.clock, null);
    }

    function test_cornersAreCutAndFollowTheRoundingMode() {
        const corners = createTemporaryObject(cornersComponent, tc);
        serveHypr(false);
        const perScreen = corners.screens[0];
        compare(perScreen.windows.length, 4);
        for (const corner of perScreen.windows) {
            compare(corner.slot, "screen_corners");
            compare(corner.implicitWidth, 14);
            verify(corner.visible);
        }
        serveHypr(true);
        verify(!perScreen.windows[0].visible, "hidden under fullscreen in mode 2");
        Config.options.appearance.fakeScreenRounding = 1;
        verify(perScreen.windows[0].visible);
        Config.options.appearance.fakeScreenRounding = 0;
        verify(!perScreen.windows[0].visible);
    }
}
