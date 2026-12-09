import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.config
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.rail
import "cyberpunk.js" as Cyberpunk

// The rail's readouts on axon's goldens: what each shows, when it turns into a danger plate, dims as
// stale or collapses, and the calls its clicks make.
TestCase {
    id: tc
    name: "CyberpunkRail"
    visible: true
    when: windowShown
    width: 800
    height: 600

    // The goldens' own clock: the claude windows were observed at this instant.
    readonly property double fixtureNow: 1792922441000

    Component {
        id: powerComponent
        Power {}
    }

    Component {
        id: memoryComponent
        Memory {}
    }

    Component {
        id: loadComponent
        Load {}
    }

    Component {
        id: claudeComponent
        Claude {}
    }

    Component {
        id: objectiveComponent
        Objective {}
    }

    Component {
        id: inboxComponent
        Inbox {}
    }

    Component {
        id: compassComponent
        Compass {
            monitorName: "eDP-1"
            width: 500
        }
    }

    Component {
        id: audioComponent
        Audio {}
    }

    Component {
        id: linkDownComponent
        LinkDown {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Axon.calls = [];
        Axon.now = fixtureNow;
        Axon.up = true;
        Axon.downShown = false;
    }

    function serveWith(topic, changes) {
        Axon.serve(topic, {
            data: Object.assign(Axon.fixture(topic), changes)
        });
    }

    function test_powerShowsTheChargeAndTheTimeLeft() {
        const power = createTemporaryObject(powerComponent, tc);
        Axon.serve("power.battery");
        compare(findChild(power, "powerLabel").text, "PWR · 6:42 LEFT");
        compare(findChild(power, "powerPercent").text, "87");
        verify(!findChild(power, "dangerPlate").visible);
        verify(!findChild(power, "powerBolt").visible);
    }

    function test_aLowBatteryIsADangerPlateUntilItCharges() {
        const power = createTemporaryObject(powerComponent, tc);
        serveWith("power.battery", {
            percent: 6,
            is_low: true
        });
        verify(power.danger);
        verify(findChild(power, "dangerPlate").visible);
        compare(String(findChild(power, "powerLabel").color), String(Neon.void0));
        serveWith("power.battery", {
            percent: 6,
            is_low: true,
            state: "charging",
            on_ac: true,
            time_to_full_s: 3000
        });
        verify(!power.danger);
        compare(findChild(power, "powerLabel").text, "PWR · 0:50 TO FULL");
        verify(findChild(power, "powerBolt").visible);
    }

    function test_memoryAtItsThresholdIsADangerPlate() {
        const memory = createTemporaryObject(memoryComponent, tc);
        Axon.serve("resources");
        compare(findChild(memory, "memoryLabel").text, "MEM · 6.1G");
        verify(!memory.danger);
        const data = Axon.fixture("resources");
        data.memory.used_pct = Config.options.bar.resources.memoryWarningThreshold;
        Axon.serve("resources", {
            data
        });
        verify(memory.danger);
    }

    function test_aCpuAt80DegreesStandsOnAPlate() {
        const load = createTemporaryObject(loadComponent, tc);
        const data = Axon.fixture("resources");
        data.cpu.temp_c = 79;
        Axon.serve("resources", {
            data
        });
        const temperature = findChild(load, "temperatureStat");
        const figure = findChild(temperature, "statFigure");
        compare(figure.text, "79°");
        verify(!figure.hot);
        const hot = Axon.fixture("resources");
        hot.cpu.temp_c = 80;
        Axon.serve("resources", {
            data: hot
        });
        verify(figure.hot);
        verify(findChild(figure, "figurePlate").visible);
        verify(!findChild(findChild(load, "cpuStat"), "statFigure").hot);
    }

    function test_eachLoadFigureIsItsOwnHoverTargetEvenOnAPlate() {
        const load = createTemporaryObject(loadComponent, tc);
        const data = Axon.fixture("resources");
        data.cpu.usage_pct = 99;
        Axon.serve("resources", {
            data
        });
        const cpu = findChild(load, "cpuStat");
        const temperature = findChild(load, "temperatureStat");
        verify(findChild(cpu, "statFigure").hot);
        verify(!findChild(cpu, "hoverBrackets").shown);
        mouseMove(cpu);
        verify(findChild(cpu, "hoverBrackets").shown);
        verify(!findChild(temperature, "hoverBrackets").shown);
    }

    function test_claudeShowsTheFiveHourWindowAndItsReset() {
        const claude = createTemporaryObject(claudeComponent, tc);
        Axon.serve("claude");
        compare(findChild(claude, "claudeValue").text, "42%");
        compare(findChild(claude, "claudeLabel").text, "CLAUDE · 5H · RST 2:13");
        compare(findChild(findChild(claude, "claudeMeter"), "meterFill").width, findChild(claude, "claudeMeter").width * 0.42);
        verify(!claude.danger);
    }

    function test_claudeFrom90PercentIsADangerPlateUnlessStale() {
        const claude = createTemporaryObject(claudeComponent, tc);
        const data = Axon.fixture("claude");
        data.windows.five_hour.used_pct = 90;
        Axon.serve("claude", {
            data
        });
        verify(claude.danger);
        Axon.serve("claude", {
            data,
            source: "persisted"
        });
        verify(claude.stale);
        verify(!claude.danger);
        compare(claude.opacity, 0.5);
        compare(findChild(claude, "claudeLabel").text, "CLAUDE · 5H · STALE");
    }

    function test_theObjectiveIsTheNextEventWithinTheHourElseTheFirstTodo() {
        const objective = createTemporaryObject(objectiveComponent, tc);
        const event = Axon.fixture("calendar").today[0];
        Axon.now = event.start_at - 18 * 60000;
        Axon.serve("calendar");
        compare(findChild(objective, "objectiveLabel").text, "OBJ · EVENT");
        compare(findChild(objective, "objectiveTitle").text, "Book the car service");
        compare(findChild(objective, "objectiveValue").text, "T−18M");
        Axon.now = event.start_at - 2 * 3600000;
        compare(findChild(objective, "objectiveLabel").text, "OBJ · TODO · 1/3");
        compare(findChild(objective, "objectiveTitle").text, "Port the sweep TUI");
    }

    function test_withNoObjectiveTheTrackerCollapses() {
        const objective = createTemporaryObject(objectiveComponent, tc);
        Axon.serve("calendar");
        tryVerify(() => objective.implicitWidth > 40, Motion.close * 4);
        verify(objective.visible);
        serveWith("calendar", {
            today: [],
            undated_head: {
                open: 0,
                first: []
            }
        });
        tryCompare(objective, "implicitWidth", 0, Motion.close * 4);
        verify(!objective.visible);
    }

    function test_aCriticalNotificationIsADangerPlate() {
        const inbox = createTemporaryObject(inboxComponent, tc);
        Axon.serve("notify");
        compare(findChild(inbox, "inboxCount").text, "42");
        verify(!inbox.critical);
        const data = Axon.fixture("notify");
        data.items[0].urgency = "critical";
        Axon.serve("notify", {
            data
        });
        verify(inbox.critical);
        compare(String(findChild(inbox, "inboxFrame").fill), String(Neon.redHi));
        serveWith("notify", {
            count: 120
        });
        compare(findChild(inbox, "inboxCount").text, "99+");
    }

    function test_theCompassMarksTheActiveWorkspaceAndAClickFocusesOne() {
        const compass = createTemporaryObject(compassComponent, tc);
        Axon.serve("hypr");
        compare(compass.activeIndex, 5);
        const cells = findChild(compass, "workspaceCells");
        verify(cells.itemAt(5).isActive);
        verify(!cells.itemAt(4).isActive);
        verify(cells.itemAt(4).occupied);
        verify(!cells.itemAt(2).occupied);
        tryCompare(findChild(compass, "caret"), "x", compass.caretX(5));
        mouseClick(cells.itemAt(2));
        compare(Axon.callsTo("hypr.focus_workspace").length, 1);
        compare(Axon.callsTo("hypr.focus_workspace")[0].args.id, 3);
    }

    function test_theCaretSlidesToTheNextActiveWorkspace() {
        const compass = createTemporaryObject(compassComponent, tc);
        Axon.serve("hypr");
        const caret = findChild(compass, "caret");
        tryCompare(caret, "x", compass.caretX(5));
        const data = Axon.fixture("hypr");
        data.monitors[0].active_workspace = 2;
        Axon.serve("hypr", {
            data
        });
        verify(caret.x > compass.caretX(1));
        compare(compass.previousIndex, 5);
        tryCompare(caret, "x", compass.caretX(1));
    }

    // The tail of the caret's ease is under a pixel and still running: the caret has arrived, so the next
    // switch leaves its ghost on that cell.
    function test_aCaretWithinAPixelOfItsCellHasArrived() {
        const compass = createTemporaryObject(compassComponent, tc);
        Axon.serve("hypr");
        const caret = findChild(compass, "caret");
        tryCompare(caret, "x", compass.caretX(5));
        caret.x = compass.caretX(5) + 0.0001;
        const data = Axon.fixture("hypr");
        data.monitors[0].active_workspace = 2;
        Axon.serve("hypr", {
            data
        });
        compare(compass.previousIndex, 5);
    }

    function test_withoutAPlayerTheAudioReadoutSaysNoMedia() {
        const audio = createTemporaryObject(audioComponent, tc);
        serveWith("media", {
            active_id: null,
            players: []
        });
        compare(findChild(audio, "audioLabel").text, "AUDIO");
        compare(findChild(audio, "audioTitle").text, "No media");
        verify(!findChild(audio, "audioSeek").visible);
    }

    function test_theLinkReadoutShowsOnlyWhileAxonIsDown() {
        const link = createTemporaryObject(linkDownComponent, tc);
        verify(!link.visible);
        Axon.downShown = true;
        verify(link.visible);
    }
}
