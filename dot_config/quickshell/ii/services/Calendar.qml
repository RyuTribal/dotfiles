pragma Singleton
pragma ComponentBehavior: Bound

import "backend.js" as BackendHelpers
import "calendar.js" as CalendarText
import qs
import QtQuick
import Quickshell

/**
 * The calendar engine for the shell's views: everything from one `calendar` topic, the lazy lists
 * through calendar.list while a view shows them, and the fifteen calls. Each call answers its `done`
 * with one outcome, `{ok: true, result}` or `{ok: false, code, reason, field, text}`, `field` the
 * argument an invalid_args refusal names or ""; a refusal is also kept as
 * `lastRefusal`. Nothing is called before a view asks.
 */
Singleton {
    id: root

    readonly property BackendTopic topic: BackendTopic {
        name: "calendar"
        onSnapshot: data => root._take(data)
    }

    readonly property string status: topic.status
    readonly property bool hasData: topic.hasData
    readonly property string statusLine: CalendarText.statusLine(topic.status, topic.errorCode, topic.errorMessage, topic.hasData, topic.knownAt, Backend.up, ms => CalendarText.timeText(ms), Translation.tr)

    readonly property string day: _data?.day ?? ""
    readonly property string zone: _data?.zone ?? ""
    readonly property var today: _rows.today.rows
    readonly property int todayMore: _data?.today_more ?? 0
    readonly property var upcoming: _rows.upcoming.rows
    readonly property var undatedHead: ({
            open: root._data?.undated_head.open ?? 0,
            first: root._rows.head.rows
        })
    readonly property var feeds: _rows.feeds.rows
    readonly property bool muted: _data?.reminders.muted ?? false
    readonly property int defaultReminderMin: _data?.reminders.default_min ?? -1
    readonly property var occurrencesRev: _data?.occurrences.rev ?? null
    readonly property var undatedRev: _data?.undated.rev ?? null
    readonly property var matchesRev: _data?.matches.rev ?? null

    // The views' switches: each list asks calendar.list only while its switch is on.
    // The three pages (PeriodPager) of the top menu's Calendar tab and of the window's shown view, by
    // page: CalendarText.rangeOf(view, day) of each page's period, null for none and for all while the
    // view does not show. Lists of their own, so no view moves another's range; a turn moves pages, so
    // each list keeps its period and only a page given a new one asks again.
    property var tabRanges: [null, null, null]
    property var windowPageRanges: [null, null, null]
    // The window's pages take every page of rows, but the Agenda's, which asks for more as it is read.
    property bool windowPagesWhole: true
    property bool undatedShown: false
    property string matchQuery: ""

    property var lastRefusal: null // {text, at}
    property var undoOffer: null // CalendarText.undoOffer(...)

    // openAt's request (M4): the window shows requestedDay at requestedHour each time openSeq moves.
    property string requestedDay: ""
    property int requestedHour: -1
    property int openSeq: 0

    property var _data: null
    readonly property var _noRows: ({
            rows: [],
            index: ({})
        })
    property var _rows: ({
            today: _noRows,
            upcoming: _noRows,
            head: _noRows,
            feeds: _noRows
        })

    readonly property list<PageList> tabMonths: [
        PageList {
            range: root.tabRanges[0]
        },
        PageList {
            range: root.tabRanges[1]
        },
        PageList {
            range: root.tabRanges[2]
        }
    ]
    readonly property list<PageList> windowPages: [
        PageList {
            range: root.windowPageRanges[0]
            whole: root.windowPagesWhole
        },
        PageList {
            range: root.windowPageRanges[1]
            whole: root.windowPagesWhole
        },
        PageList {
            range: root.windowPageRanges[2]
            whole: root.windowPagesWhole
        }
    ]

    // A page's list. A month grid counts every row of a day and a week draws every one, so a whole list
    // takes every page. Its range is read as two numbers, so a new ranges array that keeps the page's
    // period asks nothing again. Its rows are the range's answer (`known`) once a reply for the range
    // has come and the last request was answered.
    component PageList: BackendList {
        property var range: null
        property bool whole: true
        readonly property double from: range?.from ?? -1
        readonly property double to: range?.to ?? -1
        readonly property bool known: errorCode === "" && answered === from + "/" + to
        property string answered: ""

        method: "calendar.list"
        collection: "occurrences"
        args: from < 0 ? ({}) : ({
                from: from,
                to: to
            })
        collectionRev: root.occurrencesRev
        active: from >= 0
        onItemsChanged: {
            answered = from + "/" + to;
            if (whole && items.length < total)
                Qt.callLater(fetchMore);
        }
    }

    readonly property BackendList undatedOpen: BackendList {
        method: "calendar.list"
        collection: "undated"
        args: ({
                done: false
            })
        collectionRev: root.undatedRev
        active: root.undatedShown
    }

    readonly property BackendList undatedDone: BackendList {
        method: "calendar.list"
        collection: "undated"
        args: ({
                done: true
            })
        collectionRev: root.undatedRev
        active: root.undatedShown
    }

    readonly property BackendList matches: BackendList {
        method: "calendar.list"
        collection: "matches"
        args: ({
                query: CalendarText.clampQuery(root.matchQuery)
            })
        collectionRev: root.matchesRev
        active: root.matchQuery !== ""
        onItemsChanged: root._matchesCurrent = root.matchQuery !== ""
    }

    // The matches of matchQuery alone: empty from the moment the query changes or the search closes
    // until the engine answers the new query, so another query's matches never show.
    readonly property var matchRows: _matchesCurrent ? matches.items : []
    property bool _matchesCurrent: false
    onMatchQueryChanged: _matchesCurrent = false

    function get(id, done) {
        _call("calendar.get", {
            id: id
        }, done);
    }

    function parse(text, done) {
        _call("calendar.parse", {
            text: text
        }, done);
    }

    function add(fields, done) {
        _call("calendar.add", fields, done);
    }

    function addUndated(title, done) {
        add({
            title: title
        }, done);
    }

    // `reminders` left undefined keeps the engine's default; [] adds without a reminder.
    function quickAdd(text, reminders, done) {
        const args = {
            text: text
        };
        if (reminders !== undefined)
            args.reminders = reminders;
        _call("calendar.quick_add", args, done);
    }

    // `scope` null updates an event that does not repeat; a field left out keeps its value, null clears it.
    function update(id, scope, fields, done) {
        const args = {
            id: id
        };
        if (scope !== null && scope !== undefined)
            args.scope = scope;
        _call("calendar.update", Object.assign(args, fields), done);
    }

    function setDone(id, done, cb) {
        _call("calendar.set_done", {
            id: id,
            done: done
        }, cb);
    }

    // Ticks an open row or unticks a done one; a tick offers Undo.
    function tick(row, cb) {
        const id = row.id;
        const title = row.title;
        const done = row.done_at === null;
        setDone(id, done, outcome => {
            if (outcome.ok && done)
                root.undoOffer = CalendarText.undoOffer("tick", {
                    id: id,
                    title: title
                }, Backend.now, Translation.tr);
            cb?.(outcome);
        });
    }

    // Gives `row` the date fields of `fields` (a day or times); Undo puts back the ones it had.
    function giveDay(row, fields, cb) {
        const id = row.id;
        const title = row.title;
        const previous = CalendarText.dateFieldsOf(row);
        update(id, null, fields, outcome => {
            if (outcome.ok)
                root.undoOffer = CalendarText.undoOffer("day", {
                    id: outcome.result?.id ?? id,
                    title: title,
                    date: fields.date ?? fields.start_at,
                    previous: previous
                }, Backend.now, Translation.tr);
            cb?.(outcome);
        });
    }

    // `scope` "event" or "occurrence"; a delete offers Undo.
    function remove(row, scope, cb) {
        const id = row.id;
        const title = row.title;
        const series = scope === "event" && row.repeats;
        _call("calendar.delete", {
            id: id,
            scope: scope
        }, outcome => {
            if (outcome.ok)
                root.undoOffer = CalendarText.undoOffer("delete", {
                    id: id,
                    title: title,
                    scope: scope,
                    series: series,
                    undo: outcome.result.undo
                }, Backend.now, Translation.tr);
            cb?.(outcome);
        });
    }

    function restore(undo, cb) {
        _call("calendar.restore", {
            undo: undo
        }, cb);
    }

    function snooze(id, minutes, cb) {
        _call("calendar.snooze", {
            id: id,
            minutes: minutes
        }, cb);
    }

    function setMuted(muted, cb) {
        _call("calendar.set_muted", {
            muted: muted
        }, cb);
    }

    // `feed` null checks every calendar now.
    function refresh(feed, cb) {
        _call("calendar.refresh", feed ? {
            feed: feed
        } : {}, cb);
    }

    // `clipboardId` "" when the link was typed, not pasted.
    function subscribe(name, link, clipboardId, cb) {
        const args = {
            name: name,
            link: link
        };
        if (clipboardId)
            args.clipboard_id = clipboardId;
        _call("calendar.subscribe", args, cb);
    }

    function unsubscribe(feed, cb) {
        _call("calendar.unsubscribe", {
            feed: feed,
            confirm: true
        }, cb);
    }

    function rename(feed, name, cb) {
        _call("calendar.rename", {
            feed: feed,
            name: name
        }, cb);
    }

    function undo(cb) {
        const offer = undoOffer;
        if (offer === null)
            return;
        undoOffer = null;
        const call = CalendarText.undoCall(offer);
        _call(call.method, call.args, cb);
    }

    function dismissUndo() {
        undoOffer = null;
    }

    // `day` "YYYY-MM-DD" or "" for today; `hour` 0..23, or -1 for none.
    function openAt(day, hour) {
        requestedDay = day;
        requestedHour = hour;
        openSeq += 1;
        GlobalStates.topMenuOpen = false;
        GlobalStates.calendarOpen = true;
    }

    function _take(data) {
        const rows = _rows;
        _rows = {
            today: BackendHelpers.reuseRows(rows.today.index, data.today),
            upcoming: BackendHelpers.reuseRows(rows.upcoming.index, data.upcoming),
            head: BackendHelpers.reuseRows(rows.head.index, data.undated_head.first),
            feeds: BackendHelpers.reuseRows(rows.feeds.index, data.feeds)
        };
        _data = data;
    }

    function _call(method, args, done) {
        if (!BackendHelpers.fitsOneFrame(method, args)) {
            _answer({
                ok: false,
                error: {
                    code: "frame_too_large",
                    message: ""
                }
            }, done);
            return;
        }
        Backend.call(method, args, reply => root._answer(reply, done));
    }

    function _answer(reply, done) {
        if (reply.ok) {
            done?.({
                ok: true,
                result: reply.result ?? null
            });
            return;
        }
        const code = reply.error?.code ?? "internal";
        const reason = reply.error?.details?.reason ?? "";
        const field = reply.error?.details?.field ?? "";
        const text = CalendarText.refusalText(code, reason, reply.error?.message ?? "", Translation.tr);
        lastRefusal = {
            text: text,
            at: Backend.now
        };
        done?.({
            ok: false,
            code: code,
            reason: reason,
            field: field,
            text: text
        });
    }
}
