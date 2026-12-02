import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs
import qs.modules.common.widgets
import qs.modules.overview
import qs.services

// The real SearchWidget, SearchItem and NotificationItem over the real Clipboard singleton, fed
// `clipboard` snapshots and clipboard.list pages through the stand-in Backend of fakes/Backend.qml: the
// overview's clipboard rows, their actions and image rows, paging and the query clamp, which screen
// drives the listing, the emoji, glyph, math and notification copies through clipboard.set_text, the
// superpaste action gone, MeetingsPanel.qml still setting Quickshell.clipboardText, and the status
// line. backend_tests.sh stages the other stand-ins under clipboard_root and says whose each is. A refusal ages with Backend.now, which the test sets; the
// copy icon's 1.5 s reset and the list's 120 ms load-more throttle are real timers, waited for with
// tryVerify and wait. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "ClipboardViews"
    visible: true
    when: windowShown
    width: 800
    height: 1000

    Component {
        id: searchComponent
        SearchWidget {
            width: 700
            height: 900
        }
    }

    Component {
        id: searchItemComponent
        SearchItem {
            width: 600
        }
    }

    Component {
        id: notificationComponent
        NotificationItem {
            width: 400
            expanded: true
            notificationObject: ({
                    notificationId: 1,
                    appName: "mail",
                    summary: "New mail",
                    body: "the body to copy",
                    urgency: "normal",
                    image: "",
                    actions: []
                })
        }
    }

    property double rev: 0
    property double historyRev: 0

    readonly property string imagePath: Qt.resolvedUrl("fakes/wallpapers/thumbnail.ppm").toString().replace("file://", "")

    function init() {
        failOnWarning(/Unable to assign \[undefined\]/);
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = 5000000;
        Backend.downSince = 0;
        Clipboard.lastRefusal = null;
        Clipboard.listing = false;
        Clipboard.query = "";
        Quickshell.clipboardText = "";
        ProcessProbe.started = [];
        GlobalStates.overviewOpen = true;
        clipboardFrame("ok", null, null);
    }

    function clipboardFrame(status, currentId, error) {
        tc.rev += 1;
        tc.historyRev += 1;
        Clipboard.topic._apply({
            t: "snapshot",
            topic: "clipboard",
            rev: tc.rev,
            status: status,
            source: "live",
            observed_at: 4000000,
            error: error ?? null,
            data: {
                history: {
                    rev: tc.historyRev,
                    count: 2
                },
                current_id: currentId,
                latest: null
            }
        });
    }

    function textItem(id, preview) {
        return {
            id: id,
            rev: Number(id),
            kind: "text",
            preview: preview,
            mime: "text/plain;charset=utf-8",
            bytes: preview.length,
            created_at: 4000000
        };
    }

    function imageItem(id) {
        return {
            id: id,
            rev: Number(id),
            kind: "image",
            preview: "[[ binary data 51 B ppm 2x2 ]]",
            mime: "image/png",
            bytes: 51,
            created_at: 4000000,
            width: 2,
            height: 2,
            image_path: tc.imagePath
        };
    }

    function calls(method) {
        return Backend.calls.filter(call => call.method === method);
    }

    function openClipboard(query, items, next) {
        const widget = createTemporaryObject(searchComponent, tc);
        verify(widget !== null);
        widget.setSearchingText(";" + query);
        tryVerify(() => calls("clipboard.list").length === 1);
        answerPage(calls("clipboard.list")[0], items, next);
        return widget;
    }

    function answerPage(call, items, next) {
        call.done({
            ok: true,
            result: {
                rev: tc.historyRev,
                total: items.length,
                offset: call.args.offset,
                next: next ?? null,
                items: items
            }
        });
    }

    function findAll(item, predicate) {
        let found = [];
        if (predicate(item))
            found.push(item);
        for (const child of item.children ?? [])
            found = found.concat(findAll(child, predicate));
        return found;
    }

    function rowsOf(widget) {
        return findAll(widget, child => child.itemExecute !== undefined && child.entry !== undefined && child.visible).sort((a, b) => a.y - b.y);
    }

    function actionButton(row, icon) {
        const buttons = findAll(row, child => child.modelData !== undefined && child.modelData?.materialIcon === icon);
        compare(buttons.length, 1, "one " + icon + " button");
        return buttons[0];
    }

    function checkmarks(row) {
        return findAll(row, child => child.text === "check" && child.visible).length;
    }

    function listView(widget) {
        return findAll(widget, child => child.positionViewAtEnd !== undefined)[0];
    }

    function shownTexts(widget) {
        return findAll(widget, child => child.text !== undefined && child.visible && typeof child.text === "string").map(child => child.text);
    }

    function test_clipboardRowsHaveIdTypeLabelAndActions() {
        const widget = openClipboard("", [textItem("9", "invoice 12"), textItem("4", "hello")]);
        tryVerify(() => rowsOf(widget).length === 2);
        const rows = rowsOf(widget);
        compare(rows.map(row => row.itemType), ["#9", "#4"]);
        compare(rows.map(row => row.itemName), ["invoice 12", "hello"]);
        compare(rows[0].entry.actions.map(action => action.name), ["Copy", "Delete"]);
        Backend.calls = [];
        actionButton(rows[0], "content_copy").clicked();
        actionButton(rows[1], "delete").clicked();
        rows[1].clicked();
        compare(Backend.calls.map(call => [call.method, call.args]), [["clipboard.copy",
                {
                    id: "9"
                }
            ], ["clipboard.delete",
                {
                    id: "4"
                }
            ], ["clipboard.copy",
                {
                    id: "4"
                }
            ]]);
        compare(GlobalStates.overviewOpen, false);
    }

    function test_rowActionsUseTheirOwnIdAfterAReorder() {
        const widget = openClipboard("", [textItem("2", "second"), textItem("1", "first")]);
        tryVerify(() => rowsOf(widget).length === 2);
        clipboardFrame("ok", "1", null);
        tryVerify(() => calls("clipboard.list").length === 2);
        answerPage(calls("clipboard.list")[1], [textItem("1", "first"), textItem("2", "second")]);
        tryVerify(() => rowsOf(widget)[0]?.itemName === "first");
        const rows = rowsOf(widget);
        Backend.calls = [];
        actionButton(rows[0], "delete").clicked();
        actionButton(rows[1], "content_copy").clicked();
        compare(Backend.calls.map(call => call.args.id), ["1", "2"]);
    }

    function test_checkmarkFollowsCurrentId() {
        const long = "x".repeat(300);
        clipboardFrame("ok", "7", null);
        const widget = openClipboard("", [textItem("7", long.slice(0, 100) + "…"), textItem("6", "short")]);
        tryVerify(() => rowsOf(widget).length === 2);
        let rows = rowsOf(widget);
        compare(checkmarks(rows[0]), 1);
        compare(checkmarks(rows[1]), 0);
        clipboardFrame("ok", "6", null);
        rows = rowsOf(widget);
        compare(checkmarks(rows[0]), 0);
        compare(checkmarks(rows[1]), 1);
        clipboardFrame("ok", null, null);
        rows = rowsOf(widget);
        compare(checkmarks(rows[0]) + checkmarks(rows[1]), 0);
    }

    function test_imageRowLoadsClipboardImageFromImagePath() {
        const widget = openClipboard("", [imageItem("3"), textItem("2", "text")]);
        tryVerify(() => rowsOf(widget).length === 2);
        const rows = rowsOf(widget);
        const images = findAll(rows[0], child => child.imageWidth !== undefined && child.maxHeight !== undefined);
        compare(images.length, 1);
        compare(images[0].imageWidth, 2);
        compare(images[0].imageHeight, 2);
        const shown = findAll(images[0], child => child.sourceSize !== undefined && child.fillMode !== undefined);
        compare(shown.length, 1);
        compare(shown[0].source.toString(), "file://" + tc.imagePath);
        tryCompare(shown[0], "status", Image.Ready);
        compare(findAll(rows[1], child => child.imageWidth !== undefined && child.maxHeight !== undefined).length, 0);
        compare(ProcessProbe.started.length, 0, JSON.stringify(ProcessProbe.started.map(process => process.command)));
    }

    function test_actionsWithOnlyOneKindOfIconShowIt() {
        const item = createTemporaryObject(searchItemComponent, tc, {
            entry: {
                name: "Files",
                clickActionName: "Launch",
                execute: () => {},
                actions: [
                    {
                        name: "New window",
                        icon: "folder-new",
                        execute: () => {}
                    },
                    {
                        name: "Copy",
                        materialIcon: "content_copy",
                        execute: () => {}
                    }
                ]
            }
        });
        const buttons = findAll(item, child => child.materialIconName !== undefined);
        compare(buttons.map(button => [button.iconName, button.materialIconName]), [["folder-new", ""], ["", "content_copy"]]);
    }

    function test_fetchMoreAtTheEndInClipboardModeOnly() {
        const items = [];
        for (let id = 60; id > 30; id--)
            items.push(textItem(String(id), "entry " + id));
        const widget = openClipboard("", items, 30);
        tryVerify(() => rowsOf(widget).length > 0);
        const list = listView(widget);
        tryVerify(() => list.contentHeight > list.height);
        list.positionViewAtEnd();
        tryVerify(() => calls("clipboard.list").length === 2);
        compare(calls("clipboard.list")[1].args.offset, 30);
    }

    function test_glyphListOnAnUnfocusedScreenFetchesNoClipboardPage() {
        const items = [];
        for (let id = 60; id > 30; id--)
            items.push(textItem(String(id), "entry " + id));
        const widget = openClipboard("", items, 30);
        const list = listView(widget);
        tryVerify(() => list.contentHeight > list.height);
        list.positionViewAtEnd();
        tryVerify(() => calls("clipboard.list").length === 2);
        answerPage(calls("clipboard.list")[1], [textItem("30", "entry 30")], 31);
        list.positionViewAtBeginning();
        wait(200);
        compare(calls("clipboard.list").length, 2);
        NerdGlyphs.list = Array.from({
            length: 60
        }, (_, index) => "x glyph " + index + " nf-md-glyph" + index);
        const glyphs = createTemporaryObject(searchComponent, tc, {
            drivesClipboard: false
        });
        glyphs.setSearchingText("|glyph");
        Backend.calls = [];
        const glyphList = listView(glyphs);
        tryVerify(() => glyphList.contentHeight > glyphList.height);
        glyphList.positionViewAtBeginning();
        glyphList.positionViewAtEnd();
        wait(200);
        compare(Clipboard.listing, true);
        compare(calls("clipboard.list").length, 0);
        NerdGlyphs.list = [];
    }

    function test_closingTheOverviewStopsListing() {
        openClipboard("", [textItem("5", "five")]);
        compare(Clipboard.listing, true);
        GlobalStates.overviewOpen = false;
        compare(Clipboard.listing, false);
        Backend.calls = [];
        clipboardFrame("ok", "6", null);
        wait(0);
        compare(calls("clipboard.list").length, 0);
    }

    function test_onlyTheFocusedScreenDrivesTheClipboard() {
        const left = createTemporaryObject(searchComponent, tc, {
            drivesClipboard: true
        });
        const right = createTemporaryObject(searchComponent, tc, {
            drivesClipboard: false
        });
        left.setSearchingText(";left");
        right.setSearchingText(";right");
        compare(Clipboard.query, "left");
        compare(Clipboard.listing, true);

        right.drivesClipboard = true;
        left.drivesClipboard = false;
        compare(Clipboard.query, "right");
        compare(Clipboard.listing, true);

        right.setSearchingText("plain");
        compare(Clipboard.listing, false);
        left.setSearchingText(";still left");
        compare(Clipboard.listing, false);
        compare(Clipboard.query, "right");

        left.drivesClipboard = true;
        right.drivesClipboard = false;
        compare(Clipboard.query, "still left");
        compare(Clipboard.listing, true);
    }

    function test_queryIsClampedTo200Characters() {
        const widget = openClipboard("y".repeat(250), []);
        compare(calls("clipboard.list")[0].args.query, "y".repeat(200));
        compare(Clipboard.query, "y".repeat(200));
        widget.setSearchingText("plain");
        compare(Clipboard.listing, false);
    }

    function test_superpasteActionIsGone() {
        const widget = createTemporaryObject(searchComponent, tc);
        widget.setSearchingText("/super");
        wait(0);
        compare(rowsOf(widget).filter(row => row.itemName.indexOf("superpaste") >= 0), []);
        widget.setSearchingText("/");
        wait(0);
        const actions = rowsOf(widget).filter(row => row.itemType === "Action").map(row => row.itemName);
        verify(actions.length > 0);
        compare(actions.filter(name => name.indexOf("superpaste") >= 0), []);
    }

    function test_emojiGlyphMathNotificationCopiesCallSetText() {
        const widget = createTemporaryObject(searchComponent, tc);
        Emojis.list = ["😀 grinning face"];
        widget.setSearchingText(":grinning");
        tryVerify(() => rowsOf(widget).length === 1);
        rowsOf(widget)[0].clicked();

        NerdGlyphs.list = ["G arrow up nf-md-arrow-up"];
        widget.setSearchingText("|arrow");
        tryVerify(() => rowsOf(widget).length === 1);
        let row = rowsOf(widget)[0];
        row.clicked();
        actionButton(row, "content_copy").clicked();
        actionButton(row, "sell").clicked();
        NerdGlyphs.list = [];

        widget.mathResult = "42";
        widget.setSearchingText("=6*7");
        tryVerify(() => rowsOf(widget).some(candidate => candidate.itemType === "Math result"));
        rowsOf(widget).filter(candidate => candidate.itemType === "Math result")[0].clicked();

        const notification = createTemporaryObject(notificationComponent, tc);
        copyButtonOf(notification).clicked();

        compare(calls("clipboard.set_text").map(call => call.args), [
            {
                text: "😀"
            },
            {
                text: "G"
            },
            {
                text: "G"
            },
            {
                text: "nf-md-arrow-up"
            },
            {
                text: "42"
            },
            {
                text: "the body to copy"
            }
        ]);
        compare(Quickshell.clipboardText, "");
        Emojis.list = [];
    }

    function copyButtonOf(notification) {
        return findAll(notification, child => child.contentItem !== undefined && child.urgency !== undefined && findAll(child, inner => inner.text === "content_copy" || inner.text === "inventory" || inner.text === "error").length > 0)[0];
    }

    function test_notificationCopyShowsRefusalNotSuccess() {
        const notification = createTemporaryObject(notificationComponent, tc);
        const button = copyButtonOf(notification);
        button.clicked();
        calls("clipboard.set_text")[0].done({
            ok: false,
            error: {
                code: "unavailable",
                message: "no compositor: not connected"
            }
        });
        const texts = shownTexts(button);
        verify(texts.indexOf("inventory") < 0, JSON.stringify(texts));
        verify(texts.indexOf("error") >= 0, JSON.stringify(texts));
        verify(texts.indexOf("Clipboard unavailable: no compositor: not connected") >= 0, JSON.stringify(texts));
        tryVerify(() => shownTexts(button).indexOf("content_copy") >= 0, 3000);
        compare(shownTexts(button).indexOf("Clipboard unavailable: no compositor: not connected"), -1);
    }

    function test_notificationWithAnEmptyBodyCopiesNothing() {
        const notification = createTemporaryObject(notificationComponent, tc, {
            notificationObject: {
                notificationId: 2,
                appName: "mail",
                summary: "No body",
                body: "",
                urgency: "normal",
                image: "",
                actions: []
            }
        });
        const button = copyButtonOf(notification);
        button.clicked();
        compare(calls("clipboard.set_text"), []);
        const texts = shownTexts(button);
        verify(texts.indexOf("content_copy") >= 0, JSON.stringify(texts));
        verify(texts.indexOf("error") < 0, JSON.stringify(texts));
    }

    function test_notificationCopyShowsSuccessOnOk() {
        const notification = createTemporaryObject(notificationComponent, tc);
        const button = copyButtonOf(notification);
        button.clicked();
        verify(shownTexts(button).indexOf("inventory") < 0, "not before axon answered");
        calls("clipboard.set_text")[0].done({
            ok: true,
            result: null
        });
        const texts = shownTexts(button);
        verify(texts.indexOf("inventory") >= 0, JSON.stringify(texts));
        verify(texts.indexOf("error") < 0, JSON.stringify(texts));
    }

    function test_statusLineShownWhenNotOkAndRefusalFor60s() {
        const widget = openClipboard("", [textItem("5", "five")]);
        const staleLine = "Clipboard not connected: not connected to the compositor";
        verify(shownTexts(widget).indexOf(staleLine) < 0);
        clipboardFrame("stale", null, {
            code: "source_down",
            message: "not connected to the compositor"
        });
        verify(shownTexts(widget).indexOf(staleLine) >= 0, JSON.stringify(shownTexts(widget)));
        clipboardFrame("ok", null, null);
        verify(shownTexts(widget).indexOf(staleLine) < 0);

        tryVerify(() => rowsOf(widget).length === 1);
        Backend.calls = [];
        rowsOf(widget)[0].clicked();
        Backend.calls[0].done({
            ok: false,
            error: {
                code: "not_found",
                message: "no clipboard entry 5"
            }
        });
        const refusal = "No such entry: no clipboard entry 5";
        verify(shownTexts(widget).indexOf(refusal) >= 0, JSON.stringify(shownTexts(widget)));
        Backend.now += 59000;
        verify(shownTexts(widget).indexOf(refusal) >= 0);
        Backend.now += 1000;
        verify(shownTexts(widget).indexOf(refusal) < 0);

        clipboardFrame("stale", null, {
            code: "source_down",
            message: "not connected to the compositor"
        });
        widget.setSearchingText("plain");
        verify(shownTexts(widget).indexOf(staleLine) < 0);
    }

    function test_meetingsPanelStillSetsQuickshellClipboardText() {
        const request = new XMLHttpRequest();
        request.open("GET", Qt.resolvedUrl("../../MeetingsPanel.qml"), false);
        request.send();
        verify(request.responseText.length > 0);
        verify(/Quickshell\.clipboardText = content;/.test(request.responseText));
    }
}
