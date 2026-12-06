import "../../services/backend.js" as BackendHelpers
import "../../services/calendar.js" as CalendarText
import "../../services/clipboard.js" as ClipboardText
import "../../modules/calendar/calendar_layout.js" as CalendarLayout
import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs
import qs.services

// The real services/Calendar.qml over the stand-in Backend of fakes/Backend.qml: the topic's reads,
// the four lazy lists through calendar.list, the fifteen calls with their exact args, refusals, the
// status line, the Undo offers and the pure helpers of calendar.js. backend_tests.sh copies Calendar.qml
// without its `pragma Singleton` line as CalendarService into calendar_root, so each test makes its own
// instance, and runs this suite with TZ=Europe/Stockholm (the ranges cross the October clock change).
// Time is Backend.now, which each test sets. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "CalendarService"

    readonly property string plantedLink: "https://feeds.invalid/axon-c16-secret-link/basic.ics"

    Component {
        id: serviceComponent
        CalendarService {}
    }

    function init() {
        Backend.calls = [];
        Backend.attachments = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = 1795993200000;
        Backend.downSince = 0;
        GlobalStates.topMenuOpen = false;
        GlobalStates.calendarOpen = false;
    }

    function make() {
        return createTemporaryObject(serviceComponent, tc);
    }

    function feedFrame(service, status, payload, error) {
        service.topic._apply(Frames.frame(status, payload, error));
    }

    function listCalls() {
        return Backend.calls.filter(call => call.method === "calendar.list");
    }

    function answerList(call, collectionRev, items) {
        call.done({
            ok: true,
            result: {
                rev: collectionRev,
                total: items.length,
                offset: call.args.offset,
                next: null,
                items: items
            }
        });
    }

    function answer(call, result) {
        call.done({
            ok: true,
            result: result
        });
    }

    function refuse(call, code, message, reason, field) {
        const error = {
            code: code,
            message: message
        };
        if (reason !== undefined)
            error.details = {
                reason: reason
            };
        if (field !== undefined)
            error.details = {
                field: field
            };
        call.done({
            ok: false,
            error: error
        });
    }

    function lastCall() {
        return Backend.calls[Backend.calls.length - 1];
    }

    function test_statusAndStubsFromTheTopic() {
        const service = make();
        const dentist = Frames.row({
            id: "14:1796288400000",
            title: "Invented dentist",
            start_at: 1796288400000,
            end_at: 1796292000000,
            reminder: true
        });
        const gym = Frames.row({
            id: "15:0",
            title: "Invented gym",
            start_at: 1796374800000,
            end_at: 1796378400000
        });
        const head = {
            id: "9:0",
            rev: 4,
            event: "9",
            title: "Invented errand"
        };
        const work = Frames.feed({
            id: "work",
            slot: 3,
            status: "stale"
        });
        feedFrame(service, "ok", Frames.data({
            day: "2026-12-03",
            zone: "Europe/Stockholm",
            occurrences: {
                rev: 7,
                count: 12
            },
            undated: {
                rev: 8,
                count: 3
            },
            matches: {
                rev: 9,
                count: 0
            },
            today: [dentist],
            today_more: 2,
            upcoming: [gym],
            undated_head: {
                open: 6,
                first: [head]
            },
            feeds: [work],
            reminders: {
                muted: true,
                default_min: 15
            }
        }));
        compare(service.status, "ok");
        compare(service.hasData, true);
        compare(service.day, "2026-12-03");
        compare(service.zone, "Europe/Stockholm");
        compare(service.today, [dentist]);
        compare(service.todayMore, 2);
        compare(service.upcoming, [gym]);
        compare(service.undatedHead, {
            open: 6,
            first: [head]
        });
        compare(service.feeds, [work]);
        compare(service.muted, true);
        compare(service.defaultReminderMin, 15);
        compare(service.occurrencesRev, 7);
        compare(service.undatedRev, 8);
        compare(service.matchesRev, 9);

        const kept = service.today[0];
        const moved = Frames.row(Object.assign({}, dentist, {
            rev: 2,
            title: "Invented dentist, moved"
        }));
        feedFrame(service, "ok", Frames.data({
            today: [dentist],
            upcoming: [gym]
        }));
        verify(service.today[0] === kept, "a row whose rev holds keeps its object");
        feedFrame(service, "ok", Frames.data({
            today: [moved]
        }));
        compare(service.today[0].title, "Invented dentist, moved");
        compare(service.upcoming, []);
        compare(service.muted, false);
    }

    function test_nothingBeforeTheFirstFrame() {
        const service = make();
        compare(service.status, "waiting");
        compare(service.hasData, false);
        compare(service.day, "");
        compare(service.zone, "");
        compare(service.today, []);
        compare(service.todayMore, 0);
        compare(service.upcoming, []);
        compare(service.undatedHead, {
            open: 0,
            first: []
        });
        compare(service.feeds, []);
        compare(service.muted, false);
        compare(service.occurrencesRev, null);
        compare(service.undatedRev, null);
        compare(service.matchesRev, null);
        compare(service.windowPages.map(list => list.items), [[], [], []]);
        compare(service.undatedOpen.items, []);
        compare(service.undatedDone.items, []);
        compare(service.matches.items, []);
        compare(service.undoOffer, null);
        compare(service.lastRefusal, null);
        wait(0);
        compare(Backend.calls, []);
    }

    // The expected bounds are local midnights in Europe/Stockholm, computed outside QML (Python's
    // zoneinfo): the DST rows hold one 25-hour day (2026-10-25).
    function test_occurrencesListAsksItsRange_data() {
        return [
            {
                tag: "week of Thu 2026-12-03: Mon 30/11 to Mon 07/12",
                view: "week",
                day: "2026-12-03",
                from: 1795993200000,
                to: 1796598000000
            },
            {
                tag: "month of 2026-12: the 42 days from Mon 30/11",
                view: "month",
                day: "2026-12-03",
                from: 1795993200000,
                to: 1799622000000
            },
            {
                tag: "agenda from 2026-12-03: 90 days",
                view: "agenda",
                day: "2026-12-03",
                from: 1796252400000,
                to: 1804028400000
            },
            {
                tag: "week of Sun 2026-10-25, the clock change: 169 hours",
                view: "week",
                day: "2026-10-25",
                from: 1792360800000,
                to: 1792969200000
            },
            {
                tag: "month of 2026-10, across the change",
                view: "month",
                day: "2026-10-25",
                from: 1790546400000,
                to: 1794178800000
            },
            {
                tag: "agenda from 2026-10-01, across the change",
                view: "agenda",
                day: "2026-10-01",
                from: 1790805600000,
                to: 1798585200000
            }
        ];
    }

    function test_occurrencesListAsksItsRange(row) {
        verify(new Date(2026, 9, 25, 12).getTimezoneOffset() === -60 && new Date(2026, 9, 24, 12).getTimezoneOffset() === -120, "this suite runs with TZ=Europe/Stockholm");
        const range = CalendarText.rangeOf(row.view, row.day);
        compare(range, {
            from: row.from,
            to: row.to
        });
        if (row.view === "month") {
            const first = new Date(row.from);
            compare(CalendarLayout.getCalendarLayout(new Date(...row.day.split("-").map((part, index) => Number(part) - (index === 1 ? 1 : 0))), false)[0][0].day, first.getDate());
        }

        const service = make();
        feedFrame(service, "ok", Frames.data({
            occurrences: {
                rev: 4,
                count: 1
            }
        }));
        wait(0);
        compare(listCalls().length, 0);
        service.windowPageRanges = [null, range, null];
        tryCompare(Backend.calls, "length", 1);
        compare(listCalls()[0].args, {
            collection: "occurrences",
            offset: 0,
            limit: 100,
            from: row.from,
            to: row.to
        });
        const chip = Frames.row({
            id: "3:" + row.from,
            title: "Invented standup",
            start_at: row.from,
            end_at: row.from + 1800000
        });
        answerList(listCalls()[0], 4, [chip]);
        compare(service.windowPages[1].items.map(item => item.id), [chip.id]);

        service.windowPageRanges = [null, null, null];
        wait(0);
        compare(listCalls().length, 1);
    }

    function test_undatedOpenAndDoneLists() {
        const service = make();
        feedFrame(service, "ok", Frames.data({
            undated: {
                rev: 5,
                count: 3
            }
        }));
        wait(0);
        compare(listCalls().length, 0);
        service.undatedShown = true;
        tryCompare(Backend.calls, "length", 2);
        const open = listCalls().find(call => call.args.done === false);
        const done = listCalls().find(call => call.args.done === true);
        compare(open.args, {
            collection: "undated",
            offset: 0,
            limit: 100,
            done: false
        });
        compare(done.args, {
            collection: "undated",
            offset: 0,
            limit: 100,
            done: true
        });
        answerList(open, 5, [Frames.row({
                id: "21:0",
                title: "Invented open one"
            }), Frames.row({
                id: "22:0",
                title: "Invented open two"
            })]);
        answerList(done, 5, [Frames.row({
                id: "20:0",
                title: "Invented done one",
                done_at: 1795990000000
            })]);
        compare(service.undatedOpen.items.map(item => item.id), ["21:0", "22:0"]);
        compare(service.undatedDone.items.map(item => item.id), ["20:0"]);
        service.undatedShown = false;
        feedFrame(service, "ok", Frames.data({
            undated: {
                rev: 6,
                count: 3
            }
        }));
        wait(0);
        compare(listCalls().length, 2);
    }

    function test_revMoveRefetchesPageZero() {
        const service = make();
        feedFrame(service, "ok", Frames.data({
            undated: {
                rev: 5,
                count: 1
            },
            occurrences: {
                rev: 3,
                count: 0
            }
        }));
        service.undatedShown = true;
        service.windowPageRanges = [null, CalendarText.rangeOf("week", "2026-12-03"), null];
        tryCompare(Backend.calls, "length", 3);
        for (const call of listCalls())
            answerList(call, call.args.collection === "undated" ? 5 : 3, []);
        feedFrame(service, "ok", Frames.data({
            undated: {
                rev: 6,
                count: 2
            },
            occurrences: {
                rev: 3,
                count: 0
            }
        }));
        tryCompare(Backend.calls, "length", 5);
        const again = listCalls().slice(3);
        compare(again.map(call => [call.args.collection, call.args.offset, call.args.done]), [["undated", 0, false], ["undated", 0, true]]);
        answerList(again[0], 6, [Frames.row({
                id: "30:0",
                title: "Invented new item"
            })]);
        compare(service.undatedOpen.items.map(item => item.id), ["30:0"]);
        feedFrame(service, "ok", Frames.data({
            undated: {
                rev: 6,
                count: 2
            },
            occurrences: {
                rev: 4,
                count: 1
            }
        }));
        tryCompare(Backend.calls, "length", 6);
        compare(lastCall().args.collection, "occurrences");
        compare(lastCall().args.offset, 0);
    }

    function test_callsSendExactArgs_data() {
        return [
            {
                tag: "get",
                fn: "get",
                params: ["14:1796288400000"],
                method: "calendar.get",
                args: {
                    id: "14:1796288400000"
                }
            },
            {
                tag: "parse",
                fn: "parse",
                params: ["tomorrow 14:00 Invented dentist"],
                method: "calendar.parse",
                args: {
                    text: "tomorrow 14:00 Invented dentist"
                }
            },
            {
                tag: "add timed",
                fn: "add",
                params: [
                    {
                        title: "Invented dentist",
                        start_at: 1796288400000,
                        end_at: 1796292000000,
                        tz: "Europe/Stockholm",
                        reminders: [10]
                    }
                ],
                method: "calendar.add",
                args: {
                    title: "Invented dentist",
                    start_at: 1796288400000,
                    end_at: 1796292000000,
                    tz: "Europe/Stockholm",
                    reminders: [10]
                }
            },
            {
                tag: "addUndated is add with only a title (C32)",
                fn: "addUndated",
                params: ["Invented errand"],
                method: "calendar.add",
                args: {
                    title: "Invented errand"
                }
            },
            {
                tag: "quickAdd keeps the default reminder",
                fn: "quickAdd",
                params: ["tomorrow Invented errand", undefined],
                method: "calendar.quick_add",
                args: {
                    text: "tomorrow Invented errand"
                }
            },
            {
                tag: "quickAdd without a reminder",
                fn: "quickAdd",
                params: ["tomorrow Invented errand", []],
                method: "calendar.quick_add",
                args: {
                    text: "tomorrow Invented errand",
                    reminders: []
                }
            },
            {
                tag: "update without a scope",
                fn: "update",
                params: ["14", null,
                    {
                        title: "Invented dentist at 3"
                    }
                ],
                method: "calendar.update",
                args: {
                    id: "14",
                    title: "Invented dentist at 3"
                }
            },
            {
                tag: "update one occurrence back to undated",
                fn: "update",
                params: ["14:1796288400000", "occurrence",
                    {
                        date: null,
                        start_at: null
                    }
                ],
                method: "calendar.update",
                args: {
                    id: "14:1796288400000",
                    scope: "occurrence",
                    date: null,
                    start_at: null
                }
            },
            {
                tag: "set_done",
                fn: "setDone",
                params: ["21:0", true],
                method: "calendar.set_done",
                args: {
                    id: "21:0",
                    done: true
                }
            },
            {
                tag: "delete",
                fn: "remove",
                params: [Frames.row({
                        id: "14",
                        title: "Invented dentist"
                    }), "event"],
                method: "calendar.delete",
                args: {
                    id: "14",
                    scope: "event"
                }
            },
            {
                tag: "restore",
                fn: "restore",
                params: ["0123456789abcdef0123456789abcdef"],
                method: "calendar.restore",
                args: {
                    undo: "0123456789abcdef0123456789abcdef"
                }
            },
            {
                tag: "snooze",
                fn: "snooze",
                params: ["14:1796288400000", 10],
                method: "calendar.snooze",
                args: {
                    id: "14:1796288400000",
                    minutes: 10
                }
            },
            {
                tag: "refresh every calendar",
                fn: "refresh",
                params: [null],
                method: "calendar.refresh",
                args: {}
            },
            {
                tag: "refresh one calendar",
                fn: "refresh",
                params: ["work"],
                method: "calendar.refresh",
                args: {
                    feed: "work"
                }
            },
            {
                tag: "set_muted",
                fn: "setMuted",
                params: [true],
                method: "calendar.set_muted",
                args: {
                    muted: true
                }
            },
            {
                tag: "unsubscribe confirms",
                fn: "unsubscribe",
                params: ["work"],
                method: "calendar.unsubscribe",
                args: {
                    feed: "work",
                    confirm: true
                }
            },
            {
                tag: "rename",
                fn: "rename",
                params: ["work", "Invented job"],
                method: "calendar.rename",
                args: {
                    feed: "work",
                    name: "Invented job"
                }
            }
        ];
    }

    function test_callsSendExactArgs(row) {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        let outcome = null;
        service[row.fn](...row.params, reply => outcome = reply);
        compare(Backend.calls.length, 1);
        compare(lastCall().method, row.method);
        compare(lastCall().args, row.args);
        if ("id" in row.args)
            compare(typeof lastCall().args.id, "string");
        answer(lastCall(), row.method === "calendar.delete" ? {
            undo: "0123456789abcdef0123456789abcdef"
        } : null);
        compare(outcome.ok, true);
    }

    // subscribe's args are checked by verify only: compare() would print the planted link on a failure.
    function test_callsSendExactArgsSubscribe() {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        service.subscribe("Invented work", tc.plantedLink, "", null);
        service.subscribe("Invented work", tc.plantedLink, "7", null);
        compare(Backend.calls.map(call => call.method), ["calendar.subscribe", "calendar.subscribe"]);
        compare(Object.keys(Backend.calls[0].args).sort(), ["link", "name"]);
        compare(Object.keys(Backend.calls[1].args).sort(), ["clipboard_id", "link", "name"]);
        verify(Backend.calls[0].args.link === tc.plantedLink, "the link is sent as given");
        compare(Backend.calls[0].args.name, "Invented work");
        compare(Backend.calls[1].args.clipboard_id, "7");
    }

    function test_callsSendExactArgsLists() {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        service.windowPageRanges = [null, CalendarText.rangeOf("agenda", "2026-12-03"), null];
        service.undatedShown = true;
        service.matchQuery = "x".repeat(250);
        tryCompare(Backend.calls, "length", 4);
        compare(Backend.calls.map(call => call.method), ["calendar.list", "calendar.list", "calendar.list", "calendar.list"]);
        const byCollection = {};
        for (const call of Backend.calls)
            byCollection[call.args.collection + (call.args.done === undefined ? "" : ":" + call.args.done)] = call.args;
        compare(byCollection["occurrences"], {
            collection: "occurrences",
            offset: 0,
            limit: 100,
            from: 1796252400000,
            to: 1804028400000
        });
        compare(byCollection["undated:false"], {
            collection: "undated",
            offset: 0,
            limit: 100,
            done: false
        });
        compare(byCollection["undated:true"], {
            collection: "undated",
            offset: 0,
            limit: 100,
            done: true
        });
        compare(byCollection["matches"], {
            collection: "matches",
            offset: 0,
            limit: 100,
            query: "x".repeat(200)
        });
    }

    function test_refusalKeepsItsTextAndLeavesNothingBusy_data() {
        return [
            {
                tag: "store full",
                code: "conflict",
                message: "the calendar store is full",
                reason: "store_full",
                text: "the calendar is full"
            },
            {
                tag: "a feed event",
                code: "conflict",
                message: "a feed event is read-only",
                reason: "read_only",
                text: "events of a subscribed calendar are read-only"
            },
            {
                tag: "the engine's own words",
                code: "invalid_args",
                message: "title must be 1 to 1000 characters",
                reason: undefined,
                field: "title",
                text: "title must be 1 to 1000 characters"
            },
            {
                tag: "axon down",
                code: "disconnected",
                message: "axon is not connected",
                reason: undefined,
                text: "Calendar is not running"
            },
            {
                tag: "offline",
                code: "unavailable",
                message: "the machine is offline",
                reason: "offline",
                text: "you are offline"
            }
        ];
    }

    function test_refusalKeepsItsTextAndLeavesNothingBusy(row) {
        const service = make();
        feedFrame(service, "ok", Frames.data({
            undated: {
                rev: 5,
                count: 1
            }
        }));
        const outcomes = [];
        service.add({
            title: "Invented dentist"
        }, outcome => outcomes.push(outcome));
        refuse(lastCall(), row.code, row.message, row.reason, row.field);
        compare(outcomes, [
            {
                ok: false,
                code: row.code,
                reason: row.reason ?? "",
                field: row.field ?? "",
                text: row.text
            }
        ]);
        compare(service.lastRefusal, {
            text: row.text,
            at: 1795993200000
        });

        service.undatedShown = true;
        tryVerify(() => listCalls().length === 2);
        verify(service.undatedOpen.loading);
        refuse(listCalls()[0], row.code, row.message, row.reason);
        refuse(listCalls()[1], row.code, row.message, row.reason);
        compare(service.undatedOpen.loading, false);
        compare(service.undatedDone.loading, false);
        compare(service.undatedOpen.errorCode, row.code);
    }

    function test_refusalOfAnOversizedCallIsLocal() {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        let outcome = null;
        service.add({
            title: "x".repeat(70000)
        }, reply => outcome = reply);
        compare(Backend.calls, []);
        compare(outcome, {
            ok: false,
            code: "frame_too_large",
            reason: "",
            field: "",
            text: "too long to send through axon"
        });
        compare(service.lastRefusal.text, "too long to send through axon");
    }

    function test_statusLinePerOfflineRow_data() {
        const someData = Frames.data();
        return [
            {
                tag: "starting without data",
                status: "starting",
                payload: null,
                error: null,
                up: true,
                line: "Calendar is starting…"
            },
            {
                tag: "starting with data",
                status: "starting",
                payload: someData,
                error: null,
                up: true,
                line: ""
            },
            {
                tag: "ok",
                status: "ok",
                payload: someData,
                error: null,
                up: true,
                line: ""
            },
            {
                tag: "error corrupt_file",
                status: "error",
                payload: someData,
                error: {
                    code: "corrupt_file",
                    message: "calendar.db was damaged; kept as calendar.db.corrupt"
                },
                up: true,
                line: "Calendar reported a problem: the calendar file was damaged and has been set aside. Showing what it last sent."
            },
            {
                tag: "error write_failed",
                status: "error",
                payload: someData,
                error: {
                    code: "write_failed",
                    message: "calendar.db: disk I/O error"
                },
                up: true,
                line: "Calendar reported a problem: a change could not be saved: calendar.db: disk I/O error. Showing what it last sent."
            },
            {
                tag: "error internal",
                status: "error",
                payload: someData,
                error: {
                    code: "internal",
                    message: "the store answered garbage"
                },
                up: true,
                line: "Calendar reported a problem: internal error: the store answered garbage. Showing what it last sent."
            },
            {
                tag: "error internal before any data",
                status: "error",
                payload: null,
                error: {
                    code: "internal",
                    message: "the store answered garbage"
                },
                up: true,
                line: "Calendar reported a problem: internal error: the store answered garbage."
            },
            {
                tag: "failed",
                status: "failed",
                payload: null,
                error: {
                    code: "engine_failed",
                    message: "panicked"
                },
                up: true,
                line: "Calendar engine failed: panicked"
            },
            {
                tag: "unconfigured disabled (calendar off)",
                status: "unconfigured",
                payload: null,
                error: {
                    code: "disabled",
                    message: "calendar is disabled in axon.toml"
                },
                up: true,
                line: "Calendar is off. Turn it on in the axon settings."
            },
            {
                tag: "axon down with data",
                status: "ok",
                payload: someData,
                error: null,
                up: false,
                line: "Calendar is not running. Showing what it last sent."
            },
            {
                tag: "axon down before any data",
                status: "waiting",
                payload: undefined,
                error: null,
                up: false,
                line: "Calendar is not running."
            }
        ];
    }

    function test_statusLinePerOfflineRow(row) {
        const service = make();
        if (row.payload !== undefined)
            feedFrame(service, row.status, row.payload, row.error);
        Backend.up = row.up;
        compare(service.statusLine, row.line);
    }

    function test_statusLineForAnUnknownTopic() {
        const service = make();
        service.topic._unknown();
        compare(service.statusLine, "Calendar reported a problem: this axon has no calendar.");
    }

    function test_fitsOneFrameMovedToBackendJs() {
        compare(typeof BackendHelpers.fitsOneFrame, "function");
        compare(typeof BackendHelpers.utf8Length, "function");
        compare(typeof ClipboardText.fitsOneFrame, "undefined");
        compare(typeof ClipboardText.utf8Length, "undefined");
        compare(BackendHelpers.utf8Length("aé漢😀"), 1 + 2 + 3 + 4);
        const emptyFrame = "{\"t\":\"call\",\"id\":9007199254740991,\"method\":\"calendar.add\",\"args\":{\"title\":\"\"}}";
        const room = 65536 - emptyFrame.length;
        verify(BackendHelpers.fitsOneFrame("calendar.add", {
            title: "x".repeat(room)
        }));
        verify(!BackendHelpers.fitsOneFrame("calendar.add", {
            title: "x".repeat(room + 1)
        }));
    }

    // A warning or a critical line holding the link fails here; backend_tests.sh counts the link in
    // this suite's whole log, every level, and fails the run on a count above 0.
    function test_subscribeNeverLogsItsArgs() {
        failOnWarning(/axon-c16-secret-link/);
        const service = make();
        feedFrame(service, "ok", Frames.data());
        const outcomes = [];
        service.subscribe("Invented work", tc.plantedLink, "7", outcome => outcomes.push(outcome));
        answer(lastCall(), {
            feed: "invented-work"
        });
        service.subscribe("Invented work", tc.plantedLink, "", outcome => outcomes.push(outcome));
        refuse(lastCall(), "fetch_failed", "the server answered 404: the address may have been reset");
        service.subscribe("Invented work", tc.plantedLink + "x".repeat(70000), "", outcome => outcomes.push(outcome));
        compare(outcomes.map(outcome => outcome.ok), [true, false, false]);
        verify(outcomes.every(outcome => JSON.stringify(outcome).indexOf("axon-c16-secret-link") === -1), "no outcome holds the link");
        verify(service.lastRefusal.text.indexOf("axon-c16-secret-link") === -1, "the refusal holds no link");
    }

    function test_noMethodCallOnLoad() {
        const service = make();
        feedFrame(service, "ok", Frames.data({
            occurrences: {
                rev: 3,
                count: 4
            },
            undated: {
                rev: 4,
                count: 2
            },
            matches: {
                rev: 5,
                count: 0
            }
        }));
        wait(0);
        compare(Backend.calls, []);
        compare(Backend.attachments, ["+calendar"]);
    }

    function test_openAtIsTheOneEntryPoint() {
        const service = make();
        GlobalStates.topMenuOpen = true;
        service.openAt("2026-12-05", 14);
        compare([service.requestedDay, service.requestedHour, service.openSeq], ["2026-12-05", 14, 1]);
        compare(GlobalStates.topMenuOpen, false);
        compare(GlobalStates.calendarOpen, true);
        service.openAt("", -1);
        compare([service.requestedDay, service.requestedHour, service.openSeq], ["", -1, 2]);
        compare(Backend.calls, []);
    }

    function test_undoOfADeleteRestoresItsToken() {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        let outcome = null;
        service.remove(Frames.row({
            id: "14",
            title: "Invented dentist"
        }), "event", reply => outcome = reply);
        answer(lastCall(), {
            undo: "0123456789abcdef0123456789abcdef"
        });
        compare(outcome.ok, true);
        compare(service.undoOffer, {
            kind: "delete",
            text: "Deleted \"Invented dentist\".",
            at: 1795993200000,
            expiresAt: 1795993230000,
            undo: "0123456789abcdef0123456789abcdef",
            id: "14",
            previous: null
        });
        service.undo(null);
        compare(service.undoOffer, null);
        compare(lastCall().method, "calendar.restore");
        compare(lastCall().args, {
            undo: "0123456789abcdef0123456789abcdef"
        });
        refuse(lastCall(), "not_found", "the undo has expired", "expired");
        compare(service.lastRefusal.text, "the undo has expired");
        compare(service.undoOffer, null);

        Backend.calls = [];
        service.remove(Frames.row({
            id: "17",
            title: "Invented refused"
        }), "event", null);
        refuse(lastCall(), "conflict", "a feed event is read-only", "read_only");
        compare(service.undoOffer, null);
    }

    function test_deleteLineNamesWhatWasDeleted_data() {
        return [
            {
                tag: "a repeating row, all events",
                row: Frames.row({
                    id: "16:1796288400000",
                    title: "Invented standup",
                    repeats: true
                }),
                scope: "event",
                text: "Deleted all events of \"Invented standup\"."
            },
            {
                tag: "a repeating row, this event only",
                row: Frames.row({
                    id: "16:1796288400000",
                    title: "Invented standup",
                    repeats: true
                }),
                scope: "occurrence",
                text: "Deleted this event of \"Invented standup\"."
            },
            {
                tag: "a row that does not repeat",
                row: Frames.row({
                    id: "14:1796288400000",
                    title: "Invented dentist"
                }),
                scope: "event",
                text: "Deleted \"Invented dentist\"."
            }
        ];
    }

    function test_deleteLineNamesWhatWasDeleted(row) {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        service.remove(row.row, row.scope, null);
        compare(lastCall().method, "calendar.delete");
        compare(lastCall().args, {
            id: row.row.id,
            scope: row.scope
        });
        answer(lastCall(), {
            undo: "fedcba9876543210fedcba9876543210"
        });
        compare(service.undoOffer.text, row.text);
        compare(service.undoOffer.id, row.row.id);
        compare(service.undoOffer.undo, "fedcba9876543210fedcba9876543210");
    }

    function test_undoTickCallsSetDoneFalse() {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        const open = Frames.row({
            id: "21:0",
            title: "Invented errand"
        });
        service.tick(open, null);
        compare(lastCall().args, {
            id: "21:0",
            done: true
        });
        answer(lastCall(), null);
        compare(service.undoOffer, {
            kind: "tick",
            text: "Marked \"Invented errand\" done.",
            at: 1795993200000,
            expiresAt: null,
            undo: null,
            id: "21:0",
            previous: null
        });
        service.undo(null);
        compare(lastCall().method, "calendar.set_done");
        compare(lastCall().args, {
            id: "21:0",
            done: false
        });

        const done = Frames.row({
            id: "22:0",
            title: "Invented done one",
            done_at: 1795990000000
        });
        service.tick(done, null);
        compare(lastCall().args, {
            id: "22:0",
            done: false
        });
        answer(lastCall(), null);
        compare(service.undoOffer, null);
    }

    function test_undoGiveADayRestoresTheOldDate_data() {
        return [
            {
                tag: "an undated item goes back to undated",
                row: Frames.row({
                    id: "21:0",
                    title: "Invented errand"
                }),
                fields: {
                    date: "2026-12-05"
                },
                text: "Moved \"Invented errand\" to Sat, 05/12.",
                previous: {
                    date: null,
                    start_at: null
                }
            },
            {
                tag: "a timed event goes back to its times",
                row: Frames.row({
                    id: "14:1796288400000",
                    title: "Invented %2 plan",
                    start_at: 1796288400000,
                    end_at: 1796292000000
                }),
                fields: {
                    start_at: 1796461200000,
                    end_at: 1796464800000
                },
                text: "Moved \"Invented %2 plan\" to Sat, 05/12.",
                previous: {
                    start_at: 1796288400000,
                    end_at: 1796292000000
                }
            },
            {
                tag: "an all-day event goes back to its days",
                row: Frames.row({
                    id: "15:1796252400000",
                    title: "Invented trip",
                    start_at: 1796252400000,
                    end_at: 1796425200000,
                    all_day: true
                }),
                fields: {
                    date: "2026-12-07",
                    end_date: "2026-12-08"
                },
                text: "Moved \"Invented trip\" to Mon, 07/12.",
                previous: {
                    date: "2026-12-03",
                    end_date: "2026-12-05"
                }
            }
        ];
    }

    function test_undoGiveADayRestoresTheOldDate(row) {
        const service = make();
        feedFrame(service, "ok", Frames.data());
        service.giveDay(row.row, row.fields, null);
        compare(lastCall().method, "calendar.update");
        compare(lastCall().args, Object.assign({
            id: row.row.id
        }, row.fields));
        answer(lastCall(), {
            id: row.row.event
        });
        compare(service.undoOffer.kind, "day");
        compare(service.undoOffer.text, row.text);
        compare(service.undoOffer.expiresAt, null);
        compare(service.undoOffer.previous, row.previous);
        service.undo(null);
        compare(lastCall().method, "calendar.update");
        compare(lastCall().args, Object.assign({
            id: row.row.event
        }, row.previous));
        refuse(lastCall(), "not_found", "no such event");
        compare(service.lastRefusal.text, "no such event");
    }

    function test_undoRemaining() {
        compare(CalendarText.undoRemaining(null, 5000), 0);
        const deleted = CalendarText.undoOffer("delete", {
            id: "14",
            title: "Invented dentist",
            scope: "event",
            undo: "0123456789abcdef0123456789abcdef"
        }, 1000, text => text);
        compare(CalendarText.undoRemaining(deleted, 11000), 20000);
        compare(CalendarText.undoRemaining(deleted, 31000), 0);
        compare(CalendarText.undoRemaining(deleted, 40000), 0);
        const ticked = CalendarText.undoOffer("tick", {
            id: "21:0",
            title: "Invented errand"
        }, 1000, text => text);
        compare(CalendarText.undoRemaining(ticked, 1000000), Infinity);
    }

    function test_checkDateText_data() {
        return [
            {
                tag: "31/02/2026 refused, never 03/03",
                text: "31/02/2026",
                result: {
                    ok: false
                }
            },
            {
                tag: "99/99/9999 refused",
                text: "99/99/9999",
                result: {
                    ok: false
                }
            },
            {
                tag: "29/02/2026 refused, not a leap year",
                text: "29/02/2026",
                result: {
                    ok: false
                }
            },
            {
                tag: "29/02/2028 accepted, a leap year",
                text: "29/02/2028",
                result: {
                    ok: true,
                    date: "2028-02-29"
                }
            },
            {
                tag: "29/02/2000 accepted",
                text: "29/02/2000",
                result: {
                    ok: true,
                    date: "2000-02-29"
                }
            },
            {
                tag: "29/02/1900 refused",
                text: "29/02/1900",
                result: {
                    ok: false
                }
            },
            {
                tag: "31/04/2026 refused",
                text: "31/04/2026",
                result: {
                    ok: false
                }
            },
            {
                tag: "31/12/2026 accepted",
                text: "31/12/2026",
                result: {
                    ok: true,
                    date: "2026-12-31"
                }
            },
            {
                tag: "00/01/2026 refused",
                text: "00/01/2026",
                result: {
                    ok: false
                }
            },
            {
                tag: "05/13/2026 refused",
                text: "05/13/2026",
                result: {
                    ok: false
                }
            },
            {
                tag: "3/12/2026, the wrong shape",
                text: "3/12/2026",
                result: {
                    ok: false
                }
            },
            {
                tag: "2026-12-03, the wrong shape",
                text: "2026-12-03",
                result: {
                    ok: false
                }
            },
            {
                tag: "empty",
                text: "",
                result: {
                    ok: false
                }
            }
        ];
    }

    function test_checkDateText(row) {
        compare(CalendarText.checkDateText(row.text), row.result);
    }

    // The table of options.json feed_slots (the design's look stage), each role a colour the real
    // Appearance.qml declares.
    function test_slotStyleTable() {
        const expected = [["m3tertiary", "m3tertiary", "m3onTertiary", "circle"], ["m3secondary", "m3secondary", "m3onSecondary", "square"], ["m3tertiaryFixed", "m3tertiaryFixed", "m3onTertiaryFixed", "change_history"], ["m3secondaryFixed", "m3secondaryFixed", "m3onSecondaryFixed", "diamond"], ["m3inverseSurface", "m3inverseSurface", "m3inverseOnSurface", "hexagon"], ["m3tertiary", "m3surfaceContainerHigh", "m3onSurface", "pentagon"], ["m3secondary", "m3surfaceContainerHigh", "m3onSurface", "star"], ["m3onSurfaceVariant", "m3surfaceContainerHigh", "m3onSurface", "bookmark"]];
        for (let slot = 0; slot < 8; slot++) {
            const style = CalendarText.slotStyle(slot);
            compare([style.role, style.fill, style.on, style.glyph], expected[slot], "slot " + slot);
        }
        compare(CalendarText.slotStyle(9), CalendarText.slotStyle(1));
        const request = new XMLHttpRequest();
        request.open("GET", Qt.resolvedUrl("../../modules/common/Appearance.qml"), false);
        request.send();
        verify(request.responseText.length > 0, "Appearance.qml is readable");
        for (const row of expected) {
            for (const role of row.slice(0, 3))
                verify(new RegExp("property color " + role + ":").test(request.responseText), role + " is an Appearance colour");
        }
    }

    function test_countdownText_data() {
        const now = new Date(2026, 11, 3, 10, 0).getTime();
        return [
            {
                tag: "in 30 min",
                now: now,
                start: new Date(2026, 11, 3, 10, 30).getTime(),
                allDay: false,
                text: "in 30 min"
            },
            {
                tag: "29 s ahead counts as a minute",
                now: now,
                start: now + 29000,
                allDay: false,
                text: "in 1 min"
            },
            {
                tag: "in 2 h 5 min",
                now: now,
                start: new Date(2026, 11, 3, 12, 5).getTime(),
                allDay: false,
                text: "in 2 h 5 min"
            },
            {
                tag: "tomorrow, 09:00",
                now: now,
                start: new Date(2026, 11, 4, 9, 0).getTime(),
                allDay: false,
                text: "tomorrow, 09:00"
            },
            {
                tag: "under an hour past midnight stays in minutes",
                now: new Date(2026, 11, 3, 23, 50).getTime(),
                start: new Date(2026, 11, 4, 0, 30).getTime(),
                allDay: false,
                text: "in 40 min"
            },
            {
                tag: "after tomorrow, its day and time",
                now: now,
                start: new Date(2026, 11, 5, 14, 0).getTime(),
                allDay: false,
                text: "Sat, 05/12, 14:00"
            },
            {
                tag: "started",
                now: now,
                start: now - 60000,
                allDay: false,
                text: "now"
            },
            {
                tag: "all day tomorrow",
                now: now,
                start: new Date(2026, 11, 4).getTime(),
                allDay: true,
                text: "tomorrow"
            },
            {
                tag: "all day later",
                now: now,
                start: new Date(2026, 11, 7).getTime(),
                allDay: true,
                text: "Mon, 07/12"
            }
        ];
    }

    function test_countdownText(row) {
        compare(CalendarText.countdownText(row.start, row.now, text => text, row.allDay), row.text);
    }

    function test_feedStatusText_data() {
        const fetchedAt = new Date(2026, 11, 3, 14, 2).getTime();
        return [
            {
                tag: "ok",
                feed: Frames.feed({
                    status: "ok",
                    fetched_at: fetchedAt
                }),
                text: ""
            },
            {
                tag: "offline",
                feed: Frames.feed({
                    status: "offline",
                    fetched_at: fetchedAt
                }),
                text: "Invented work is offline. Showing its events as of 14:02."
            },
            {
                tag: "offline, never fetched",
                feed: Frames.feed({
                    status: "offline"
                }),
                text: "Invented work is offline."
            },
            {
                tag: "error fetch_failed",
                feed: Frames.feed({
                    status: "error",
                    fetched_at: fetchedAt,
                    error: {
                        code: "fetch_failed",
                        message: "the server answered 404: the address may have been reset"
                    }
                }),
                text: "Invented work: the server answered 404: the address may have been reset. Showing its events as of 14:02."
            },
            {
                tag: "error too_complex",
                feed: Frames.feed({
                    label: "Invented 50%2 club",
                    status: "error",
                    fetched_at: fetchedAt,
                    error: {
                        code: "bad_reply",
                        message: "the feed is too complex to read in time",
                        details: {
                            reason: "too_complex"
                        }
                    }
                }),
                text: "Invented 50%2 club: the calendar is too complex to read in time. Showing its events as of 14:02."
            },
            {
                tag: "unconfigured placeholder",
                feed: Frames.feed({
                    status: "unconfigured",
                    error: {
                        code: "placeholder_secret",
                        message: "the address for work in /x/calendar-feeds.toml is still the placeholder"
                    }
                }),
                text: "Invented work: its link is still the placeholder."
            }
        ];
    }

    function test_feedStatusText(row) {
        compare(CalendarText.feedStatusText(row.feed, ms => CalendarText.timeText(ms), text => text), row.text);
    }

    function test_dayHelpers() {
        compare(CalendarText.timeText(new Date(2026, 11, 3, 9, 5).getTime()), "09:05");
        compare(CalendarText.dateText("2026-12-03"), "Thu, 03/12");
        compare(CalendarText.dateText(new Date(2026, 11, 3, 23, 59).getTime()), "Thu, 03/12");
        compare(CalendarText.dayOf(new Date(2026, 9, 25, 23, 30).getTime()), "2026-10-25");
        compare(["2026-12-03", "2026-01-01", "2027-01-01", "2021-01-03", "2026-12-28", "2027-01-04"].map(CalendarText.weekNumber), [49, 1, 53, 53, 53, 1]);
        compare(CalendarText.clampQuery("x".repeat(250)).length, 200);
        const faces = [...CalendarText.clampQuery("😀".repeat(250))];
        compare(faces.length, 200);
        verify(faces.every(face => face === "😀"), "no character is cut in half");
        compare(CalendarText.rowOf(Frames.row({
            id: "14:1796288400000",
            title: "Invented dentist",
            start_at: new Date(2026, 11, 4, 14, 0).getTime(),
            end_at: new Date(2026, 11, 4, 15, 0).getTime()
        })).type, "Fri, 04/12 14:00");
        compare(CalendarText.rowOf(Frames.row({
            title: "Invented errand"
        })).name, "Invented errand");
    }

    function test_datedPreviewText() {
        const tr = text => text;
        const allDay = {
            title: "Invented trip",
            date: "2026-12-04",
            time: null
        };
        const timed = {
            title: "Invented dentist",
            date: "2026-12-04",
            time: "14:00"
        };
        compare(CalendarText.datedPreviewText(allDay, 10, "09:00", tr), "Invented trip, Fri, 04/12, all day. Reminder at 09:00 on the day.");
        compare(CalendarText.datedPreviewText(allDay, 10, "", tr), "Invented trip, Fri, 04/12, all day.");
        compare(CalendarText.datedPreviewText(allDay, -1, "09:00", tr), "Invented trip, Fri, 04/12, all day. No reminder.");
        compare(CalendarText.datedPreviewText(timed, 10, "09:00", tr), "Invented dentist, Fri, 04/12 at 14:00. Reminder 10 min before.");
        compare(CalendarText.datedPreviewText(timed, -1, "", tr), "Invented dentist, Fri, 04/12 at 14:00. No reminder.");
    }
}
