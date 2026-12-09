import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.pickers
import "cyberpunk.js" as Cyberpunk

// The cyberpunk wallpaper selector against FakeAxon, as the base selector's suite checks the base one:
// its theme.list follows the topic's active theme and the search, the arrows and Enter choose, the
// active wallpaper and the selection show, and the empty, one-mode, waiting-thumbnail and axon-down
// states say so. Theme frames are the theme golden (tools/test/fixtures/theme.json, theme "tiny").
TestCase {
    id: tc
    name: "CyberpunkWallpaperSelector"
    when: windowShown

    Component {
        id: selectorComponent
        WallpaperSelector {}
    }

    Window {
        id: host
        width: 400
        height: 300
        visible: true
    }

    Component {
        id: tileComponent
        WallTile {
            width: 180
            height: 140
        }
    }

    property double rev: 0
    readonly property string thumbnailFile: Qt.resolvedUrl("tst_pickers-thumbnail.ppm").toString().replace("file://", "")

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Popups.close(Popups.current);
        Axon.up = true;
        Axon.instance = "one";
        Axon.calls = [];
    }

    function theme(change) {
        const data = JSON.parse(JSON.stringify(Axon.fixture("theme")));
        data.themes[0].wallpaper_dir = "/home/user/Pictures/Wallpapers/tiny";
        change?.(data);
        rev += 1;
        Axon.send({
            t: "snapshot",
            topic: "theme",
            rev,
            status: "ok",
            source: "live",
            observed_at: 1,
            data
        });
    }

    function row(name, fields) {
        return Object.assign({
            id: name,
            rev: 1,
            name,
            width: null,
            height: null,
            modified_at: 1,
            thumbnail: null,
            active: false
        }, fields ?? {});
    }

    function listCalls() {
        return Axon.callsTo("theme.list");
    }

    function answer(rows) {
        listCalls().slice(-1)[0].done({
            ok: true,
            result: {
                rev: 1,
                total: rows.length,
                offset: 0,
                next: null,
                items: rows
            }
        });
    }

    function opened() {
        const selector = createTemporaryObject(selectorComponent, tc);
        Popups.open("wallpaper_selector");
        tryCompare(selector, "visible", true);
        return selector;
    }

    function find(item, name) {
        let found = item.objectName === name ? [item] : [];
        for (const child of item.children ?? [])
            found = found.concat(find(child, name));
        return found;
    }

    function one(selector, name) {
        return find(selector.contentItem, name)[0];
    }

    // Opens the selector on the golden with these rows listed.
    function listed(rows) {
        const selector = opened();
        theme();
        tryVerify(() => listCalls().length === 1);
        answer(rows);
        tryCompare(one(selector, "grid"), "count", rows.length);
        return selector;
    }

    function test_listArgsFollowTheThemeAndSearch() {
        const selector = opened();
        theme();
        tryVerify(() => listCalls().length === 1);
        compare(listCalls()[0].args, {
            collection: "wallpapers",
            theme: "tiny",
            query: "",
            offset: 0,
            limit: 100
        });
        answer([row("Neon-Plaza.png")]);
        one(selector, "field").text = "neon";
        tryVerify(() => listCalls().length === 2);
        compare(listCalls()[1].args.query, "neon");
    }

    function test_theHeadNamesTheFolderAndItsFiles() {
        const selector = listed([row("a.png")]);
        compare(one(selector, "files").text, "1");
        compare(one(selector, "folder").text.endsWith("/Pictures/Wallpapers/"), true);
    }

    function test_arrowsAndEnterChoose() {
        const selector = listed([row("a.png"), row("b.png"), row("c.png"), row("d.png"), row("e.png"), row("f.png"), row("g.png")]);
        mouseMove(selector.contentItem, 2, 2); // off the tiles, so no hover moves the selection
        selector.requestActivate();
        tryCompare(selector, "active", true);
        Axon.calls = [];
        keyClick(Qt.Key_Right);
        keyClick(Qt.Key_Down);
        keyClick(Qt.Key_Return);
        compare(Axon.calls.map(call => call.args.name), ["g.png"], "right one, down a row of six");
        compare(Popups.current, "");
    }

    function test_tileShowsActiveAndSelection() {
        const tile = createTemporaryObject(tileComponent, host.contentItem, {
            modelData: row("Neon-Plaza.png", {
                thumbnail: tc.thumbnailFile,
                active: true
            })
        });
        tryCompare(findChild(tile, "thumbnail"), "status", Image.Ready);
        compare(findChild(tile, "name").text, "neon plaza");
        verify(findChild(tile, "activeTag").visible);
        verify(Qt.colorEqual(findChild(tile, "thumb").border, Neon.cyMid), "the active wallpaper's frame is cyan");
        compare(findChild(tile, "focusBrackets").shown, false);
        tile.current = true;
        verify(Qt.colorEqual(findChild(tile, "thumb").border, Neon.red), "the selection's frame is red");
        compare(findChild(tile, "focusBrackets").shown, true);
        tile.modelData = row("new.png");
        verify(!findChild(tile, "activeTag").visible);
        verify(findChild(tile, "placeholder").visible, "a placeholder until axon made the thumbnail");
    }

    function test_anEmptyFolderSaysWhereImagesGo() {
        const selector = opened();
        theme();
        tryVerify(() => listCalls().length === 1);
        answer([]);
        tryVerify(() => one(selector, "empty").visible);
        compare(one(selector, "emptyTitle").text, "NO WALLPAPERS IN THIS THEME'S FOLDER");
    }

    function test_oneModeDimsTheSwitchAndSaysWhy() {
        const selector = opened();
        theme(data => data.themes.push(Object.assign(JSON.parse(JSON.stringify(data.themes[0])), {
                id: "cozy",
                name: "Cozy",
                modes: ["dark", "light"]
            })));
        tryCompare(one(selector, "modeWhy"), "text", "Tiny has one mode, so light and dark only apply to Cozy.");
        compare(one(selector, "mode").enabled, false);
    }

    function test_waitingThumbnailsAreCounted() {
        const selector = listed([row("a.png", {
                thumbnail: tc.thumbnailFile
            }), row("b.png")]);
        verify(one(selector, "thumbnails").visible);
    }

    function test_axonDownTakesNoChoice() {
        const selector = listed([row("a.png")]);
        Axon.up = false;
        Axon.calls = [];
        verify(one(selector, "offline").visible);
        selector.requestActivate();
        tryCompare(selector, "active", true);
        keyClick(Qt.Key_Return);
        compare(Axon.calls, []);
        compare(Popups.current, "wallpaper_selector");
        Axon.up = true;
    }
}
