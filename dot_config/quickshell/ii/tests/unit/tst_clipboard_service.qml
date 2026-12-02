import QtQuick
import QtTest
import ShellUnderTest

// The real services/Clipboard.qml over the stand-in Backend of fakes/Backend.qml: the history rev,
// count and current id from `clipboard` snapshots, the history paged through clipboard.list, the copy,
// delete and set_text calls, the frame bound on set_text in UTF-8 bytes, the status line for each topic
// status, each refusal's text, and a refusal kept for 60 s. backend_tests.sh copies Clipboard.qml
// without its `pragma Singleton` line as ClipboardService, so each test makes its own instance. Time is
// Backend.now, which each test sets; nothing waits for a clock. The last test loads the real
// services/Backend.qml over the stand-in socket of fakes/Quickshell/Io and checks that an unparseable
// frame is logged by its length alone. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "ClipboardService"

    Component {
        id: serviceComponent
        ClipboardService {}
    }

    property double rev: 0

    function init() {
        Backend.calls = [];
        Backend.attachments = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = 1000000;
        Backend.downSince = 0;
        tc.rev = 0;
    }

    function make() {
        return createTemporaryObject(serviceComponent, tc);
    }

    function stub(historyRev, count, currentId) {
        return {
            history: {
                rev: historyRev,
                count: count
            },
            current_id: currentId,
            latest: null
        };
    }

    function frame(service, status, payload, error) {
        tc.rev += 1;
        service.topic._apply({
            t: "snapshot",
            topic: "clipboard",
            rev: tc.rev,
            status: status,
            source: "live",
            observed_at: payload === null ? null : 900000,
            error: error ?? null,
            data: payload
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
            created_at: 900000
        };
    }

    function listCalls() {
        return Backend.calls.filter(call => call.method === "clipboard.list");
    }

    function answerList(call, historyRev, items, next) {
        call.done({
            ok: true,
            result: {
                rev: historyRev,
                total: items.length,
                offset: call.args.offset,
                next: next ?? null,
                items: items
            }
        });
    }

    function refuse(call, code, message) {
        call.done({
            ok: false,
            error: {
                code: code,
                message: message
            }
        });
    }

    function test_historyCountRevAndCurrentIdFromTheTopic() {
        const service = make();
        frame(service, "ok", stub(7, 3, "12"));
        compare(service.historyRev, 7);
        compare(service.historyCount, 3);
        compare(service.currentId, "12");
        compare(service.status, "ok");
        frame(service, "ok", stub(1733000000000, 0, null));
        compare(service.historyRev, 1733000000000);
        compare(service.historyCount, 0);
        compare(service.currentId, "");
    }

    function test_nothingBeforeTheFirstFrame() {
        const service = make();
        compare(service.results, []);
        compare(service.currentId, "");
        compare(service.historyCount, 0);
        compare(service.status, "waiting");
        wait(0);
        compare(Backend.calls, []);
    }

    function test_resultsComeFromTheListWithTheQuery() {
        const service = make();
        frame(service, "ok", stub(5, 2, null));
        service.query = "invoice";
        service.listing = true;
        tryCompare(Backend.calls, "length", 1);
        const call = listCalls()[0];
        compare(call.args.collection, "history");
        compare(call.args.query, "invoice");
        compare(call.args.offset, 0);
        const items = [textItem("9", "invoice 12"), textItem("4", "old invoice")];
        answerList(call, 5, items);
        compare(service.results.map(item => item.id), ["9", "4"]);
        compare(service.results[0].preview, "invoice 12");
    }

    function test_listInactiveUntilListing() {
        const service = make();
        frame(service, "ok", stub(5, 2, null));
        service.query = "a";
        wait(0);
        compare(listCalls().length, 0);
        service.listing = true;
        tryCompare(Backend.calls, "length", 1);
        compare(listCalls().length, 1);
    }

    function test_revMoveRefetchesPageZero() {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        service.listing = true;
        tryCompare(Backend.calls, "length", 1);
        answerList(listCalls()[0], 5, [textItem("4", "first")]);
        frame(service, "ok", stub(6, 2, "10"));
        tryCompare(Backend.calls, "length", 2);
        compare(listCalls()[1].args.offset, 0);
        answerList(listCalls()[1], 6, [textItem("10", "second"), textItem("4", "first")]);
        compare(service.results.map(item => item.id), ["10", "4"]);
    }

    function test_fetchMoreAsksTheNextOffset() {
        const service = make();
        frame(service, "ok", stub(5, 150, null));
        service.listing = true;
        tryCompare(Backend.calls, "length", 1);
        answerList(listCalls()[0], 5, [textItem("150", "newest")], 100);
        service.fetchMore();
        compare(listCalls().length, 2);
        compare(listCalls()[1].args.offset, 100);
        compare(listCalls()[1].args.collection, "history");
    }

    function test_copyDeleteSetTextCallTheirMethods() {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        service.copy("12");
        service.deleteEntry("13");
        service.setText("hello", null);
        compare(Backend.calls.map(call => call.method), ["clipboard.copy", "clipboard.delete", "clipboard.set_text"]);
        compare(Backend.calls[0].args, {
            id: "12"
        });
        compare(Backend.calls[1].args, {
            id: "13"
        });
        compare(Backend.calls[2].args, {
            text: "hello"
        });
    }

    function test_refusalIsKeptWithItsTextFor60s() {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        compare(service.lastRefusal, null);
        compare(service.notice, "");
        service.copy("12");
        refuse(Backend.calls[0], "unavailable", "no compositor: not connected");
        const expected = "Clipboard unavailable: no compositor: not connected";
        compare(service.lastRefusal.text, expected);
        compare(service.lastRefusal.at, 1000000);
        compare(service.notice, expected);
        Backend.now = 1000000 + 59999;
        compare(service.notice, expected);
        Backend.now = 1000000 + 60000;
        compare(service.notice, "");

        Backend.up = false;
        Backend.calls = [];
        service.deleteEntry("12");
        refuse(Backend.calls[0], "disconnected", "axon is not connected");
        compare(service.lastRefusal.text, "axon is not running");
        compare(service.lastRefusal.at, 1000000 + 60000);
    }

    function test_timeoutRefusalIsKeptFor60s() {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        let result = null;
        service.setText("hello", (ok, reason) => result = [ok, reason]);
        refuse(Backend.calls[0], "timeout", "no reply from axon in 12 s");
        compare(result, [false, "axon did not answer"]);
        compare(service.notice, "axon did not answer");
        Backend.now = 1000000 + 59999;
        compare(service.notice, "axon did not answer");
        Backend.now = 1000000 + 60000;
        compare(service.notice, "");
    }

    function test_refusalWithAnEmptyMessageShowsTheCodeTextAlone_data() {
        return [
            {
                tag: "internal",
                code: "internal",
                text: "Clipboard history failed"
            },
            {
                tag: "source_down",
                code: "source_down",
                text: "Clipboard not connected"
            },
            {
                tag: "unavailable",
                code: "unavailable",
                text: "Clipboard unavailable"
            },
            {
                tag: "not_found",
                code: "not_found",
                text: "No such entry"
            }
        ];
    }

    function test_refusalWithAnEmptyMessageShowsTheCodeTextAlone(row) {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        service.copy("12");
        refuse(Backend.calls[0], row.code, "");
        compare(service.lastRefusal.text, row.text);
    }

    function test_statusLinePerOfflineRow_data() {
        return [
            {
                tag: "starting without data",
                status: "starting",
                payload: null,
                error: null,
                line: "Loading"
            },
            {
                tag: "starting with data",
                status: "starting",
                payload: stub(5, 1, null),
                error: null,
                line: ""
            },
            {
                tag: "stale source_down",
                status: "stale",
                payload: stub(5, 1, null),
                error: {
                    code: "source_down",
                    message: "hypr: no Hyprland instance"
                },
                line: "Clipboard not connected: hypr: no Hyprland instance"
            },
            {
                tag: "error not_supported",
                status: "error",
                payload: stub(5, 1, null),
                error: {
                    code: "not_supported",
                    message: "the compositor does not offer ext_data_control_manager_v1"
                },
                line: "The compositor offers no clipboard access"
            },
            {
                tag: "error corrupt_file",
                status: "error",
                payload: stub(1733000000000, 0, null),
                error: {
                    code: "corrupt_file",
                    message: "history.db was damaged and has been reset; kept as /s/history.db.corrupt"
                },
                line: "Clipboard history was damaged and has been reset"
            },
            {
                tag: "error internal",
                status: "error",
                payload: stub(5, 1, null),
                error: {
                    code: "internal",
                    message: "disk I/O error"
                },
                line: "Clipboard history failed: disk I/O error"
            },
            {
                tag: "unconfigured disabled",
                status: "unconfigured",
                payload: null,
                error: {
                    code: "disabled",
                    message: "clipboard is disabled in axon.toml"
                },
                line: "Clipboard history is off"
            },
            {
                tag: "failed",
                status: "failed",
                payload: null,
                error: null,
                line: "clipboard engine failed"
            },
            {
                tag: "ok",
                status: "ok",
                payload: stub(5, 1, null),
                error: null,
                line: ""
            }
        ];
    }

    function test_statusLinePerOfflineRow(row) {
        const service = make();
        frame(service, row.status, row.payload, row.error);
        compare(service.statusLine, row.line);
        compare(service.notice, row.line);
    }

    function test_statusLineAxonDown() {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        Backend.up = false;
        compare(service.statusLine, "axon is not running");
    }

    function test_setTextFrameTooLargeShowsItsReason() {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        const engineTextMax = 61440;
        const text = "\n".repeat(engineTextMax);
        let result = null;
        service.setText(text, (ok, reason) => result = {
                ok: ok,
                reason: reason
            });
        compare(Backend.calls, []);
        compare(result, {
            ok: false,
            reason: "Too long to copy through axon"
        });
        compare(service.notice, "Too long to copy through axon");

        service.setText("x".repeat(engineTextMax), null);
        compare(Backend.calls.length, 1);
    }

    function test_setTextCountsTheFrameInUtf8Bytes_data() {
        const emptyFrame = "{\"t\":\"call\",\"id\":9007199254740991,\"method\":\"clipboard.set_text\",\"args\":{\"text\":\"\"}}";
        const room = 65536 - emptyFrame.length;
        return [
            {
                tag: "22000 three-byte characters, 66000 bytes",
                text: "漢".repeat(22000),
                sent: false
            },
            {
                tag: "20000 two-byte characters, 40000 bytes",
                text: "é".repeat(20000),
                sent: true
            },
            {
                tag: "a frame of exactly 65536 bytes",
                text: "é".repeat(1000) + "x".repeat(room - 2000),
                sent: true
            },
            {
                tag: "a frame of 65537 bytes",
                text: "é".repeat(1000) + "x".repeat(room - 1999),
                sent: false
            }
        ];
    }

    function test_setTextCountsTheFrameInUtf8Bytes(row) {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        service.setText(row.text, null);
        compare(Backend.calls.length, row.sent ? 1 : 0);
        compare(service.lastRefusal?.text ?? "", row.sent ? "" : "Too long to copy through axon");
    }

    function test_setTextReportsOkToItsCaller() {
        const service = make();
        frame(service, "ok", stub(5, 1, null));
        let result = null;
        service.setText("hello", (ok, reason) => result = [ok, reason]);
        Backend.calls[0].done({
            ok: true,
            result: null
        });
        compare(result, [true, ""]);
        compare(service.lastRefusal, null);
    }

    function test_noMethodCallOnLoad() {
        const service = make();
        frame(service, "ok", stub(5, 1, "3"));
        wait(0);
        compare(Backend.calls, []);
        compare(Backend.attachments, ["+clipboard"]);
    }

    function test_unparseableFrameLogsOnlyItsLength() {
        const component = Qt.createComponent(Qt.resolvedUrl("../../services/Backend.qml"));
        compare(component.status, Component.Ready, component.errorString());
        const logged = [];
        const backend = createTemporaryObject(component, tc, {
            _writeError: text => logged.push(text)
        });
        let socket = null;
        for (let index = 0; index < backend.data.length; index++) {
            if (backend.data[index].connectRequests !== undefined)
                socket = backend.data[index];
        }
        verify(socket !== null);
        tryCompare(socket, "connectRequests", 1, 1000);
        socket.accept();
        socket.serverSends({
            t: "hello",
            proto: 1,
            server: "axond test",
            instance: "i1"
        });
        verify(backend.up);
        const secret = "{\"t\":\"snapshot\",\"topic\":\"clipboard\",\"data\":{\"latest\":{\"preview\":\"hunter2";
        socket.parser.read(secret);
        compare(logged, ["unparseable frame of " + secret.length + " characters"]);
    }
}
