import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The kit against the cyberpunk iris.json: its colours are the palette's extra tokens, the meters light
// and narrow as the board's, text is as tall as its type, and a readout's danger, stale and keyboard
// states.
TestCase {
    id: tc
    name: "CyberpunkKit"
    visible: true
    when: windowShown
    width: 800
    height: 600

    Component {
        id: segComponent
        Seg {}
    }

    Component {
        id: cellsComponent
        Cells {}
    }

    Component {
        id: meterComponent
        Meter {
            width: 96
        }
    }

    Component {
        id: readoutComponent
        Readout {
            Lbl {
                text: "PWR"
            }
        }
    }

    Component {
        id: lineComponent
        Line {
            text: "TGT"
            font.pixelSize: 12
        }
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
    }

    function cellColours(meter) {
        const colours = [];
        for (const child of meter.children)
            if (child.fill !== undefined || child.color !== undefined)
                colours.push(String(child.fill ?? child.color));
        return colours;
    }

    function test_neonIsThePalettesExtraTokens() {
        compare(String(Neon.redHi), String(Theme.extra["red-hi"]));
        compare(String(Neon.cy), String(Theme.extra["cy"]));
        compare(String(Neon.void0), String(Theme.extra["void"]));
        compare(String(Neon.line), "#bf782a28");
    }

    function test_segLightsItsShareInTheTone() {
        const seg = createTemporaryObject(segComponent, tc, {
            value: 0.5,
            tone: "cy"
        });
        const colours = cellColours(seg);
        compare(colours.length, 14);
        compare(colours.filter(colour => colour === String(Neon.cy)).length, 7);
    }

    function test_segNarrowsItsCellsToAGivenWidth() {
        const seg = createTemporaryObject(segComponent, tc);
        compare(seg.implicitWidth, 14 * 5 + 13 * 2);
        compare(seg.cellWidth, 5);
        seg.width = 82;
        compare(seg.cellWidth, (82 - 26) / 14);
        seg.width = 200;
        compare(seg.cellWidth, 5);
    }

    function test_cellsNarrowToAGivenWidth() {
        const cells = createTemporaryObject(cellsComponent, tc, {
            value: 0.4
        });
        compare(cells.implicitWidth, 10 * 8 + 9 * 3);
        compare(cells.lit, 4);
        cells.width = 77;
        compare(cells.cellWidth, 5);
    }

    function test_meterFillIsItsShare() {
        const meter = createTemporaryObject(meterComponent, tc, {
            value: 0.42
        });
        compare(findChild(meter, "meterFill").width, 96 * 0.42);
        meter.value = 1.5;
        compare(findChild(meter, "meterFill").width, 96);
    }

    function test_aLineIsAsTallAsItsType() {
        const line = createTemporaryObject(lineComponent, tc);
        compare(line.height, 12);
    }

    function test_dangerPutsAReadoutOnAPlateAndStaleDimsIt() {
        const readout = createTemporaryObject(readoutComponent, tc);
        const plate = findChild(readout, "dangerPlate");
        verify(!plate.visible);
        readout.danger = true;
        verify(plate.visible);
        compare(plate.x, -9);
        compare(plate.width, readout.width + 18);
        compare(readout.opacity, 1);
        readout.stale = true;
        compare(readout.opacity, 0.5);
    }

    function test_returnAndSpaceClickAFocusedReadout() {
        const readout = createTemporaryObject(readoutComponent, tc);
        const clicks = createTemporaryObject(signalSpyComponent, tc, {
            target: readout,
            signalName: "clicked"
        });
        readout.forceActiveFocus();
        keyClick(Qt.Key_Return);
        keyClick(Qt.Key_Space);
        compare(clicks.count, 2);
        verify(findChild(readout, "hoverBrackets").shown);
        compare(String(findChild(readout, "hoverBrackets").colour), String(Neon.cy));
    }

    Component {
        id: signalSpyComponent
        SignalSpy {}
    }
}
