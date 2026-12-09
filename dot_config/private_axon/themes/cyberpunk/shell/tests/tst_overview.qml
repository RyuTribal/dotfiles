import QtQuick
import QtTest
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// Scan mode against FakeAxon and the hypr golden (tools/test/fixtures/hypr.json): monitor eDP-1 at
// 6528,64, 1920x1200, 40 px reserved on top, workspace 6 active, discord on 5 and kitty on 6 (the focused
// window), both at 6534,110 and 1908x1148. With the default 0.18 scale a tile is 345.6 x 208.8. What each
// window shows, what the keys and clicks do, and the scan's states.
TestCase {
    id: tc
    name: "CyberpunkOverview"
    when: windowShown

    Component {
        id: overviewComponent
        Overview {}
    }

    property var screensBefore: null

    function initTestCase() {
        screensBefore = Quickshell.screens;
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Popups.close(Popups.current);
        Quickshell.screens = [screensBefore[0]];
        Quickshell.detached = [];
        Axon.up = true;
        Axon.instance = "one";
        Axon.now = 1000000;
        Axon.calls = [];
        Axon.replayLast = false;
        DesktopEntries.apps = [];
        Hyprland.toplevels.values = [
            {
                address: "55daf6cce750",
                wayland: {
                    appId: "discord"
                }
            }
        ];
    }

    function opened(args) {
        const overview = createTemporaryObject(overviewComponent, tc);
        verify(overview !== null);
        Popups.open("overview", args);
        verify(overview.search !== null);
        return overview;
    }

    function windowOf(overview) {
        return Array.from(overview.data).find(child => child.instances !== undefined).instances[0];
    }

    function find(item, name) {
        let found = item.objectName === name ? [item] : [];
        for (const child of item.children ?? [])
            found = found.concat(find(child, name));
        return found;
    }

    function one(item, name) {
        const found = find(item, name);
        compare(found.length, 1, `one ${name}`);
        return found[0];
    }

    function targets(item) {
        const found = [];
        const walk = node => {
            if (node.window !== undefined && node.toplevel !== undefined)
                found.push(node);
            for (const child of node.children ?? [])
                walk(child);
        };
        walk(item);
        return found.sort((a, b) => a.window.workspace - b.window.workspace);
    }

    // The golden with its monitor named as the test's screen, so each window finds its own monitor row.
    function serveHypr() {
        const hypr = Axon.fixture("hypr");
        const name = Quickshell.screens[0].name;
        for (const row of hypr.monitors.concat(hypr.windows, hypr.workspaces))
            row.monitor = row.monitor === "eDP-1" ? name : row.monitor;
        hypr.monitors[0].id = name;
        Axon.serve("hypr", {
            data: hypr
        });
    }

    function scanned() {
        const overview = opened();
        const window = windowOf(overview);
        serveHypr();
        tryVerify(() => find(window.contentItem, "workspace").length === 10, 2000, "ten tiles");
        return window;
    }

    // Scan mode spans the screen over the rail's zone, and a click on the scrim is a click outside.
    function test_theScrimCoversTheScreenAndAClickOnItCloses() {
        const window = windowOf(opened());
        compare(window.exclusionMode, ExclusionMode.Ignore);
        const scrim = one(window.contentItem, "scrim");
        tryCompare(scrim, "width", window.width);
        compare(scrim.height, window.height);
        compare(scrim.color, Neon.scrim);
        mouseClick(scrim, 20, window.height - 20);
        compare(Popups.current, "");
        compare(window.visible, false);
    }

    // The board's tiles: ten workspaces of the active group, captioned, the active one framed red.
    function test_tilesAreCaptionedAndTheActiveOneIsFramed() {
        const window = scanned();
        const tiles = find(window.contentItem, "workspace");
        compare(tiles.map(tile => tile.number), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]);
        fuzzyCompare(tiles[0].width, 345.6, 0.001);
        fuzzyCompare(tiles[0].height, 208.8, 0.001);
        const numbers = find(window.contentItem, "number").map(label => label.text);
        compare(numbers[0], "WS 01");
        compare(numbers[5], "WS 06 · ACTIVE");
        const counts = find(window.contentItem, "count").map(label => label.text);
        compare(counts[0], "EMPTY");
        compare(counts[4], "1 TARGET");
        compare(counts[5], "1 TARGET");
        compare(one(window.contentItem, "summary").text, "2 TARGETS · 2 OF 10 OCCUPIED");
        const active = one(window.contentItem, "active");
        // workspace 6: the second row's first tile, under its caption
        tryVerify(() => Math.abs(active.x) < 0.001 && Math.abs(active.y - (20 + 208.8 + 20 + 20)) < 0.001, 2000, `active at ${active.x},${active.y}`);
        compare(active.width, tiles[5].width);
    }

    // Each window at its place on its tile with its live picture, its tag naming it, the focused one in
    // yellow with its brackets.
    function test_targetsShowTheirWindows() {
        const window = scanned();
        const shown = targets(window.contentItem);
        compare(shown.map(target => target.window.class), ["discord", "kitty"]);
        fuzzyCompare(shown[0].x, 6 * 0.18 + (345.6 + 18) * 4, 0.001);
        fuzzyCompare(shown[0].y, 6 * 0.18 + 20, 0.001);
        fuzzyCompare(shown[0].width, 1908 * 0.18, 0.001);
        compare(one(shown[0], "picture").captureSource, Hyprland.toplevels.values[0].wayland);
        compare(one(shown[1], "picture").captureSource, null);
        compare(one(shown[0], "title").text, "window 1");
        compare(one(shown[0], "class").text, "discord");
        compare(one(shown[0], "meta").text, "WS5");
        compare(one(shown[0], "xwayland").visible, false);
        compare(shown[1].focused, true, "kitty is hypr's active window");
        compare(shown[0].focused, false);
        tryCompare(one(shown[1], "brackets"), "opacity", 1);
        compare(one(shown[1], "brackets").colour, Neon.yel);
        compare(one(shown[0], "brackets").opacity, 0);
    }

    function test_clicksFocusCloseAndGo() {
        const window = scanned();
        const discord = targets(window.contentItem)[0];
        discord.middleClicked();
        compare(Axon.calls.map(call => [call.method, call.args]), [["hypr.close_window",
                {
                    window: "stableid:18000008"
                }
            ]]);
        compare(Popups.current, "overview", "a middle click leaves the overview open");
        discord.clicked();
        compare(Axon.calls[1].method, "hypr.focus_window");
        compare(Popups.current, "");
        // The scan is made again on open and subscribes again; axon sends it the last snapshot.
        Axon.replayLast = true;
        Popups.open("overview");
        tryVerify(() => find(window.contentItem, "workspace").length === 10, 1000, "the scan is laid out");
        const tiles = find(window.contentItem, "workspace");
        waitForRendering(window.contentItem);
        mouseClick(tiles[2]);
        compare(Axon.calls[2].method, "hypr.focus_workspace");
        compare(JSON.stringify(Axon.calls[2].args), JSON.stringify({
            id: 3
        }));
    }

    // A window dropped on another tile moves there; dropped on its own it goes home.
    function test_dragMovesAWindow() {
        const window = scanned();
        const kitty = targets(window.contentItem)[1];
        const tiles = find(window.contentItem, "workspace");
        kitty.picked();
        tiles[1].children.find(child => child.keys !== undefined).entered(null);
        kitty.dropped();
        compare(Axon.callsTo("hypr.move_window").map(call => call.args), [
            {
                window: "stableid:18000009",
                workspace: 2
            }
        ]);
    }

    // The query: the prefixes under the field while nothing is typed, the rows in the card once
    // something is; Enter runs the selected row, Up and Down move the red frame between rows.
    function test_typingShowsRowsAndEnterRunsTheSelectedOne() {
        DesktopEntries.apps = ["Firefox", "Fire Starter"].map(name => ({
                    name,
                    genericName: "",
                    keywords: [],
                    categories: [],
                    icon: "firefox",
                    command: [name.toLowerCase().replace(" ", "-")],
                    actions: []
                }));
        const overview = opened();
        const window = windowOf(overview);
        const prefixes = one(window.contentItem, "prefixes");
        compare(prefixes.visible, true);
        window.requestActivate();
        tryCompare(window, "active", true);
        keyClick(Qt.Key_F);
        keyClick(Qt.Key_I);
        keyClick(Qt.Key_R);
        tryCompare(overview.search, "query", "fir");
        compare(prefixes.visible, false);
        const rows = one(window.contentItem, "rows");
        tryVerify(() => rows.count >= 2, 2000, "two app rows");
        compare(rows.currentIndex, 0);
        const types = find(rows, "type").map(label => label.text);
        compare(types[0], "App");
        keyClick(Qt.Key_Down);
        compare(rows.currentIndex, 1);
        keyClick(Qt.Key_Up);
        keyClick(Qt.Key_Return);
        compare(Popups.current, "");
        compare(Quickshell.detached.length, 1);
        compare(Quickshell.detached[0].slice(-1)[0], "firefox");
    }

    function test_escClosesWithTextTyped() {
        const overview = opened();
        const window = windowOf(overview);
        window.requestActivate();
        tryCompare(window, "active", true);
        keyClick(Qt.Key_X);
        tryCompare(overview.search, "text", "x");
        keyClick(Qt.Key_Escape);
        compare(Popups.current, "");
    }

    function test_leftAndRightWithNothingTypedChangeWorkspace() {
        const window = windowOf(opened());
        window.requestActivate();
        tryCompare(window, "active", true);
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Left);
        compare(Axon.callsTo("hypr.focus_workspace").map(call => call.args.relative), [1, -1]);
    }

    // The scan's states: acquiring before hypr's first frame, glitched NO SIGNAL with axon down and no
    // data, the grid dimmed under the link-down line when what it shows is stale.
    function test_scanStates() {
        const overview = opened();
        const window = windowOf(overview);
        const line = () => one(window.contentItem, "stateLine");
        tryCompare(line(), "text", "ACQUIRING");
        compare(one(window.contentItem, "workspaces").visible, false);
        compare(find(window.contentItem, "glitchSlice").filter(slice => slice.parent.visible).length, 0);
        Axon.up = false;
        compare(line().text, "AXON IS NOT RUNNING");
        verify(find(window.contentItem, "glitchSlice").some(slice => slice.parent.visible), "NO SIGNAL glitches");
        Axon.up = true;
        serveHypr();
        const grid = one(window.contentItem, "workspaces");
        compare(grid.visible, true);
        compare(grid.opacity, 1);
        Axon.downSince = 1000000 - 60000;
        Axon.up = false;
        compare(grid.visible, true);
        compare(grid.opacity, 0.5);
        verify(one(window.contentItem, "staleLine").text.startsWith("LINK DOWN · AS OF "));
        compare(one(window.contentItem, "summary").visible, false);
    }

    // A row's own actions are buttons that run them.
    function test_aRowsActionsAreButtons() {
        DesktopEntries.apps = [
            {
                name: "Firefox",
                genericName: "",
                keywords: [],
                categories: [],
                icon: "firefox",
                command: ["firefox"],
                actions: [
                    {
                        name: "New private window",
                        icon: "",
                        command: ["firefox", "--private-window"]
                    }
                ]
            }
        ];
        const overview = opened();
        const window = windowOf(overview);
        overview.search.text = "fire";
        tryCompare(overview.search, "query", "fire");
        const rows = one(window.contentItem, "rows");
        tryVerify(() => find(rows, "button").length === 1, 2000, "one action button");
        const button = find(rows, "button")[0];
        compare(button.Accessible.name, "New private window");
        button.clicked(Qt.LeftButton);
        compare(Quickshell.detached.length, 1);
        compare(Quickshell.detached[0].slice(-2), ["firefox", "--private-window"]);
    }

    // With axon down the notice line leads with a glitched LINK DOWN.
    function test_theNoticeWhileAxonIsDown() {
        const overview = opened();
        const window = windowOf(overview);
        const notice = one(window.contentItem, "notice");
        compare(notice.visible, false);
        Axon.up = false;
        overview.search.text = ";";
        tryCompare(overview.search, "query", ";");
        tryCompare(notice, "visible", true);
        compare(notice.text, "axon is not running");
        compare(one(window.contentItem, "linkDown").visible, true);
    }
}
