import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell
import "cyberpunk.js" as Cyberpunk

// The cyberpunk theme menu against FakeAxon: its cards follow the topic's themes with CURRENT on the
// active one, Enter calls theme.set and the state frame follows the switch's op to APPLIED, to the danger
// plate with RETRY (theme.reapply) when a target failed, or to the plate saying nothing switched. Theme
// frames are the theme golden with a second, ready theme "dusk"; every name is invented.
TestCase {
    id: tc
    name: "CyberpunkThemeMenu"
    when: windowShown

    Component {
        id: menuComponent
        ThemeMenu {}
    }

    property double rev: 0

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
        Axon.replayLast = true;
    }

    function init() {
        failOnWarning(/./);
        Popups.close(Popups.current);
        Axon.up = true;
        Axon.instance = "one";
        Axon.calls = [];
    }

    function themeData(change) {
        const data = JSON.parse(JSON.stringify(Axon.fixture("theme")));
        const dusk = Object.assign(JSON.parse(JSON.stringify(data.themes[0])), {
            id: "dusk",
            name: "Dusk",
            palette: "material",
            wallpaper: "dusk.png",
            preview: null
        });
        data.themes.unshift(dusk);
        change?.(data);
        return data;
    }

    function send(change) {
        rev += 1;
        Axon.send({
            t: "snapshot",
            topic: "theme",
            rev,
            status: "ok",
            source: "live",
            observed_at: 1,
            ops: [],
            data: themeData(change)
        });
    }

    function applied(op, phase, result, statuses) {
        send(data => {
            data.active = "dusk";
            data.apply = {
                op,
                reason: "set",
                phase,
                result,
                started_at: 1,
                finished_at: 2,
                targets: ["iris", "hyprland", "kitty", "nvim", "gtk", "qt", "cursor", "hyprlock", "fuzzel", "wlogout", "gtk4", "sddm"].map(id => Object.assign({
                        id,
                        rev: 1,
                        status: "ok"
                    }, statuses?.[id] ?? {})),
                error: null
            };
        });
    }

    function find(item, name) {
        let found = item.objectName === name ? [item] : [];
        for (const child of item.children ?? [])
            found = found.concat(find(child, name));
        return found;
    }

    function one(menu, name) {
        return find(menu.contentItem, name)[0];
    }

    function opened() {
        const menu = createTemporaryObject(menuComponent, tc);
        Popups.open("theme_menu");
        tryCompare(menu, "visible", true);
        menu.requestActivate();
        tryCompare(menu, "active", true);
        tryVerify(() => menu.activeFocusItem !== null, 1000, "the keyboard reaches the menu");
        return menu;
    }

    // Selects dusk, the first card, and presses Enter; the reply names op theme.set-7.
    function switched() {
        send();
        const menu = opened();
        tryCompare(one(menu, "cards"), "count", 2);
        keyClick(Qt.Key_Left);
        keyClick(Qt.Key_Return);
        tryVerify(() => Axon.callsTo("theme.set").length === 1);
        compare(Axon.callsTo("theme.set")[0].args, {
            id: "dusk"
        });
        Axon.callsTo("theme.set")[0].done({
            ok: true,
            result: {
                op: {
                    id: "theme.set-7",
                    topic: "theme"
                }
            }
        });
        return menu;
    }

    function test_cardsTagTheCurrentTheme() {
        send();
        const menu = opened();
        tryCompare(one(menu, "cards"), "count", 2);
        compare(find(menu.contentItem, "name").map(line => line.text), ["Dusk", "Tiny"]);
        compare(find(menu.contentItem, "currentTag").map(tag => tag.visible), [false, true]);
        compare(find(menu.contentItem, "tier").map(label => label.text), ["T1 · material", "T2 · fixed"]);
        compare(one(menu, "registry").text, "2 THEMES");
        compare(find(menu.contentItem, "focusBrackets").map(brackets => brackets.shown), [false, true], "the selection starts on the current theme");
    }

    function test_theFrameFollowsTheSwitchToApplied() {
        const menu = switched();
        tryVerify(() => one(menu, "applying").visible);
        compare(one(menu, "stateLabel").text, "WAITING");
        applied("theme.set-7", "notifying", null, {
            nvim: {
                status: "running"
            },
            sddm: {
                status: "pending"
            }
        });
        tryCompare(one(menu, "stateLabel"), "text", "APPLYING");
        compare(one(menu, "progressCount").text, "6 / 8");
        applied("theme.set-7", "done", "ok");
        tryCompare(one(menu, "stateLabel"), "text", "APPLIED");
        compare(one(menu, "progressCount").text, "8 / 8");
        compare(find(one(menu, "applying"), "targetStatus").map(line => line.text).slice(-1)[0], "NEXT LOGIN");
    }

    function test_aFailedTargetGetsThePlateAndRetry() {
        const menu = switched();
        applied("theme.set-7", "done", "partial", {
            kitty: {
                status: "failed",
                error: {
                    code: "failed",
                    message: "config written, no reload"
                }
            }
        });
        tryVerify(() => one(menu, "plate").visible);
        compare(one(menu, "plateTitle").text, "KITTY FAILED");
        compare(one(menu, "plateText").text, "config written, no reload");
        verify(one(menu, "retry").visible);
        Axon.calls = [];
        keyClick(Qt.Key_Return);
        compare(Axon.calls.map(call => call.method), ["theme.reapply"]);
    }

    function test_aFailedPrepareSaysNothingSwitched() {
        const menu = switched();
        send(data => data.apply = {
                op: "theme.set-7",
                reason: "set",
                phase: "done",
                result: "failed",
                started_at: 1,
                finished_at: 2,
                targets: [],
                error: {
                    code: "failed",
                    message: "templates/kitty.conf:14: undefined value colors.nope"
                }
            });
        tryCompare(one(menu, "plateTitle"), "text", "DUSK DID NOT APPLY");
        verify(!one(menu, "retry").visible);
    }

    function test_aRefusalIsSaid() {
        send();
        const menu = opened();
        tryCompare(one(menu, "cards"), "count", 2);
        keyClick(Qt.Key_Left);
        keyClick(Qt.Key_Return);
        tryVerify(() => Axon.callsTo("theme.set").length === 1);
        Axon.callsTo("theme.set")[0].done({
            ok: false,
            error: {
                code: "conflict",
                message: "dusk is incomplete"
            }
        });
        tryCompare(one(menu, "status"), "text", "REFUSED · dusk is incomplete");
    }

    function test_axonDownSaysSoAndTakesNoChoice() {
        send();
        const menu = opened();
        tryCompare(one(menu, "cards"), "count", 2);
        Axon.up = false;
        keyClick(Qt.Key_Left);
        keyClick(Qt.Key_Return);
        compare(Axon.callsTo("theme.set"), []);
        compare(one(menu, "status").text, "AXON IS NOT ANSWERING: THE THEME CANNOT CHANGE RIGHT NOW");
        Axon.up = true;
    }
}
