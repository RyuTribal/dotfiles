import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.lib.topics
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The cyberpunk popup stack over lib/topics/Notifications.qml and FakeAxon, fed `notify` frames written
// here, shaped as engines/notify/src/topic.rs's ItemRow (no golden). It carries the base popup suite's
// window rules (the mask covers the groups, the window hides only once the last group has left, nothing
// shows while locked) and checks what each group draws and the calls its controls make.
TestCase {
    id: tc
    name: "CyberpunkNotify"
    when: windowShown
    width: 480
    height: 800

    property double rev: 0
    readonly property double base: Date.now() - 30000

    Component {
        id: popupComponent
        NotificationPopup {}
    }

    function row(id, app, offset, summary, extra) {
        return Object.assign({
            id: String(id),
            rev: 1,
            app_name: app,
            app_icon: "",
            desktop_entry: app,
            summary: summary,
            body: "",
            image: "",
            urgency: "normal",
            time: tc.base + offset,
            actions: [],
            popup: true,
            popup_at: tc.base,
            popup_until: null,
            held: false,
            transient: false
        }, extra ?? {});
    }

    function frame(items) {
        tc.rev += 1;
        Axon.send({
            t: "snapshot",
            topic: "notify",
            rev: tc.rev,
            status: "ok",
            source: "live",
            observed_at: 1,
            ops: [],
            data: {
                server: {
                    name: "org.freedesktop.Notifications",
                    owned: true
                },
                dnd: false,
                count: items.length,
                items: items.slice().reverse()
            }
        });
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        Session.locked = false;
        Axon.up = true;
        Axon.now = Date.now();
        frame([]);
        Axon.calls = [];
        failOnWarning(/./);
    }

    function makePopup() {
        const window = createTemporaryObject(popupComponent, tc);
        window.height = 800; // the layer shell would stretch it top to bottom
        return window;
    }

    function groupItem(window, app) {
        return window.list.contentItem.children.find(child => child.modelData === app) ?? null;
    }

    function shownGroups(window) {
        return window.list.contentItem.children.filter(child => child.modelData !== undefined && child.visible);
    }

    function settle(window, apps) {
        tryVerify(() => {
            const shown = shownGroups(window);
            if (shown.map(group => group.modelData).sort().join() !== apps.slice().sort().join())
                return false;
            const height = shown.reduce((sum, group) => sum + group.height, 0) + window.list.spacing * Math.max(0, shown.length - 1);
            return Math.abs(window.list.contentHeight - height) < 0.5;
        }, 5000, `the stack settles on [${apps.join(", ")}]`);
    }

    // Every descendant of `item` named `name`, depth first in child order.
    function named(item, name) {
        const found = [];
        for (const child of item.children) {
            if (child.objectName === name)
                found.push(child);
            found.push(...named(child, name));
        }
        return found;
    }

    function rect(item) {
        const origin = item.mapToItem(null, 0, 0);
        return {
            x: Math.round(origin.x),
            y: Math.round(origin.y),
            bottom: Math.round(origin.y + item.height),
            right: Math.round(origin.x + item.width)
        };
    }

    function checkMaskCoversGroups(window, label) {
        const mask = rect(window.mask.item);
        const shown = shownGroups(window).map(rect);
        verify(shown.length > 0, `${label}: a group shows`);
        const top = Math.min(...shown.map(group => group.y));
        const bottom = Math.max(...shown.map(group => group.bottom));
        verify(Math.abs(mask.y - top) <= 1, `${label}: the mask starts at ${mask.y}, the top group at ${top}`);
        verify(Math.abs(mask.bottom - bottom) <= 1, `${label}: the mask ends at ${mask.bottom}, the last group at ${bottom}`);
        for (const group of shown)
            verify(group.x >= mask.x && group.right <= mask.right, `${label}: a group is inside the mask sideways`);
    }

    function test_theNewestSitsAtTheBottomLeftCorner() {
        const window = makePopup();
        frame([row(1, "older", 0, "first"), row(2, "newer", 1000, "second")]);
        settle(window, ["older", "newer"]);
        const newest = rect(groupItem(window, "newer"));
        const older = rect(groupItem(window, "older"));
        compare(newest.x, 28);
        compare(newest.bottom, window.height - 28);
        compare(older.bottom, newest.y - 8);
        verify(window.anchors.left && window.anchors.bottom && !window.anchors.right);
    }

    function test_theMaskCoversTheGroups() {
        const window = makePopup();
        frame([row(1, "one", 0, "a"), row(2, "two", 1000, "b")]);
        settle(window, ["one", "two"]);
        checkMaskCoversGroups(window, "two groups");
        frame([row(1, "one", 0, "a")]);
        settle(window, ["one"]);
        checkMaskCoversGroups(window, "after the newer one left");
    }

    function test_theWindowHidesOnceTheLastGroupHasLeft() {
        const window = makePopup();
        verify(!window.visible, "no popup, no window");
        frame([row(1, "one", 0, "a")]);
        settle(window, ["one"]);
        verify(window.visible);
        const group = groupItem(window, "one");
        let shownWhenLeaving = null;
        group.leavingChanged.connect(() => shownWhenLeaving = window.visible);
        frame([]);
        tryVerify(() => shownWhenLeaving !== null, 2000, "the group collapses");
        verify(shownWhenLeaving, "the window stays while the group collapses");
        tryVerify(() => !window.visible, 5000, "the window hides once the group has left");
        compare(window.mask.item.height, 0);
    }

    function test_nothingShowsWhileLocked() {
        const window = makePopup();
        Session.locked = true;
        frame([row(1, "one", 0, "a")]);
        verify(!window.visible);
        Session.locked = false;
        verify(window.visible);
    }

    function test_aSingleShowsItsSummaryBodyAndOwnActions() {
        const window = makePopup();
        frame([row(1, "discord", 0, "Pilot_Ryu", {
                body: "you around for the raid at 21?",
                actions: [
                    {
                        id: "reply",
                        label: "Reply"
                    },
                    {
                        id: "dismiss",
                        label: "Dismiss"
                    }
                ]
            })]);
        settle(window, ["discord"]);
        const group = groupItem(window, "discord");
        compare(findChild(group, "appLabel").text, "Incoming · discord");
        compare(findChild(group, "summary").text, "Pilot_Ryu");
        compare(findChild(group, "body").text, "you around for the raid at 21?");
        const actions = findChild(group, "ownActions");
        verify(actions.visible);
        const reply = actions.children.find(child => child.text === "Reply");
        compare(reply.look.tone, "cy");
        reply.click();
        compare(Axon.callsTo("notify.invoke_action").length, 1);
        compare(Axon.callsTo("notify.invoke_action")[0].args.action, "reply");
    }

    function test_severalFoldToTheirTwoNewestLines() {
        const window = makePopup();
        frame([row(1, "steam", 0, "Old"), row(2, "steam", 1000, "Update queued", {
                body: "Counter-Strike 2"
            }), row(3, "steam", 2000, "Download complete", {
                body: "Cyberpunk 2077 is ready"
            })]);
        settle(window, ["steam"]);
        const group = groupItem(window, "steam");
        compare(findChild(group, "unfold").figure, "3");
        const lines = named(group, "lineSummary");
        compare(lines.length, 2);
        compare(lines[0].text, "Download complete");
        compare(lines[1].text, "Update queued");
        compare(String(lines[1].color), String(Neon.ink3), "the older line is in the third ink");
        verify(!findChild(group, "summary").visible);
    }

    function test_unfoldedEachNoteClosesAndCopies() {
        const window = makePopup();
        frame([row(1, "kitty", 0, "Claude Code", {
                body: "waiting for your input"
            }), row(2, "kitty", 1000, "Claude Code", {
                body: "needs your permission"
            })]);
        settle(window, ["kitty"]);
        const group = groupItem(window, "kitty");
        findChild(group, "unfold").click();
        verify(group.unfolded);
        tryVerify(() => named(group, "close").length === 2);
        named(group, "copy")[0].click();
        compare(Axon.callsTo("clipboard.set_text")[0].args.text, "needs your permission");
        named(group, "close")[0].click();
        tryVerify(() => Axon.callsTo("notify.dismiss").length === 1, 2000, "Close dismisses the note");
        compare(Axon.callsTo("notify.dismiss")[0].args.id, "2");
    }

    function test_theCopyButtonSaysCopied() {
        const window = makePopup();
        frame([row(1, "kitty", 0, "a", {
                body: "text"
            })]);
        settle(window, ["kitty"]);
        const group = groupItem(window, "kitty");
        group.toggleUnfolded();
        tryVerify(() => findChild(group, "copy") !== null);
        const copy = findChild(group, "copy");
        copy.click();
        Axon.callsTo("clipboard.set_text")[0].done({
            ok: true
        });
        compare(copy.text, "Copied");
        compare(copy.symbol, "inventory");
    }

    function test_aCriticalNewestIsAGlitchedPlate() {
        const window = makePopup();
        frame([row(1, "shell", 0, "Critically low battery", {
                urgency: "critical",
                body: "Please charge!"
            })]);
        settle(window, ["shell"]);
        const group = groupItem(window, "shell");
        compare(String(findChild(group, "plate").fill), String(Neon.redHi));
        verify(findChild(group, "criticalSummary").visible);
        verify(!findChild(group, "summary").visible);
        verify(!findChild(group, "brackets").visible);
        compare(findChild(group, "appLabel").text, "Critical · shell");
    }

    function test_bracketsAreCyanOnTheNewestAndLowOnTheRest() {
        const window = makePopup();
        frame([row(1, "older", 0, "a"), row(2, "newer", 1000, "b")]);
        settle(window, ["older", "newer"]);
        const newest = findChild(groupItem(window, "newer"), "brackets");
        const older = findChild(groupItem(window, "older"), "brackets");
        compare(String(newest.colour), String(Neon.cy));
        compare(String(older.colour), String(Neon.cyLo));
        verify(newest.strobe);
        tryCompare(newest, "opacity", 1, 2000);
    }

    function test_aMiddleClickDismissesTheWholeGroup() {
        const window = makePopup();
        frame([row(1, "steam", 0, "a"), row(2, "steam", 1000, "b")]);
        settle(window, ["steam"]);
        const group = groupItem(window, "steam");
        mouseClick(group, 40, 10, Qt.MiddleButton);
        verify(group.leaving, "the group collapses first");
        tryVerify(() => Axon.callsTo("notify.dismiss").length === 2, 2000, "then each of its notes is dismissed");
    }

    function test_thePointerHoldsTheGroupsTimers() {
        const window = makePopup();
        frame([row(1, "steam", 0, "a"), row(2, "steam", 1000, "b")]);
        settle(window, ["steam"]);
        const group = groupItem(window, "steam");
        mouseMove(group, 40, 10);
        tryVerify(() => Axon.callsTo("notify.hold_popups").length === 1);
        const hold = Axon.callsTo("notify.hold_popups")[0].args;
        compare(hold.held, true);
        compare(hold.ids.sort().join(), "1,2");
    }
}
