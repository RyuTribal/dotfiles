import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.lib.topics
import qs.themes.cyberpunk.shell
import "cyberpunk.js" as Cyberpunk

// The cyberpunk sidebar over FakeAxon with axon's goldens (tools/test/fixtures) and inline `notify` and
// `system` frames: the base sidebar's suite (surfaces/sidebar_right/tests/tst_sidebar_right.qml) run on
// the override, since it keeps every control's name and calls: it stays loaded, what each toggle and
// slider shows and sends, the mixer, the tabs, the header, and that loading sends nothing.
TestCase {
    id: tc
    name: "CyberpunkSidebar"
    visible: true
    when: windowShown
    width: 500
    height: 900

    Component {
        id: sidebarComponent
        SidebarRight {}
    }

    property double rev: 0
    readonly property var themeIcons: Quickshell.themeIcons

    function cleanup() {
        DesktopEntries.entries = {};
        Quickshell.themeIcons = tc.themeIcons;
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.replayLast = true;
        Axon.up = true;
        Axon.instance = "one";
        Quickshell.detached = [];
        Popups.close(Popups.current);
        for (const topic of ["audio", "bluetooth", "brightness", "hypr", "network", "nightlight", "power.idle", "power.mode"])
            serve(topic);
        send("notify", {
            server: {
                name: "org.freedesktop.Notifications",
                owned: true
            },
            dnd: false,
            count: 0,
            items: []
        });
        send("system", {
            os: {
                id: "arch",
                name: "Arch Linux",
                pretty_name: "Arch Linux",
                logo: "archlinux-logo"
            },
            user: "user",
            boot_at: 1792900000000
        });
        Axon.now = 1792900000000 + 3 * 3600 * 1000 + 5 * 60 * 1000;
        Axon.calls = [];
    }

    function serve(topic, data, envelope) {
        send(topic, data ?? Axon.fixture(topic), envelope);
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

    function sent() {
        return Axon.calls.map(call => call.method + " " + JSON.stringify(call.args));
    }

    function make() {
        const sidebar = createTemporaryObject(sidebarComponent, tc);
        Popups.open("sidebar_right");
        compare(sent(), ["notify.expire_popups {}"], "opening ends the popups");
        Axon.calls = [];
        return sidebar;
    }

    function child(sidebar, name) {
        const found = findChild(sidebar.contentItem, name);
        verify(found !== null, name);
        return found;
    }

    function changed(topic, change) {
        const data = Axon.fixture(topic);
        change(data);
        return data;
    }

    // Ivan's ruling 4: the content exists before the first open and outlives a close.
    function test_staysLoadedWhileClosed() {
        const sidebar = createTemporaryObject(sidebarComponent, tc);
        const toggles = findChild(sidebar.contentItem, "network");
        verify(toggles !== null, "made while closed");
        verify(!sidebar.visible);
        Popups.open("sidebar_right");
        verify(sidebar.visible);
        Popups.close("sidebar_right");
        verify(!sidebar.visible);
        verify(findChild(sidebar.contentItem, "network") === toggles, "kept after the close");
    }

    // Loading the sidebar with every topic and a password request sends nothing.
    function test_loadingSendsNothing() {
        serve("network", changed("network", data => data.wifi.secret_request = {
                id: "r7",
                ap_id: "ssid:48656d6d61",
                ssid: "Hemma",
                reason: "new",
                expires_at: 1792922580000
            }));
        createTemporaryObject(sidebarComponent, tc);
        wait(0);
        compare(Axon.calls.length, 0);
        compare(Quickshell.detached, []);
    }

    function test_togglesReflectAndChangeTheirState() {
        const sidebar = make();
        const network = child(sidebar, "network");
        compare(network.toggled, true);
        compare(network.icon, "signal_wifi_4_bar");
        network.activated();
        const bluetooth = child(sidebar, "bluetooth");
        compare(bluetooth.toggled, true);
        compare(bluetooth.icon, "bluetooth_connected");
        bluetooth.activated();
        const game = child(sidebar, "gameMode");
        compare(game.toggled, true);
        game.activated();
        compare(sent(), ['network.set_wifi {"on":false}', 'bluetooth.set_powered {"on":false}', 'hypr.set_game_mode {"on":false}']);
    }

    // The bluetooth toggle while bluetoothd is gone: off, the tooltip says so, and a click sends nothing.
    function test_toggleTooltipServiceNotRunning() {
        const sidebar = make();
        const bluetooth = child(sidebar, "bluetooth");
        compare(bluetooth.tip, "WH-1000XM4 | Right-click to configure");
        serve("bluetooth", null, {
            status: "stale",
            error: {
                code: "source_down",
                message: "org.bluez is not on the system bus",
                retry_at: null
            }
        });
        compare(bluetooth.tip, "Bluetooth service not running");
        compare(bluetooth.icon, "bluetooth_disabled");
        compare(bluetooth.toggled, false);
        bluetooth.activated();
        compare(Axon.calls.length, 0);
    }

    function test_waitingIsNotAvailable() {
        const sidebar = createTemporaryObject(sidebarComponent, tc);
        Axon.replayLast = false;
        const fresh = createTemporaryObject(sidebarComponent, tc);
        compare(findChild(fresh.contentItem, "nightLight").visible, false, "no frame yet");
        compare(findChild(sidebar.contentItem, "nightLight").visible, true);
    }

    function test_unconfiguredIsNotAvailable() {
        const sidebar = make();
        serve("nightlight", null, {
            status: "unconfigured",
            error: {
                code: "unconfigured",
                message: "no hyprsunset",
                details: {
                    reason: "not_present"
                }
            }
        });
        compare(child(sidebar, "nightLight").visible, false);
    }

    function test_staleStaysAvailable() {
        const sidebar = make();
        serve("nightlight", null, {
            status: "stale"
        });
        compare(child(sidebar, "nightLight").visible, true);
        compare(child(sidebar, "nightLight").toggled, false);
    }

    function test_toggleCalls() {
        const sidebar = make();
        child(sidebar, "nightLight").activated();
        compare(sent(), ['nightlight.toggle {}']);
    }

    function test_setAutomaticCalls() {
        const sidebar = make();
        compare(child(sidebar, "nightLight").icon, "night_sight_auto");
        child(sidebar, "nightLight").altActivated();
        compare(sent(), ['nightlight.set_automatic {"on":false}']);
    }

    // The mode goes lap, balanced, max, lap.
    function test_setModeCallsPowerSetMode() {
        const sidebar = make();
        const mode = child(sidebar, "powerMode");
        compare(mode.toggled, false);
        compare(mode.tip, "Power mode: balanced (22 W)");
        mode.activated();
        serve("power.mode", changed("power.mode", data => data.mode = "max"));
        compare(mode.toggled, true);
        mode.activated();
        compare(sent(), ['power.set_mode {"mode":"max"}', 'power.set_mode {"mode":"lap"}']);
    }

    function test_modeUnavailableWhileUnconfigured() {
        const sidebar = make();
        serve("power.mode", null, {
            status: "unconfigured"
        });
        compare(child(sidebar, "powerMode").visible, false);
    }

    function test_toggleInhibitSendsNegation() {
        const sidebar = make();
        const idle = child(sidebar, "idleInhibit");
        compare(idle.toggled, true);
        idle.activated();
        serve("power.idle", changed("power.idle", data => data.inhibit = false));
        idle.activated();
        compare(sent(), ['power.set_idle_inhibit {"inhibit":false}', 'power.set_idle_inhibit {"inhibit":true}']);
    }

    function test_idleUnavailableWhileUnconfigured() {
        const sidebar = make();
        serve("power.idle", null, {
            status: "unconfigured"
        });
        compare(child(sidebar, "idleInhibit").visible, false);
    }

    // A right click on network opens the Wi-Fi dialog after a scan; without Wi-Fi it starts the network
    // app and closes the sidebar. On Bluetooth it powers on and opens its dialog, which holds discovery.
    function test_altActionsOpenTheDialogs() {
        const sidebar = make();
        child(sidebar, "network").altActivated();
        compare(sent(), ['network.set_wifi {"on":true}', 'network.rescan {}']);
        tryVerify(() => findChild(sidebar.contentItem, "networks").visible, 1000);
        Axon.calls = [];
        Axon.attachments = [];
        // The offscreen test window takes no keyboard focus, so this runs what Esc runs; the harness presses
        // the real key.
        child(sidebar, "content").dismissDialog();
        tryVerify(() => !findChild(sidebar.contentItem, "networks").visible, 1000, "Esc closes the dialog first");
        compare(Popups.current, "sidebar_right");
        child(sidebar, "bluetooth").altActivated();
        compare(sent(), ['bluetooth.set_powered {"on":true}']);
        tryVerify(() => findChild(sidebar.contentItem, "devices").visible, 1000);
        compare(Axon.attachments, ["+bluetooth.discovery"]);
        Popups.close("sidebar_right");
        compare(Axon.attachments, ["+bluetooth.discovery", "-bluetooth.discovery"], "discovery ends with the sidebar");
        Popups.open("sidebar_right");
        tryVerify(() => !findChild(sidebar.contentItem, "devices").visible, 1000, "the dialog does not come back");
        serve("network", changed("network", data => {
            data.wifi.present = false;
            data.access_points = [];
        }));
        Axon.calls = [];
        child(sidebar, "network").altActivated();
        compare(sent(), ["notify.expire_popups {}"], "nothing for the network; the close ends the popups");
        compare(Quickshell.detached.map(argv => argv.slice(5)), [Array.from(Config.options.apps.network)]);
        compare(Popups.current, "");
    }

    function test_setVolumeLinearSendsPercent() {
        const sidebar = make();
        const slider = child(sidebar, "volumeSlider");
        compare(slider.axonValue, 0.5);
        slider.send(0.42);
        compare(sent(), ['audio.set_volume {"target":"sink","percent":42}']);
    }

    function test_muteCalls() {
        const sidebar = make();
        const mute = child(sidebar, "mute");
        compare(mute.symbol, "volume_up");
        mute.click();
        compare(sent(), ['audio.toggle_mute {"target":"sink"}']);
        serve("audio", changed("audio", data => data.sink.muted = true));
        compare(mute.symbol, "volume_off");
    }

    // The brightness of the focused output, clamped to 0..100.
    function test_setBrightnessSendsClampedPercent() {
        const sidebar = make();
        const slider = child(sidebar, "brightnessSlider");
        compare(slider.axonValue, 0.95);
        slider.send(1.2);
        slider.send(0.5);
        compare(sent(), ['brightness.set {"output":"eDP-1","percent":100}', 'brightness.set {"output":"eDP-1","percent":50}']);
        serve("hypr", changed("hypr", data => data.focused_monitor = "HDMI-A-1"));
        compare(child(sidebar, "brightness").visible, false, "no row for the focused output");
    }

    function test_setStreamVolume() {
        const sidebar = make();
        const streams = child(sidebar, "streams");
        tryVerify(() => streams.itemAtIndex(0) !== null);
        const row = streams.itemAtIndex(0);
        const sliders = [];
        const walk = item => {
            for (const kid of item.children) {
                if (kid.axonValue !== undefined)
                    sliders.push(kid);
                walk(kid);
            }
        };
        walk(row);
        compare(sliders.length, 1);
        compare(sliders[0].axonValue, 1);
        sliders[0].send(0.3);
        compare(sent(), ['audio.set_volume {"target":"stream","id":"4127","percent":30}']);
    }

    function streamRow(sidebar) {
        child(sidebar, "toMixer").click();
        const streams = child(sidebar, "streams");
        tryVerify(() => streams.visible);
        tryVerify(() => streams.itemAtIndex(0) !== null);
        return streams.itemAtIndex(0);
    }

    // ii's mixer row starts with the app's icon, found through the stream's desktop entry.
    function test_streamRowShowsTheAppIcon() {
        DesktopEntries.entries = {
            "brave-browser": {
                icon: "brave-desktop"
            }
        };
        Quickshell.themeIcons = tc.themeIcons.concat(["brave-desktop"]);
        const icon = findChild(streamRow(make()), "streamIcon");
        verify(icon !== null, "streamIcon");
        verify(icon.visible, "shown");
        compare(icon.source.toString(), "image://icon/brave-desktop?fallback=image-missing");
    }

    // ii's mixer row is its name over a slider, with nothing to click but the slider: no mute button.
    function test_streamRowHasNoMuteButton() {
        const row = streamRow(make());
        const controls = [];
        const walk = item => {
            for (const kid of item.children) {
                if (kid.clickKeys !== undefined)
                    controls.push(kid);
                walk(kid);
            }
        };
        walk(row);
        compare(controls, [], "no mute button");
    }

    function test_setDefault() {
        const sidebar = make();
        child(sidebar, "toMixer").click();
        child(sidebar, "input").clicked(Qt.LeftButton);
        const dialog = child(sidebar, "deviceDialog");
        tryVerify(() => dialog.visible, 1000);
        compare(dialog.title, "Select input device");
        const sources = Axon.fixture("audio").sources;
        const rows = [];
        const walk = item => {
            for (const kid of item.children) {
                if (kid.modelData?.description !== undefined && kid.active !== undefined)
                    rows.push(kid);
                walk(kid);
            }
        };
        walk(dialog);
        compare(rows.length, sources.length);
        rows[1].clicked(Qt.LeftButton);
        child(sidebar, "deviceOk").clicked(Qt.LeftButton);
        compare(sent(), [`audio.set_default {"kind":"source","id":"${sources[1].id}"}`]);
        tryVerify(() => !dialog.visible, 1000);
    }

    function test_mixerAppAndEmptyLine() {
        const sidebar = make();
        child(sidebar, "toMixer").click();
        compare(child(sidebar, "noStreams").visible, false);
        child(sidebar, "mixerApp").click();
        compare(Quickshell.detached.map(argv => argv.slice(5)), [["pavucontrol"]]);
        serve("audio", changed("audio", data => data.streams = []));
        compare(child(sidebar, "noStreams").visible, true);
    }

    // The chevron and PageDown move to the mixer; the tab goes back to the notifications on close.
    function test_tabs() {
        const sidebar = make();
        const stack = child(sidebar, "streams");
        child(sidebar, "toMixer").click();
        tryVerify(() => stack.visible);
        Popups.close("sidebar_right");
        Popups.open("sidebar_right");
        verify(!stack.visible, "back on the notifications");
        sidebar.requestActivate();
        tryCompare(sidebar, "active", true);
        keyClick(Qt.Key_PageDown);
        tryVerify(() => stack.visible);
        keyClick(Qt.Key_PageUp);
        tryVerify(() => !stack.visible);
    }

    function test_notificationsTab() {
        const sidebar = make();
        compare(child(sidebar, "empty").visible, true);
        compare(child(sidebar, "count").visible, false);
        send("notify", {
            server: {
                name: "org.freedesktop.Notifications",
                owned: true
            },
            dnd: true,
            count: 1,
            items: [
                {
                    id: "2701",
                    rev: 1,
                    app_name: "discord",
                    app_icon: "",
                    desktop_entry: "discord",
                    summary: "Anna",
                    body: "are you coming at 12?",
                    image: "",
                    urgency: "normal",
                    time: 1792922457000,
                    actions: [],
                    popup: false,
                    popup_at: null,
                    popup_until: null,
                    held: false,
                    transient: false
                }
            ]
        });
        compare(child(sidebar, "empty").visible, false);
        compare(child(sidebar, "count").text, "1");
        compare(child(sidebar, "dnd").toggled, true);
        child(sidebar, "dnd").clicked(Qt.LeftButton);
        child(sidebar, "clear").clicked(Qt.LeftButton);
        compare(sent(), ['notify.set_dnd {"on":false}', 'notify.dismiss_all {}']);
    }

    // Settings opens through Session and closes the sidebar; reload asks axon first; Session opens the
    // session screen.
    function test_header() {
        const sidebar = make();
        const buttons = ["reload", "settings", "sessionButton"].map(name => child(sidebar, name));
        compare(buttons.map(button => button.Accessible.name), ["Reload Hyprland and iris", "Settings", "Session"]);
        buttons[0].click();
        compare(sent(), ['hypr.reload {"token":"user"}']);
        Session.settingsOpen = false;
        buttons[1].click();
        compare(Session.settingsOpen, true);
        compare(Popups.current, "");
        Session.settingsOpen = false;
        Popups.open("sidebar_right");
        buttons[2].click();
        compare(Popups.current, "session_screen");
        Popups.close("session_screen");
    }

    // ii's header symbol for the distro family, tinted, from the shell's own files; Tux when os-release
    // names no known family.
    function test_headerDistroIcon() {
        const sidebar = make();
        const icon = child(sidebar, "distroIcon");
        verify(icon.visible);
        verify(icon.source.toString().endsWith("/data/distro/arch-symbolic.svg"), icon.source);
        send("system", {
            os: {},
            user: "user",
            boot_at: null
        });
        verify(icon.visible);
        verify(icon.source.toString().endsWith("/data/distro/linux-symbolic.svg"), icon.source);
    }
}
