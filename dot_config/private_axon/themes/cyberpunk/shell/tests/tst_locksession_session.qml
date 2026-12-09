import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The cyberpunk session screen against FakeAxon and power.session's golden: the base screen's choices,
// methods, warnings and closing rules through the base SessionChoices, drawn as the Session board's
// tiles, with the selection spelled out and the windows a choice closes counted from the hypr topic.
TestCase {
    id: tc
    name: "CyberpunkSession"
    when: windowShown

    readonly property var names: ["lock", "sleep", "logout", "taskManager", "hibernate", "shutdown", "reboot", "firmware"]

    Component {
        id: screenComponent
        SessionScreen {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Popups.close(Popups.current);
        Session.locked = false;
        Axon.up = true;
        Axon.calls = [];
        Axon.attachments = [];
        Quickshell.detached = [];
    }

    function opened() {
        const screen = createTemporaryObject(screenComponent, tc);
        Popups.open("session_screen");
        screen.requestActivate();
        tryCompare(screen, "active", true);
        return screen;
    }

    function find(item, name) {
        if (!item.visible)
            return null;
        if (item.objectName === name)
            return item;
        for (const child of item.children) {
            const found = find(child, name);
            if (found)
                return found;
        }
        return null;
    }

    function tile(screen, name) {
        const found = find(screen.contentItem, name);
        tryVerify(() => found.width > 0);
        waitForItemPolished(found.parent);
        return found;
    }

    function everythingAvailable() {
        Axon.serve("power.session", {
            data: {
                can_suspend: "yes",
                can_hibernate: "yes",
                can_reboot_firmware: "yes"
            }
        });
    }

    function busyReply(reply) {
        const calls = Axon.callsTo("power.session_busy");
        calls[calls.length - 1].done(reply);
    }

    function test_closedItIsHiddenAndSubscribesToNothing() {
        const screen = createTemporaryObject(screenComponent, tc);
        compare(screen.visible, false);
        compare(Axon.attachments, []);
        compare(Axon.calls, []);
    }

    function test_itCoversTheScreenOnTheOverlayWithTheKeyboard() {
        const screen = opened();
        compare(screen.slot, "session_screen");
        compare(screen.layer, WlrLayer.Overlay);
        compare(screen.keyboardFocus, WlrKeyboardFocus.Exclusive);
        verify(screen.anchors.top && screen.anchors.bottom && screen.anchors.left && screen.anchors.right);
        compare(Axon.attachments.slice().sort(), ["+hypr", "+power.session", "+system"]);
        compare(Axon.callsTo("power.session_busy").length, 1);
    }

    function test_theTilesAreTheBaseChoicesInOrder() {
        const screen = opened();
        names.forEach((name, index) => {
            const found = tile(screen, name);
            compare(found.number, index + 1, name);
            compare(find(found, "number").text, `0${index + 1}`);
        });
        compare(find(tile(screen, "shutdown"), "title").text, "Shutdown");
    }

    function test_eachChoiceSendsTheBaseMethodAndCloses() {
        const cases = [["lock", "power.lock"], ["sleep", "power.suspend"], ["logout", "power.logout"], ["hibernate", "power.hibernate"], ["shutdown", "power.poweroff"], ["reboot", "power.reboot"], ["firmware", "power.reboot_firmware"]];
        for (const [name, method] of cases) {
            Axon.calls = [];
            const screen = opened();
            everythingAvailable();
            mouseMove(tile(screen, name));
            tryCompare(find(screen.contentItem, "sendsText"), "text", method, 1000, `${name} names the method it sends`);
            mouseClick(tile(screen, name));
            compare(Axon.calls.filter(call => call.method !== "power.session_busy").map(call => [call.method, call.args]), [[method,
                    {}
                ]], name);
            compare(Popups.current, "", `${name} closes the screen`);
        }
    }

    function test_theTaskManagerStartsFromTheConfig() {
        const screen = opened();
        mouseClick(tile(screen, "taskManager"));
        compare(Quickshell.detached, [["systemd-run", "--user", "--scope", "--collect", "--"].concat(Config.options.apps.taskManager)]);
        compare(Popups.current, "");
    }

    function test_anUnavailableHibernateSaysWhyAndStays() {
        const screen = opened();
        Axon.serve("power.session"); // the golden: can_hibernate "na"
        const hibernate = tile(screen, "hibernate");
        compare(hibernate.available, false);
        compare(find(hibernate, "consequence").text, "UNAVAILABLE");
        mouseMove(hibernate);
        tryCompare(find(screen.contentItem, "subtitle"), "text", "Hibernate is not available on this system");
        mouseClick(hibernate);
        compare(Axon.callsTo("power.hibernate").length, 0);
        compare(Popups.current, "session_screen");
        Axon.serve("power.session", {
            data: {
                can_suspend: "yes",
                can_hibernate: "challenge",
                can_reboot_firmware: "no"
            }
        });
        compare(find(hibernate, "consequence").text, "KEEPS SESSION");
        mouseClick(hibernate);
        compare(Axon.callsTo("power.hibernate").length, 1);
    }

    function test_axonDownTakesNoPowerChoice() {
        const screen = opened();
        everythingAvailable();
        Axon.up = false;
        for (const name of names.filter(name => name !== "taskManager")) {
            compare(find(tile(screen, name), "consequence").text, "AXON OFFLINE", name);
            mouseClick(tile(screen, name));
        }
        compare(Axon.calls.filter(call => call.method !== "power.session_busy"), []);
        compare(Popups.current, "session_screen");
        mouseClick(tile(screen, "taskManager"));
        compare(Quickshell.detached.length, 1);
    }

    function test_theWindowsAChoiceClosesAreCounted() {
        const screen = opened();
        everythingAvailable();
        compare(find(tile(screen, "shutdown"), "consequence").text, "CLOSES ALL WINDOWS");
        Axon.serve("hypr");
        const windows = Axon.fixture("hypr").windows.length;
        verify(windows > 1);
        for (const name of ["logout", "shutdown", "reboot", "firmware"])
            compare(find(tile(screen, name), "consequence").text, `CLOSES ${windows} WINDOWS`, name);
        compare(find(tile(screen, "lock"), "consequence").text, "KEEPS SESSION");
        tile(screen, "shutdown").forceActiveFocus();
        compare(find(screen.contentItem, "subtitle").text, `Closes all ${windows} windows, then powers off. Unsaved work in them is lost.`);
        compare(find(screen.contentItem, "sendsText").text, "power.poweroff");
    }

    function test_userAndHostFromTheSystemTopic() {
        const screen = opened();
        compare(find(screen.contentItem, "who"), null);
        Axon.send({
            t: "snapshot",
            topic: "system",
            rev: 1,
            status: "ok",
            source: "live",
            observed_at: 0,
            data: {
                user: "ryutribal",
                hostname: "erichthonius"
            }
        });
        compare(find(screen.contentItem, "userHost").text, "ryutribal@erichthonius");
    }

    function test_theBusyReplyShowsItsWarnings() {
        const screen = opened();
        compare(find(screen.contentItem, "packageManagerWarning"), null);
        busyReply({
            ok: true,
            result: {
                package_managers: ["pacman"],
                downloads: true
            }
        });
        compare(find(find(screen.contentItem, "packageManagerWarning"), "warningTitle").text, "Package manager running");
        verify(find(screen.contentItem, "downloadWarning"));
        Popups.close("session_screen");
        Popups.open("session_screen");
        busyReply({
            ok: false,
            error: {
                code: "disconnected",
                message: "axon is not connected"
            }
        });
        compare(find(screen.contentItem, "packageManagerWarning"), null);
        compare(find(screen.contentItem, "downloadWarning"), null);
    }

    function test_arrowKeysMoveWithinTheGridAndEnterSelects() {
        const screen = opened();
        tryVerify(() => tile(screen, "lock").activeFocus);
        compare(find(screen.contentItem, "selectedName").text, "Lock");
        keyClick(Qt.Key_Left);
        verify(tile(screen, "lock").activeFocus, "no wrap at the left edge");
        keyClick(Qt.Key_Up);
        verify(tile(screen, "lock").activeFocus, "no wrap at the top edge");
        keyClick(Qt.Key_Right);
        verify(tile(screen, "sleep").activeFocus);
        compare(find(screen.contentItem, "selectedName").text, "Sleep");
        keyClick(Qt.Key_Down);
        verify(tile(screen, "shutdown").activeFocus);
        keyClick(Qt.Key_Down);
        verify(tile(screen, "shutdown").activeFocus, "no wrap at the bottom edge");
        keyClick(Qt.Key_Return);
        compare(Axon.callsTo("power.poweroff").length, 1);
        compare(Popups.current, "");
    }

    function test_itClosesWhenTheSessionLocks() {
        opened();
        Session.locked = true;
        compare(Popups.current, "");
    }

    function test_escCloses() {
        opened();
        keyClick(Qt.Key_Escape);
        compare(Popups.current, "");
    }

    function test_aClickAnywhereCloses() {
        const screen = opened();
        screen.width = 1200;
        screen.height = 900;
        tryCompare(screen.contentItem, "width", 1200);
        mouseClick(screen.contentItem, 5, 5);
        compare(Popups.current, "");
    }
}
