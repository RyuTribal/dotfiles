.pragma library

// `calendar` topic frames for the calendar suites, in the engine's wire shape (topic.rs): feed them
// to a facade with `service.topic._apply(Frames.frame(...))`, as tst_clipboard_service.qml does.
// Every title and name here is invented.

let rev = 0;

function data(overrides) {
    return Object.assign({
        day: "2026-12-03",
        zone: "Europe/Stockholm",
        occurrences: { rev: 1, count: 0 },
        undated: { rev: 1, count: 0 },
        matches: { rev: 1, count: 0 },
        today: [],
        today_more: 0,
        upcoming: [],
        undated_head: { open: 0, first: [] },
        feeds: [],
        reminders: { muted: false, default_min: 10 }
    }, overrides ?? {});
}

// A Row; `id` "<event>:<key>" also sets `event` unless it is given.
function row(fields) {
    const id = fields?.id ?? "1:0";
    return Object.assign({
        id: id,
        rev: 1,
        event: id.split(":")[0],
        source: "local",
        title: "Invented item",
        start_at: null,
        end_at: null,
        all_day: false,
        done_at: null,
        repeats: false,
        reminder: false,
        reminded: false,
        feed: null
    }, fields ?? {});
}

function feed(fields) {
    return Object.assign({
        id: "work",
        rev: 1,
        label: "Invented work",
        color: null,
        slot: 0,
        status: "ok",
        fetched_at: null,
        checked_at: null,
        error: null,
        events: 0,
        skipped: 0,
        unknown_zones: 0
    }, fields ?? {});
}

// A snapshot frame; each one carries a newer rev than the last, so a topic always applies it.
function frame(status, payload, error) {
    rev += 1;
    return {
        t: "snapshot",
        topic: "calendar",
        rev: rev,
        status: status,
        source: "live",
        observed_at: payload === null ? null : 900000,
        error: error ?? null,
        data: payload
    };
}
