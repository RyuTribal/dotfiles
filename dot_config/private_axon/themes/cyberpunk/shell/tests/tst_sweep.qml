import QtQuick
import QtTest
import qs.lib.axon
import qs.lib.shell
import Quickshell.Io
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The cyberpunk sweep panel (Sweep board) over FakeAxon, with the base suite's sweep frames: it opens and
// closes through Session.sweepOpen, Esc closes it, the rows and the commit confirmation, every click in
// the panel dismisses this view's failure while the click still reaches the control under it, as the
// base panel's suite checks; then the board's looks: staged rows struck through over stripes, the
// danger plate for axon down and a failed engine, the scanning meter, the staged footer.
TestCase {
    id: tc
    name: "CyberpunkSweep"
    when: windowShown

    readonly property string twoStaged: "2 staged (1.2 K) — in trash until you delete"
    readonly property string refusal: "id is from scan 2, current scan is 3"
    property double rev: 0

    Component {
        id: panelComponent
        SweepPanel {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Session.sweepOpen = false;
        Axon.up = true;
        Axon.instance = "one";
        Axon.calls = [];
        Axon.attachments = [];
    }

    function cleanup() {
        Session.sweepOpen = false;
    }

    function callsOf(method) {
        return Axon.calls.filter(call => call.method === method);
    }

    function named(panel, name) {
        const found = [];
        const walk = item => {
            if (item.objectName === name)
                found.push(item);
            for (const child of item.children)
                walk(child);
        };
        walk(panel.window.contentItem);
        return found[0] ?? null;
    }

    function frame(data, extra) {
        tc.rev += 1;
        Axon.send(Object.assign({
            t: "snapshot",
            topic: "sweep",
            rev: tc.rev,
            status: "ok",
            source: "live",
            observed_at: 1,
            ops: [],
            data
        }, extra ?? {}));
    }

    function treeData(staged) {
        return {
            tree: {
                rev: 1,
                count: 3,
                gen: 3,
                root: "3:0",
                path: "/home/test",
                scanned_at: 1,
                files: 2,
                bytes: 3,
                errors: 0,
                skipped_mounts: 0
            },
            staged: staged ?? {
                count: 0,
                bytes: 0
            },
            freed_bytes: 0,
            last_commit: null,
            last_restore: null
        };
    }

    // Answers the listing's page 0 of the root with two rows, the first a directory.
    function answerListing() {
        const lists = callsOf("sweep.list");
        lists[lists.length - 1].done({
            ok: true,
            result: {
                rev: 1,
                total: 2,
                offset: 0,
                next: null,
                node: {
                    id: "3:0",
                    name: "/home/test",
                    path: "/home/test",
                    parent: null,
                    size: 2560,
                    disk: 1,
                    dir: true
                },
                items: [
                    {
                        id: "3:1",
                        rev: 11,
                        name: "big",
                        size: 1280,
                        disk: 1,
                        dir: true,
                        marked: false
                    },
                    {
                        id: "3:2",
                        rev: 12,
                        name: "small.txt",
                        size: 1024,
                        disk: 1,
                        dir: false,
                        marked: true
                    }
                ]
            }
        });
    }

    function opened() {
        const panel = createTemporaryObject(panelComponent, tc);
        Session.sweepOpen = true;
        tryVerify(() => panel.window !== null);
        panel.window.requestActivate();
        tryCompare(panel.window, "active", true);
        return panel;
    }

    // Has the latest sweep.mark refused, which is this view's failure.
    function refuseLastMark(panel) {
        const marks = callsOf("sweep.mark");
        marks[marks.length - 1].done({
            ok: false,
            error: {
                code: "conflict",
                message: tc.refusal
            }
        });
        compare(panel.sweep.footer, tc.refusal);
    }

    // Opens the panel on a loaded tree with two items staged, with a refused mark showing.
    function openWithAFailure() {
        const panel = opened();
        frame(treeData({
            count: 2,
            bytes: 1280
        }));
        panel.sweep.mark("3:5");
        refuseLastMark(panel);
        return panel;
    }

    function test_closedItHasNoWindowAndSubscribesToNothing() {
        const panel = createTemporaryObject(panelComponent, tc);
        compare(panel.window, null);
        compare(Axon.attachments, []);
        Session.sweepOpen = true;
        verify(panel.window !== null);
        compare(panel.window.title, "sweep");
        compare(Axon.attachments, ["+sweep"]);
        Session.sweepOpen = false;
        compare(panel.window, null);
        compare(Axon.attachments, ["+sweep", "-sweep"]);
    }

    function test_escClosesIt() {
        const panel = opened();
        panel.window.requestActivate();
        tryCompare(panel.window, "active", true);
        keyClick(Qt.Key_Escape);
        compare(Session.sweepOpen, false);
    }

    function test_escClosesTheConfirmationFirst() {
        const panel = opened();
        frame(treeData({
            count: 2,
            bytes: 1280
        }));
        panel.window.requestActivate();
        tryCompare(panel.window, "active", true);
        mouseClick(named(panel, "deleteButton"));
        verify(panel.confirming);
        keyClick(Qt.Key_Escape);
        verify(!panel.confirming);
        compare(Session.sweepOpen, true);
        keyClick(Qt.Key_Escape);
        compare(Session.sweepOpen, false);
    }

    function test_closingTheWindowClosesThePanel() {
        const panel = opened();
        panel.window.visible = false;
        compare(Session.sweepOpen, false);
    }

    function test_theRowsShowTheirSizeAndNameAndOpenADirectory() {
        const panel = opened();
        frame(treeData());
        tryVerify(() => callsOf("sweep.list").length === 1);
        answerListing();
        tryVerify(() => named(panel, "row:3:1") !== null);
        compare(named(panel, "row:3:1").sizeText, "1.2 K");
        compare(named(panel, "row:3:1").nameText, "big/");
        compare(named(panel, "row:3:2").nameText, "small.txt");
        compare(named(panel, "path").text, "/home/test");
        compare(named(panel, "total").text, "2.5 K");
        mouseClick(named(panel, "row:3:1"));
        compare(panel.sweep.curId, "3:1");
    }

    function test_theMarkButtonMarksAndUnmarks() {
        const panel = opened();
        frame(treeData());
        tryVerify(() => callsOf("sweep.list").length === 1);
        answerListing();
        tryVerify(() => named(panel, "mark:3:1") !== null);
        mouseClick(named(panel, "mark:3:1"));
        compare(callsOf("sweep.mark")[0].args, {
            id: "3:1"
        });
        mouseClick(named(panel, "mark:3:2"));
        compare(callsOf("sweep.unmark")[0].args, {
            id: "3:2"
        });
    }

    function test_deleteAsksFirstAndCommitsOnlyOnTheConfirmation() {
        const panel = opened();
        frame(treeData({
            count: 2,
            bytes: 1280
        }));
        const remove = named(panel, "deleteButton");
        compare(remove.text, "delete 2 (1.2 K)");
        mouseClick(remove);
        compare(callsOf("sweep.commit").length, 0, "the button only asks");
        compare(named(panel, "confirmText").text, "Permanently delete 2 items, 1.2 K?");
        mouseClick(named(panel, "confirmButton"));
        compare(callsOf("sweep.commit").length, 1);
        compare(callsOf("sweep.commit")[0].args, {
            confirm: true
        });
        verify(!panel.confirming);
    }

    function test_theControlsThatCallAxonAreDisabledWhileAxonIsDown() {
        const panel = opened();
        frame(treeData({
            count: 2,
            bytes: 1280
        }));
        verify(named(panel, "rescanButton").usable);
        Axon.up = false;
        verify(!named(panel, "rescanButton").usable);
        verify(!named(panel, "restoreButton").usable);
        verify(!named(panel, "deleteButton").usable);
        compare(panel.sweep.footer, "axon not reachable");
        verify(named(panel, "outage").visible);
        compare(named(panel, "plateHeading").text, "Can't reach axon");
        Axon.up = true;
        verify(named(panel, "rescanButton").usable);
    }

    // The delete button only opens the confirm overlay, and its cancel button only closes it.
    function test_aClickOnAControlThatCallsNothingDismissesTheFailure() {
        const panel = openWithAFailure();
        mouseClick(named(panel, "deleteButton"));
        verify(panel.confirming, "the click reached the button");
        compare(panel.sweep.footer, tc.twoStaged);

        panel.sweep.mark("3:6");
        refuseLastMark(panel);
        mouseClick(named(panel, "cancelButton"));
        verify(!panel.confirming, "the click reached the button");
        compare(panel.sweep.footer, tc.twoStaged);
    }

    function test_aClickOnNoControlDismissesTheFailure_data() {
        return [
            {
                tag: "left",
                button: Qt.LeftButton
            },
            {
                tag: "right",
                button: Qt.RightButton
            },
            {
                tag: "middle",
                button: Qt.MiddleButton
            }
        ];
    }

    function test_aClickOnNoControlDismissesTheFailure(data) {
        const panel = openWithAFailure();
        mouseClick(panel.window.contentItem, 4, 4, data.button); // the window's margin
        compare(panel.sweep.footer, tc.twoStaged);
    }

    // The pointer still hovers the control under it, and the click still makes its call.
    function test_aClickStillReachesAControlThatCallsSweep() {
        const panel = openWithAFailure();
        const rescan = named(panel, "rescanButton");
        mouseMove(rescan);
        tryVerify(() => rescan.hovered, 1000, "hovered");
        mouseClick(rescan);
        compare(callsOf("sweep.scan").length, 1);
        compare(callsOf("sweep.scan")[0].args, {
            path: panel.sweep.scanPath,
            restore: true
        });
    }

    function test_aStagedRowIsStruckThroughOverStripes() {
        const panel = opened();
        frame(treeData());
        tryVerify(() => callsOf("sweep.list").length === 1);
        answerListing();
        tryVerify(() => named(panel, "row:3:2") !== null);
        const dir = named(panel, "row:3:1");
        const staged = named(panel, "row:3:2");
        compare(findChild(dir, "name").color, Neon.cy);
        verify(!findChild(dir, "name").font.strikeout);
        verify(findChild(dir, "share").visible);
        verify(!findChild(dir, "stagedShare").visible);
        compare(findChild(staged, "name").color, Neon.redHi);
        verify(findChild(staged, "name").font.strikeout);
        verify(findChild(staged, "stagedShare").visible);
        compare(findChild(staged, "mark:3:2").symbol, "undo");
        compare(findChild(dir, "mark:3:1").symbol, "close");
        compare(findChild(dir, "share").width, dir.width * 1280 / 1280);
    }

    function test_aFailedEngineIsTheDangerPlate() {
        const panel = opened();
        frame(treeData(), {
            status: "failed",
            error: {
                message: "panicked"
            }
        });
        verify(named(panel, "outage").visible);
        compare(named(panel, "plateHeading").text, "Sweep engine failed");
        compare(named(panel, "plateDetail").text, "axon engine.restart name=sweep");
        verify(!named(panel, "statusRow").visible);
    }

    function test_aRunningScanShowsTheMeterAndItsCount() {
        const panel = opened();
        frame(treeData(), {
            ops: [
                {
                    id: "op1",
                    method: "sweep.scan",
                    state: "running",
                    progress: {
                        text: "412803 files, 98.1 G"
                    }
                }
            ]
        });
        verify(panel.sweep.scanning);
        verify(named(panel, "statusRow").visible);
        compare(named(panel, "status").text, "412803 files, 98.1 G");
        verify(!named(panel, "outage").visible);
    }

    function test_theFooterCountsWhatIsStaged() {
        const panel = opened();
        frame(treeData({
            count: 2,
            bytes: 1280
        }));
        compare(panel.sweep.footer, tc.twoStaged);
        compare(named(panel, "footer").text, "In the sweep trash until you delete them.");
        compare(named(panel, "deleteButton").variant, "danger");
    }
}
