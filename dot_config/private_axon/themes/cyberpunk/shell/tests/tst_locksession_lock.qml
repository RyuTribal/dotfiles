import QtQuick
import QtTest
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.surfaces.lock as Base
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The cyberpunk lock against iris's fakes: it is the base Lock, so a request, PAM and the compositor's
// word run through the base lock's code, and its surface draws the Lock board's clock and access
// terminal. WlSessionLock locks nothing and the test confirms it, PamContext asks no stack.
TestCase {
    id: tc
    name: "CyberpunkLock"
    when: windowShown

    Component {
        id: lockComponent
        Lock {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Session.lockRequested = false;
        Session.locked = false;
        Axon.up = true;
        Axon.calls = [];
        Axon.attachments = [];
        Hyprland.monitors.values = [];
        Hyprland.refreshes = 0;
        ProcessProbe.started = [];
        Quickshell.detached = [];
    }

    // Answers the lock's `pidof hyprlock`: nothing runs.
    function noHyprlock() {
        const check = ProcessProbe.started.find(process => Array.from(process.command).join(" ") === "pidof hyprlock");
        ProcessProbe.started = [];
        check.stdout.text = "";
        check.stdout.streamFinished();
    }

    function sessionLock() {
        return WlSessionLockProbe.locks[WlSessionLockProbe.locks.length - 1];
    }

    function pam() {
        return PamProbe.contexts[PamProbe.contexts.length - 1];
    }

    function locked() {
        const lock = createTemporaryObject(lockComponent, tc);
        Session.lockRequested = true;
        noHyprlock();
        sessionLock().confirm();
        tryCompare(Session, "locked", true);
        const window = sessionLock().made;
        window.requestActivate();
        tryCompare(window, "active", true);
        return lock;
    }

    function find(item, name) {
        if (item.objectName === name && item.visible)
            return item;
        for (const child of item.children ?? []) {
            const found = find(child, name);
            if (found)
                return found;
        }
        return null;
    }

    function item(name) {
        return find(sessionLock().made.contentItem, name);
    }

    function value(name) {
        return find(item(name), "value").text;
    }

    // The tray golden names icon files that exist only on the machine it was recorded on.
    function serveAll() {
        ignoreWarning(/Cannot open: file:.*\/tray\/icons\//);
        Axon.serve("input");
        Axon.serve("tray");
        Axon.serve("power.battery");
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
    }

    function typed(text) {
        for (const letter of text)
            keyClick(letter);
    }

    function test_itIsTheBaseLock() {
        const lock = createTemporaryObject(lockComponent, tc);
        verify(lock instanceof Base.Lock);
        compare(pam().config, "login");
        compare(pam().configDirectory, "/etc/pam.d");
        Session.lockRequested = true;
        noHyprlock();
        compare(sessionLock().locked, true, "a request locks through the base lock's hyprlock check");
        compare(Session.locked, false, "locked follows the compositor, not the request");
        sessionLock().confirm();
        compare(Session.locked, true);
    }

    function test_theSurfaceIsOpaqueWithTheWallpaperAndItsOwnClock() {
        locked();
        const window = sessionLock().made;
        compare(window.color.a, 1, "no window shows through the lock");
        compare(window.color, Neon.void0);
        verify(item("backdrop"), "the wallpaper");
        compare(item("lockedLine"), null, "the wallpaper's clock is off");
        compare(item("lockTime").text, Qt.locale().toString(window.backdrop.minute, Config.options.time.format));
        compare(item("lockDate").text, Qt.locale().toString(window.backdrop.minute, "ddd · dd.MM"));
        verify(item("terminal"));
        verify(item("accessTerminal"));
        compare(item("accessDenied"), null);
    }

    function test_userHostLayoutTrayAndBatteryShowFromTheirTopics() {
        locked();
        compare(item("user"), null);
        compare(item("host"), null);
        compare(item("layout"), null);
        compare(item("battery"), null);
        compare(item("fcitx"), null);
        serveAll();
        compare(value("user"), "ryutribal");
        compare(value("host"), "erichthonius");
        compare(value("layout"), "us");
        verify(item("fcitx"), "the Fcitx tray item");
        compare(item("batteryPercent").text, "87");
        compare(item("batteryLabel").text, "PWR · 6:42 LEFT");
        compare(item("batteryGlyph").text, "battery_android_full");
        compare(item("figurePlate"), null, "87 % discharging is not low");
        const input = Axon.fixture("input");
        input.current = "keyboard-se";
        Axon.serve("input", {
            data: input
        });
        compare(value("layout"), "se");
    }

    function test_aLowBatteryIsADangerPlateAndChargingIsCyan() {
        locked();
        const battery = Axon.fixture("power.battery");
        battery.is_low = true;
        Axon.serve("power.battery", {
            data: battery
        });
        verify(item("figurePlate"), "low and discharging: the plate");
        Axon.serve("power.battery", {
            data: Object.assign({}, battery, {
                state: "charging",
                time_to_full_s: 1800
            })
        });
        compare(item("figurePlate"), null);
        compare(item("batteryGlyph").text, "bolt");
        compare(item("batteryGlyph").color, Neon.cy);
        compare(item("batteryLabel").text, "PWR · 0:30 TO FULL");
    }

    function test_noBatteryHidesTheCell() {
        locked();
        Axon.serve("power.battery", {
            status: "unconfigured",
            error: {
                code: "unconfigured",
                message: "no battery",
                details: {
                    reason: "not_present"
                }
            }
        });
        compare(item("battery"), null);
    }

    function test_typingDrawsASquarePerCharacter() {
        const lock = locked();
        verify(item("password").activeFocus, "the field has the keyboard at once");
        compare(item("placeholder").text, "Enter password");
        typed("sixchr");
        compare(lock.currentText, "sixchr");
        compare(item("mask").children.length - 3, 6, "six squares besides the repeater, caret and placeholder");
        compare(item("placeholder"), null);
        verify(item("escHint"));
    }

    function test_aWrongPasswordDeniesAccessAndClears() {
        const lock = locked();
        typed("wr");
        keyClick(Qt.Key_Return);
        compare(pam().starts, 1);
        compare(item("password").enabled, false);
        pam().ask();
        compare(pam().responses, ["wr"]);
        pam().finish(PamResult.Failed);
        compare(sessionLock().locked, true);
        compare(lock.currentText, "");
        verify(item("accessDenied"), "the access-denied plate");
        verify(item("glitchSlice"), "its glitch band");
        compare(item("accessTerminal"), null);
        compare(item("placeholder").text, "Incorrect password");
        compare(item("placeholder").color, Neon.redHi);
        item("password").forceActiveFocus();
        keyClick(Qt.Key_A);
        compare(item("accessDenied"), null, "typing again ends the denied state");
        verify(item("accessTerminal"));
    }

    function test_successReleasesTheLock() {
        const lock = locked();
        typed("right");
        mouseClick(item("confirm"));
        compare(pam().starts, 1);
        pam().ask();
        compare(pam().responses, ["right"]);
        pam().finish(PamResult.Success);
        compare(sessionLock().locked, false);
        compare(Session.locked, false);
    }

    function test_escClearsTheField() {
        const lock = locked();
        typed("q");
        keyClick(Qt.Key_Escape);
        compare(lock.currentText, "");
        compare(sessionLock().locked, true);
    }

    function test_lockFocusGivesTheFieldTheKeyboard() {
        locked();
        item("sleep").forceActiveFocus();
        verify(!item("password").activeFocus);
        Session.lockFocus();
        verify(item("password").activeFocus);
    }

    function test_theFcitxItemActivates() {
        locked();
        serveAll();
        const fcitx = item("fcitx");
        // The head's rows place the item once polished, after it appears.
        waitForItemPolished(fcitx.parent);
        waitForItemPolished(fcitx.parent.parent);
        mouseClick(fcitx);
        compare(Axon.callsTo("tray.activate")[0].args, {
            item: ":1.38/StatusNotifierItem"
        });
    }

    function test_sleepAndPowerCallTheirMethods() {
        locked();
        tryVerify(() => item("power").width > 0);
        mouseClick(item("sleep"));
        mouseClick(item("power"));
        compare(Axon.calls.map(call => call.method).filter(method => method !== "theme.clock_spot"), ["power.suspend", "power.poweroff"]);
    }

    function test_sleepAndPowerTakeNoClickWhileAxonIsDown() {
        locked();
        Axon.up = false;
        tryVerify(() => item("power").width > 0);
        compare(item("power").opacity, 0.4);
        mouseClick(item("sleep"));
        mouseClick(item("power"));
        compare(Axon.calls.filter(call => call.method !== "theme.clock_spot"), []);
    }
}
