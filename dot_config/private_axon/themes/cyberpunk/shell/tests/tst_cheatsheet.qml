import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The cyberpunk cheat sheet (Cheatsheet board) against FakeAxon, on the base suite's hypr.keybinds
// frames: the rows under their red sections with their counts, the keycaps with Super as the diamond and
// the bind's own key in red, the filter that takes what is typed on open, Esc and the close button, and
// the states: loading dashes, a stale dim, the danger plate for an error, LINK DOWN while axon is.
TestCase {
    id: tc
    name: "CyberpunkCheatsheet"
    when: windowShown

    Component {
        id: sheetComponent
        Cheatsheet {}
    }

    Component {
        id: pasteComponent
        TextInput {}
    }

    property double rev: 0

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.downShown = false;
        Popups.close(Popups.current);
        Axon.up = true;
        Axon.instance = "one";
        Axon.attachments = [];
    }

    function row(mods, key, comment) {
        return {
            mods,
            key,
            dispatcher: "exec",
            params: "",
            comment
        };
    }

    function section(name, keybinds) {
        return {
            name,
            keybinds,
            children: []
        };
    }

    function tree(extra) {
        const system = [section("Volume", [row([], "XF86AudioRaiseVolume", "Raise"), row([], "XF86AudioLowerVolume", "Lower"), row(["Super", "Shift"], "M", "Toggle mute")]), section("Apps", [row(["Super"], "Return", "Terminal"), row(["Super"], "E", "File manager")])];
        return {
            files: ["~/.config/hypr/hyprland/keybinds.lua", "~/.config/hypr/custom/keybinds.lua"],
            root: {
                name: "",
                keybinds: [],
                children: [
                    {
                        name: "System",
                        keybinds: [],
                        children: system.concat(extra ?? [])
                    },
                    {
                        name: "Window",
                        keybinds: [],
                        children: [section("Mouse", [row(["Super"], "mouse:272", "Move window"), row(["Super"], "Slash", "Cheat sheet")])]
                    }
                ]
            }
        };
    }

    function send(data, envelope) {
        rev += 1;
        Axon.send(Object.assign({
            t: "snapshot",
            topic: "hypr.keybinds",
            rev,
            status: "ok",
            source: "live",
            observed_at: Axon.now,
            data
        }, envelope ?? {}));
    }

    function opened() {
        const sheet = createTemporaryObject(sheetComponent, tc);
        Popups.open("cheatsheet");
        sheet.requestActivate();
        tryCompare(sheet, "active", true);
        return sheet;
    }

    function shown(sheet, name) {
        const found = [];
        const walk = item => {
            if (!item.visible)
                return;
            if (item.objectName === name)
                found.push(item);
            for (const child of item.children)
                walk(child);
        };
        walk(sheet.contentItem);
        return found;
    }

    function texts(sheet, name) {
        return shown(sheet, name).map(item => item.content ?? item.text);
    }

    function field(sheet) {
        return shown(sheet, "search")[0];
    }

    function test_closedItIsHiddenAndSubscribesToNothing() {
        const sheet = createTemporaryObject(sheetComponent, tc);
        compare(sheet.visible, false);
        compare(Axon.attachments, []);
    }

    function test_itSubscribesWhileOpenOnly() {
        const sheet = opened();
        compare(Axon.attachments, ["+hypr.keybinds"]);
        Popups.close("cheatsheet");
        compare(sheet.visible, false);
        compare(Axon.attachments, ["+hypr.keybinds", "-hypr.keybinds"]);
    }

    function test_everyRowShowsUnderItsSection() {
        const sheet = opened();
        send(tree());
        compare(texts(sheet, "sectionTitle"), ["Volume", "Apps", "Mouse"]);
        compare(texts(sheet, "comment"), ["Raise", "Lower", "Toggle mute", "Terminal", "File manager", "Move window", "Cheat sheet"]);
        compare(texts(sheet, "count"), ["7"]);
        compare(texts(sheet, "sectionCount"), ["03", "02", "02"]);
    }

    function test_keysShowWithIrisNamesAndSuperAsTheDiamond() {
        const sheet = opened();
        send(tree());
        const keys = texts(sheet, "key");
        verify(!keys.includes("󰖳"), JSON.stringify(keys));
        // Super is the diamond keycap: one per bind on Super, and the legend's.
        compare(shown(sheet, "superKey").length, 5 + 1);
        verify(keys.includes("LMB"), JSON.stringify(keys));
        verify(keys.includes("ENTER"), JSON.stringify(keys));
        verify(keys.includes("/"), JSON.stringify(keys));
    }

    function test_superInAnyCaseIsTheDiamondAndPunctuationIsItself() {
        const sheet = opened();
        send(tree([section("Keys", [row(["SUPER", "CTRL"], "Period", "Emoji"), row(["Ctrl", "Alt"], "Delete", "Session"), row(["SUPER"], "Page_↑/↓", "Send")])]));
        const keys = texts(sheet, "key");
        compare(shown(sheet, "superKey").length, 5 + 2 + 1);
        verify(!keys.includes("SUPER"), JSON.stringify(keys));
        verify(keys.includes(".") && keys.includes("DEL") && keys.includes("PG↑↓"), JSON.stringify(keys));
    }

    function test_typingOnOpenGoesToTheSearchField() {
        const sheet = opened();
        send(tree());
        verify(field(sheet).activeFocus);
        keyClick(Qt.Key_V);
        keyClick(Qt.Key_O);
        keyClick(Qt.Key_L);
        compare(field(sheet).text, "vol");
        compare(texts(sheet, "comment"), ["Raise", "Lower", "Toggle mute"]);
        compare(texts(sheet, "sectionTitle"), ["Volume"]);
        compare(texts(sheet, "count"), ["3 / 7"]);
    }

    function test_noMatchSaysSo() {
        const sheet = opened();
        send(tree());
        field(sheet).text = "zzz";
        compare(texts(sheet, "comment"), []);
        compare(texts(sheet, "empty"), ["No keybind matches “zzz”"]);
    }

    function test_escWithTextClearsTheText() {
        const sheet = opened();
        send(tree());
        field(sheet).text = "vol";
        keyClick(Qt.Key_Escape);
        compare(field(sheet).text, "");
        compare(Popups.current, "cheatsheet");
        compare(texts(sheet, "comment").length, 7);
    }

    function test_escOnAnEmptyFieldCloses() {
        const sheet = opened();
        send(tree());
        keyClick(Qt.Key_Escape);
        compare(Popups.current, "");
        compare(sheet.visible, false);
    }

    function test_theSearchStartsEmptyOnEachOpen() {
        const sheet = opened();
        send(tree());
        field(sheet).text = "vol";
        Popups.close("cheatsheet");
        Popups.open("cheatsheet");
        compare(field(sheet).text, "");
    }

    function test_aNewTreeReplacesTheRows() {
        const sheet = opened();
        send(tree());
        send(tree([section("Screens", [row(["Super"], "P", "Project")])]));
        compare(texts(sheet, "sectionTitle"), ["Volume", "Apps", "Screens", "Mouse"]);
        compare(texts(sheet, "count"), ["8"]);
    }

    function test_beforeTheFirstSnapshotItShowsDashes() {
        const sheet = opened();
        compare(texts(sheet, "note"), ["--"]);
        compare(texts(sheet, "comment"), []);
    }

    function test_anEmptyTreeSaysSo() {
        const sheet = opened();
        send({
            files: [],
            root: {
                name: "",
                keybinds: [],
                children: []
            }
        });
        compare(texts(sheet, "empty"), ["No keybinds"]);
    }

    function test_staleRowsDimWithTheirAge() {
        const sheet = opened();
        Axon.now = 200000;
        send(tree(), {
            status: "stale",
            observed_at: 80000
        });
        compare(texts(sheet, "note"), ["as of 2 min ago"]);
        verify(shown(sheet, "columns")[0].opacity < 1);
        compare(texts(sheet, "comment").length, 7);
    }

    function test_anErrorShowsItsMessage() {
        const sheet = opened();
        send(null, {
            status: "error",
            error: {
                code: "io",
                message: "keybinds.lua: cannot read"
            }
        });
        compare(texts(sheet, "plateDetail"), ["⚠ keybinds.lua: cannot read"]);
        compare(texts(sheet, "plateHeading"), ["Keybinds error"]);
        compare(texts(sheet, "note"), []);
    }

    function test_aCommentCanBeCopied() {
        const sheet = opened();
        send(tree());
        const comment = shown(sheet, "comment")[3];
        const paste = createTemporaryObject(pasteComponent, tc);
        comment.selectAll();
        comment.copy();
        paste.paste();
        compare(paste.text, "Terminal");
    }

    function test_openingAnotherPopupClosesIt() {
        const sheet = opened();
        Popups.open("reload_popup");
        compare(sheet.visible, false);
    }

    function test_theBindsOwnKeyIsFramedRed() {
        const sheet = opened();
        send(tree());
        const enter = shown(sheet, "key").find(key => key.text === "ENTER");
        compare(findChild(enter, "keyPlate").border, Neon.redMid);
        compare(enter.height, 20);
        compare(enter.children.find(child => child.text === "ENTER").color, Neon.ink);
    }

    function test_theCloseButtonCloses() {
        const sheet = opened();
        send(tree());
        mouseClick(shown(sheet, "close")[0]);
        compare(Popups.current, "");
    }

    function test_axonDownShowsLinkDown() {
        Axon.downShown = true;
        const sheet = opened();
        compare(shown(sheet, "noteDown").length, 1);
        compare(texts(sheet, "note"), []);
    }

    function test_theFilterMarkerLightsWithFocus() {
        const sheet = opened();
        verify(field(sheet).activeFocus);
        compare(shown(sheet, "searchMarker")[0].color, Neon.redHi);
    }
}
