import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// What the cyberpunk sidebar shows beyond the base sidebar's suite (tst_sidebar.qml): the line under each
// quick toggle and its look, the slider labels and figures, the tab notes, the header's host and uptime,
// the folded and unfolded notification groups with the critical plate, the dialogs' scan lines and row
// words, and the dimming while axon is down.
TestCase {
    id: tc
    name: "CyberpunkSidebarLook"
    visible: true
    when: windowShown
    width: 500
    height: 1150

    Component {
        id: sidebarComponent
        // The size a screen gives it: the test window has no screen edges to anchor to.
        SidebarRight {
            implicitHeight: 1150
        }
    }

    property double rev: 0
    readonly property double bootAt: 1792900000000

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.replayLast = true;
        Axon.up = true;
        Axon.instance = "one";
        Popups.close(Popups.current);
        for (const topic of ["audio", "bluetooth", "brightness", "hypr", "network", "nightlight", "power.idle", "power.mode"])
            send(topic, Axon.fixture(topic));
        notify([]);
        send("system", {
            hostname: "erichthonius",
            os: {
                id: "arch"
            },
            user: "user",
            boot_at: tc.bootAt
        });
        Axon.now = tc.bootAt + (4 * 60 + 8) * 60000;
        Axon.calls = [];
    }

    function send(topic, data, envelope) {
        tc.rev += 1;
        Axon.send(Object.assign({
            t: "snapshot",
            topic: topic,
            rev: tc.rev,
            status: "ok",
            source: "live",
            observed_at: Axon.now,
            error: null,
            ops: [],
            data: data
        }, envelope ?? {}));
    }

    function item(id, app, summary, body, urgency, time) {
        return {
            id: id,
            rev: tc.rev + 1,
            app_name: app,
            app_icon: "",
            desktop_entry: app,
            summary: summary,
            body: body,
            image: "",
            urgency: urgency ?? "normal",
            time: time ?? Axon.now - 60000,
            actions: [],
            popup: false,
            popup_at: null,
            popup_until: null,
            held: false,
            transient: false
        };
    }

    function notify(items) {
        send("notify", {
            server: {
                name: "org.freedesktop.Notifications",
                owned: true
            },
            dnd: false,
            count: items.length,
            items: items
        });
    }

    function sent() {
        return Axon.calls.map(call => call.method + " " + JSON.stringify(call.args));
    }

    function make() {
        const sidebar = createTemporaryObject(sidebarComponent, tc);
        Popups.open("sidebar_right");
        Axon.calls = [];
        return sidebar;
    }

    function child(parent, name) {
        const found = findChild(parent.contentItem ?? parent, name);
        verify(found !== null, name);
        return found;
    }

    function all(parent, name) {
        const found = [];
        const walk = item => {
            for (const kid of item.children) {
                if (kid.objectName === name && kid.visible)
                    found.push(kid);
                walk(kid);
            }
        };
        walk(parent.contentItem ?? parent);
        return found;
    }

    function test_tileLinesAndLooks() {
        const sidebar = make();
        const network = child(sidebar, "network");
        compare(network.status, "Hemma_5G");
        compare(network.statusTone, "cy");
        compare(network.look, "on");
        compare(child(sidebar, "bluetooth").status, "WH-1000XM4");
        const night = child(sidebar, "nightLight");
        compare(night.status, "AUTO 19:00");
        compare(night.look, "auto", "the schedule runs it and it is not on");
        const mode = child(sidebar, "powerMode");
        compare(mode.status, "BAL 22W");
        compare(mode.step, 1);
        compare(child(sidebar, "gameMode").status, "ON");
        compare(child(sidebar, "idleInhibit").status, "ON");
        const data = Axon.fixture("hypr");
        data.game_mode = false;
        send("hypr", data);
        compare(child(sidebar, "gameMode").status, "OFF");
        compare(child(sidebar, "gameMode").look, "off");
    }

    function test_sliderLabelsAndFigures() {
        const sidebar = make();
        compare(child(sidebar, "volumeLabel").text, "VOL · Speaker");
        tryCompare(child(child(sidebar, "volumeValue"), "figure"), "text", "50");
        verify(!child(sidebar, "volumeSlider").dim);
        const audio = Axon.fixture("audio");
        audio.sink.muted = true;
        send("audio", audio);
        verify(child(sidebar, "volumeSlider").dim, "a muted sink unlights the cells");
        compare(child(sidebar, "mute").toggled, true);
    }

    function test_tabNotes() {
        const sidebar = make();
        const notes = all(sidebar, "tabNote").map(note => note.text);
        compare(notes, ["T1 · 0 items", "T2 · 1 streams"]);
        notify([item("1", "discord", "Anna", "hi")]);
        compare(all(sidebar, "tabNote")[0].text, "T1 · 1 items");
    }

    function test_headerHostAndUptime() {
        const sidebar = make();
        compare(child(sidebar, "hostLabel").text, "erichthonius · UPTIME");
        compare(child(sidebar, "uptime").text, "4h 08m");
        send("system", {
            os: {},
            boot_at: null
        });
        compare(child(sidebar, "hostLabel").text, "UPTIME");
        compare(child(sidebar, "uptime").text, "--");
    }

    // Folded a group shows its newest two, the older quieter; a critical one is the danger plate.
    // Unfolded every notification is a card whose Close dismisses it.
    function test_groupsFoldAndUnfold() {
        const sidebar = make();
        notify([item("3", "shell", "Low battery", "Consider plugging in your device", "critical", Axon.now - 1000), item("2", "steam", "Download complete", "Cyberpunk 2077 is ready to play", "normal", Axon.now - 2000), item("1", "steam", "Update queued", "Counter-Strike 2", "normal", Axon.now - 3000)]);
        const list = child(sidebar, "notificationList");
        tryVerify(() => list.count === 2 && list.itemAtIndex(1) !== null);
        const shell = list.itemAtIndex(0);
        compare(all(shell, "criticalPlate").length, 1);
        compare(child(shell, "app").text, "shell");
        const steam = list.itemAtIndex(1);
        const lines = all(steam, "foldedLine");
        compare(lines.length, 2);
        compare(child(lines[0], "foldedSummary").text, "Download complete");
        compare(String(child(lines[1], "foldedSummary").color), String(Neon.ink3), "the older line is quieter");
        child(steam, "unfold").click();
        tryVerify(() => all(steam, "close").length === 2);
        compare(all(steam, "foldedLine").length, 0);
        all(steam, "close")[0].click();
        tryVerify(() => sent().includes('notify.dismiss {"id":"2"}'), 1000);
    }

    // A middle click dismisses the whole group once it has slid out.
    function test_middleClickDismissesTheGroup() {
        const sidebar = make();
        notify([item("2", "steam", "a", "b"), item("1", "steam", "c", "d")]);
        const list = child(sidebar, "notificationList");
        tryVerify(() => list.itemAtIndex(0) !== null);
        mouseClick(list.itemAtIndex(0), 200, 20, Qt.MiddleButton);
        tryVerify(() => sent().length === 2, 1000);
        compare(sent().sort(), ['notify.dismiss {"id":"1"}', 'notify.dismiss {"id":"2"}']);
    }

    function test_wifiDialogWords() {
        const sidebar = make();
        child(sidebar, "network").altActivated();
        const list = child(sidebar, "networks");
        tryVerify(() => list.count === 3 && list.itemAtIndex(2) !== null);
        compare(child(sidebar, "scanLine").text, "3 FOUND");
        compare(child(list.itemAtIndex(0), "word").text, "CONNECTED");
        compare(child(list.itemAtIndex(2), "word").text, "OPEN");
        compare(child(list.itemAtIndex(1), "word").visible, false, "the lock says it");
        const data = Axon.fixture("network");
        data.wifi.scanning = true;
        send("network", data);
        compare(child(sidebar, "scanLine").text, "SCANNING · 3 FOUND");
        verify(child(sidebar, "scanning").visible);
    }

    function test_bluetoothDialogScanLine() {
        const sidebar = make();
        child(sidebar, "bluetooth").altActivated();
        const lines = () => all(sidebar, "scanLine").map(line => line.text);
        tryCompare(child(sidebar, "devices"), "visible", true);
        verify(lines().includes("2 FOUND"), lines());
        send("bluetooth", null, {
            status: "stale",
            error: {
                code: "source_down",
                message: "org.bluez is not on the system bus",
                retry_at: null
            }
        });
        verify(lines().includes("BLUETOOTHD DOWN"), lines());
    }

    // A stream whose app the icon theme lacks shows the sound glyph, not the missing-image icon.
    function test_streamWithoutIconShowsTheGlyph() {
        const sidebar = make();
        child(sidebar, "content").tab = 1;
        const list = child(sidebar, "streams");
        tryVerify(() => list.itemAtIndex(0) !== null);
        compare(child(list.itemAtIndex(0), "streamIcon").visible, false);
        compare(child(list.itemAtIndex(0), "streamGlyph").visible, true);
    }

    // While axon is down every control that needs it fades and takes no click.
    function test_axonDownFadesTheControls() {
        const sidebar = make();
        const tile = child(child(sidebar, "network"), "tileButton");
        compare(tile.opacity, 1);
        Axon.up = false;
        compare(tile.opacity, 0.4);
        compare(child(sidebar, "volumeSlider").enabled, false);
        compare(child(sidebar, "clear").usable, false);
        mouseClick(tile);
        compare(Axon.calls.length, 0);
        Axon.up = true;
        compare(tile.opacity, 1);
    }
}
