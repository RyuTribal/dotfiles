import QtQuick
import QtTest
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import qs.lib.axon
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The cyberpunk screenshot (Screenshot board) over the base suite's capture, twice the screen's size (a
// scale of 2), and FakeAxon's hypr fixture moved onto the test screen: kitty's window is at 6,46 in
// screen pixels, 1908x1148. What the base picks, crops and cancels, and the board's looks: targets that
// go hot under the pointer, chips naming each kind, the scrim lifted off the selection with its size
// read under it, and the crosshair.
TestCase {
    id: tc
    name: "CyberpunkSnip"
    when: windowShown

    property url picture
    property var chosen: []
    property int cancelled: 0
    readonly property string screenName: Quickshell.screens[0].name

    Component {
        id: shotComponent
        Screenshot {
            onChosen: (screen, crop, edit) => tc.chosen.push({
                    screen,
                    crop: [crop.x, crop.y, crop.width, crop.height],
                    edit
                })
            onCancelled: tc.cancelled += 1
        }
    }

    // The capture: a canvas twice the screen's size, handed over as a PNG data URL.
    Canvas {
        id: capturePaint
        width: Quickshell.screens[0].width * 2
        height: Quickshell.screens[0].height * 2
        onPaint: {
            const context = getContext("2d");
            context.fillStyle = "steelblue";
            context.fillRect(0, 0, width, height);
        }
        onPainted: {
            tc.picture = toDataURL("image/png");
            visible = false;
        }
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
        tryVerify(() => tc.picture.toString().startsWith("data:image/png"));
    }

    function init() {
        failOnWarning(/./);
        Axon.up = true;
        Axon.instance = "one";
        Axon.attachments = [];
        chosen = [];
        cancelled = 0;
    }

    function serveHypr() {
        const data = Axon.fixture("hypr");
        data.monitors[0].id = screenName;
        for (const window of data.windows)
            window.monitor = screenName;
        for (const layer of data.layers) {
            layer.monitor = screenName;
            layer.namespace = layer.namespace.replace("quickshell", "iris");
        }
        Axon.serve("hypr", {
            data: data
        });
    }

    function captured(found) {
        const shot = createTemporaryObject(shotComponent, tc);
        shot.captures = {
            [screenName]: {
                image: picture,
                found: found ?? []
            }
        };
        const window = shot.windows[0];
        window.requestActivate();
        tryCompare(window, "active", true);
        tryCompare(window, "pixelRatio", 2);
        return shot;
    }

    function shown(item, name) {
        const found = [];
        const walk = each => {
            if (!each.visible)
                return;
            if (each.objectName === name)
                found.push(each);
            for (const child of each.children)
                walk(child);
        };
        walk(item);
        return found;
    }

    function picker(shot) {
        return shown(shot.windows[0].contentItem, "picker")[0];
    }

    function drag(shot, from, to, button) {
        const area = picker(shot);
        mousePress(area, from[0], from[1], button);
        mouseMove(area, (from[0] + to[0]) / 2, (from[1] + to[1]) / 2);
        mouseMove(area, to[0], to[1]);
        mouseRelease(area, to[0], to[1], button);
    }

    function test_eachScreenHasAWindowShownOnceCaptured() {
        const shot = createTemporaryObject(shotComponent, tc);
        compare(shot.windows.length, Quickshell.screens.length);
        const window = shot.windows[0];
        compare(window.slot, "screenshot");
        compare(window.layer, WlrLayer.Overlay);
        compare(window.keyboardFocus, WlrKeyboardFocus.Exclusive);
        compare(window.exclusionMode, ExclusionMode.Ignore);
        verify(window.anchors.top && window.anchors.bottom && window.anchors.left && window.anchors.right);
        compare(window.visible, false);
        shot.captures = {
            [screenName]: {
                image: picture,
                found: []
            }
        };
        compare(window.visible, true);
    }

    function test_theCaptureFillsTheScreen() {
        const shot = captured();
        const image = shown(shot.windows[0].contentItem, "capture")[0];
        compare(image.source, picture);
        compare(image.width, shot.windows[0].width);
        compare(image.height, shot.windows[0].height);
    }

    function test_escCancels() {
        captured();
        keyClick(Qt.Key_Escape);
        compare(cancelled, 1);
        compare(chosen, []);
    }

    function test_aLeftDragCopiesTheRectangleInImagePixels() {
        const shot = captured();
        drag(shot, [110, 70], [10, 20], Qt.LeftButton);
        compare(chosen, [
            {
                screen: screenName,
                crop: [20, 40, 200, 100],
                edit: false
            }
        ]);
    }

    function test_aRightDragOpensTheEditor() {
        const shot = captured();
        drag(shot, [10, 20], [110, 70], Qt.RightButton);
        compare(chosen.length, 1);
        compare(chosen[0].edit, true);
        compare(chosen[0].crop, [20, 40, 200, 100]);
    }

    function test_aClickOnAWindowPicksTheWindow() {
        const shot = captured();
        serveHypr();
        mouseMove(picker(shot), 100, 100);
        mouseClick(picker(shot), 100, 100, Qt.LeftButton);
        compare(chosen.length, 1);
        compare(chosen[0].crop, [12, 92, 3816, 2296]);
    }

    function test_aClickOnNothingCancels() {
        const shot = captured();
        mouseClick(picker(shot), 3, 3, Qt.LeftButton);
        compare(chosen, []);
        compare(cancelled, 1);
    }

    function test_aContentRegionIsTargetedBeforeTheWindowUnderIt() {
        const shot = captured([
            {
                at: [100, 100],
                size: [60, 40]
            }
        ]);
        serveHypr();
        mouseMove(picker(shot), 60, 60);
        mouseClick(picker(shot), 60, 60, Qt.LeftButton);
        compare(chosen[0].crop, [100, 100, 60, 40]);
    }

    function test_theRegionsAreDrawnWithTheirLabels() {
        const shot = captured([
            {
                at: [100, 100],
                size: [60, 40]
            }
        ]);
        serveHypr();
        const labels = shown(shot.windows[0].contentItem, "regionLabel").map(label => label.text).sort();
        compare(labels, ["Content region", "iris", "kitty"]);
    }

    function test_contentRegionsAreOffWhenNoneAreGiven() {
        const shot = captured();
        serveHypr();
        const labels = shown(shot.windows[0].contentItem, "regionLabel").map(label => label.text).sort();
        compare(labels, ["iris", "kitty"]);
    }

    function test_itSubscribesToHyprAndArmsTheGeometryCheck() {
        createTemporaryObject(shotComponent, tc);
        verify(Axon.attachments.includes("+hypr"), JSON.stringify(Axon.attachments));
        verify(Axon.attachments.includes("+hypr.geometry"), JSON.stringify(Axon.attachments));
    }

    function test_withoutAxonThereAreNoRegionsAndADragStillWorks() {
        Axon.up = false;
        const shot = captured();
        compare(shown(shot.windows[0].contentItem, "regionLabel"), []);
        drag(shot, [10, 20], [110, 70], Qt.LeftButton);
        compare(chosen[0].crop, [20, 40, 200, 100]);
    }

    function test_theHintAndTheRegionsHideWhileDragging() {
        const shot = captured();
        serveHypr();
        const content = shot.windows[0].contentItem;
        compare(shown(content, "hint").length, 1);
        const area = picker(shot);
        mousePress(area, 10, 20);
        mouseMove(area, 60, 60);
        mouseMove(area, 110, 70);
        tryVerify(() => shown(content, "hint").length === 0);
        tryVerify(() => shown(content, "regionLabel").length === 0);
        compare(shown(content, "selection").length, 1);
        mouseRelease(area, 110, 70);
    }

    function test_theTargetUnderThePointerGoesHot() {
        const shot = captured();
        serveHypr();
        const content = shot.windows[0].contentItem;
        const chips = () => shown(content, "regionLabel");
        mouseMove(picker(shot), 3, 3);
        verify(chips().every(label => label.color === Neon.ink), "nothing targeted");
        mouseMove(picker(shot), 100, 100);
        const kitty = chips().find(label => label.text === "kitty");
        tryCompare(kitty, "color", Neon.redHi);
        compare(kitty.parent.parent.parent.border, Neon.red);
        compare(kitty.parent.parent.parent.height, 40);
    }

    function test_aDragLiftsTheScrimAndReadsItsSize() {
        const shot = captured();
        const content = shot.windows[0].contentItem;
        const area = picker(shot);
        mousePress(area, 10, 20, Qt.RightButton);
        mouseMove(area, 60, 60);
        mouseMove(area, 110, 70);
        const scrim = shown(content, "scrim")[0];
        // The four shades leave the 100 x 50 selection clear.
        const covered = scrim.children.filter(shade => shade.width > 0 && shade.height > 0 && shade.x < 60 && shade.x + shade.width > 60 && shade.y < 45 && shade.y + shade.height > 45);
        compare(covered.length, 0);
        compare(shown(content, "size")[0].text, "100 × 50");
        compare(shown(content, "action")[0].text, "RMB · Edit");
        mouseRelease(area, 110, 70, Qt.RightButton);
    }

    function test_theCrosshairFollowsThePointer() {
        const shot = captured();
        const content = shot.windows[0].contentItem;
        mouseMove(picker(shot), 200, 150);
        const cross = shown(content, "crosshair")[0];
        compare(cross.x + cross.width / 2, 200);
        compare(cross.y + cross.height / 2, 150);
    }
}
