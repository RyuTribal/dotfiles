import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The cyberpunk OSD over FakeAxon: when it shows is the base OSD's rule, so these cases carry the base
// suite's key rows (the later change wins, the timeout, the hover, the protection message of the run);
// the rest is what the readout draws in each state, and that it stays up for its close.
TestCase {
    id: tc
    name: "CyberpunkOsd"
    when: windowShown

    property double clock: 1792922458100

    Component {
        id: osdComponent
        Osd {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.up = true;
        Axon.instance = "one";
        Axon.now = 1792922460000;
        Axon.downSince = 0;
        tc.clock = 1792922458100;
    }

    function make() {
        const osd = createTemporaryObject(osdComponent, tc);
        osd.wallClock = () => tc.clock;
        Axon.serve("hypr");
        return osd;
    }

    function card(osd) {
        verify(osd.window !== null, "the OSD shows");
        return osd.window.card;
    }

    function figure(osd) {
        return findChild(card(osd), "figure").text;
    }

    function audio(overrides, envelope) {
        Axon.serve("audio", Object.assign({
            data: Object.assign(Axon.fixture("audio"), {
                osd_at: tc.clock
            }, overrides ?? {})
        }, envelope ?? {}));
    }

    function brightness(overrides) {
        Axon.serve("brightness", {
            data: {
                outputs: [Object.assign(Axon.fixture("brightness").outputs[0], {
                        osd_at: tc.clock
                    }, overrides ?? {})]
            }
        });
    }

    function muted() {
        return Object.assign(Axon.fixture("audio").sink, {
            muted: true
        });
    }

    function test_volumeIsARedMeterWithTheSinkAndTheFigure() {
        const osd = make();
        audio();
        compare(osd.showing, "volume");
        const shown = card(osd);
        compare(shown.kind, "volume");
        compare(figure(osd), "50");
        compare(shown.lit, 13);
        compare(findChild(shown, "kindLabel").text, "VOL");
        compare(findChild(shown, "deviceLabel").text, "Meteor Lake-P HD Audio Controller Speaker");
        compare(findChild(shown, "icon").name, "volume_up");
        verify(!findChild(shown, "strike").visible);
        compare(String(shown.fill), String(Neon.panel));
    }

    function test_mutedHollowsTheMeterAndStrikesTheFigure() {
        const osd = make();
        audio({
            sink: muted()
        });
        const shown = card(osd);
        compare(shown.kind, "muted");
        compare(findChild(shown, "deviceLabel").text, "MUTED");
        compare(findChild(shown, "icon").name, "volume_off");
        verify(findChild(shown, "strike").visible);
        compare(figure(osd), "50");
    }

    function test_brightnessNamesTheFocusedOutput() {
        const osd = make();
        brightness();
        compare(osd.showing, "brightness");
        const shown = card(osd);
        compare(shown.kind, "brightness");
        compare(findChild(shown, "kindLabel").text, "BRT");
        compare(findChild(shown, "deviceLabel").text, "eDP-1");
        compare(figure(osd), "95");
        compare(shown.lit, 24);
    }

    function test_aProtectionTriggerIsADangerPlateWithItsMessage() {
        const osd = make();
        audio({
            protection: {
                enabled: true,
                last_trigger: {
                    reason: "max_step",
                    at: tc.clock
                }
            }
        });
        const shown = card(osd);
        compare(shown.kind, "danger");
        compare(findChild(shown, "kindLabel").text, "VOL · PROTECTION");
        compare(findChild(shown, "message").text, "Illegal increment");
        verify(findChild(shown, "message").visible);
        compare(String(shown.fill), String(Neon.redHi));
        compare(String(findChild(shown, "figure").color), String(Neon.void0));
    }

    function test_noReadySinkShowsDashes() {
        const osd = make();
        audio({
            ready: false,
            sink: null
        }, {
            status: "starting"
        });
        compare(figure(osd), "--");
        compare(card(osd).lit, 0);
    }

    function test_aStaleVolumeDimsWithItsAge() {
        const osd = make();
        audio();
        audio({}, {
            status: "stale",
            observed_at: Axon.now - 120000,
            error: {
                code: "source_down",
                message: "pipewire is gone"
            }
        });
        const shown = card(osd);
        verify(shown.stale);
        compare(findChild(shown, "ageLabel").text, "· 2 min");
        compare(figure(osd), "50");
    }

    function test_aFailedEngineShowsTheErrorGlyph() {
        const osd = make();
        audio();
        Axon.serve("audio", {
            status: "failed",
            data: null,
            error: {
                code: "engine_failed",
                message: "panicked"
            }
        });
        const glyph = findChild(card(osd), "statusGlyph");
        verify(glyph.visible);
        compare(glyph.name, "error");
    }

    function test_theLaterChangeWins() {
        const osd = make();
        audio();
        brightness({
            osd_at: tc.clock + 10
        });
        compare(osd.showing, "brightness");
        compare(card(osd).kind, "brightness");
        audio({
            osd_at: tc.clock + 20
        });
        compare(card(osd).kind, "volume");
    }

    // The pointer entering the readout hides it; the window stays for the close, then goes.
    function test_thePointerHidesItAfterItsClose() {
        const osd = make();
        audio();
        card(osd).entered();
        compare(osd.showing, "");
        verify(osd.window !== null, "the readout plays its close");
        compare(card(osd).up, false);
        tryCompare(osd, "window", null, 1000);
    }

    function test_theTimeoutEndsIt() {
        const osd = make();
        audio();
        tc.clock += 1000;
        osd.volumeOsd._arm();
        compare(osd.showing, "");
        tryCompare(osd, "window", null, 1000);
    }

    function test_itRestsInTheBottomRightCorner() {
        const osd = make();
        audio();
        const window = osd.window;
        compare(window.slot, "osd");
        compare(window.margins.right, 28);
        compare(window.margins.bottom + window.height - card(osd).height, 28);
        tryCompare(card(osd), "y", 0, 1000);
        tryCompare(card(osd), "opacity", 1, 1000);
    }
}
