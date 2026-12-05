.pragma library

.import "backend.js" as BackendHelpers

// Pure helpers of the calendar facade (Calendar.qml) and its views. Every time is an absolute ms
// value placed in the shell's own zone; day arithmetic goes through new Date(y, m, d) on civil parts,
// so a 23 or 25 hour day around a clock change stays one day.

const MINUTE_MS = 60 * 1000;
const DAY_MS = 24 * 60 * MINUTE_MS;
// The engine's QUERY_MAX_CHARS (lib.rs), counted in characters as calendar.list counts them.
const QUERY_MAX_CHARS = 200;
// How long calendar.delete's undo token lives (the engine's UNDO_KEEP).
const UNDO_KEEP_MS = 30 * 1000;
const SHORT_WEEKDAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
// Feed slots 0 to 7 (the topic's FeedRow.slot): `role` is the slot's mark colour (dot, glyph, edge),
// `fill` a chip's background and `on` its text, each an Appearance.m3colors key; slots 5 to 7 are
// outlined, so their fill differs from their role. `glyph` is a Material Symbols name.
const SLOTS = [
    { role: "m3tertiary", fill: "m3tertiary", on: "m3onTertiary", glyph: "circle" },
    { role: "m3secondary", fill: "m3secondary", on: "m3onSecondary", glyph: "square" },
    { role: "m3tertiaryFixed", fill: "m3tertiaryFixed", on: "m3onTertiaryFixed", glyph: "change_history" },
    { role: "m3secondaryFixed", fill: "m3secondaryFixed", on: "m3onSecondaryFixed", glyph: "diamond" },
    { role: "m3inverseSurface", fill: "m3inverseSurface", on: "m3inverseOnSurface", glyph: "hexagon" },
    { role: "m3tertiary", fill: "m3surfaceContainerHigh", on: "m3onSurface", glyph: "pentagon" },
    { role: "m3secondary", fill: "m3surfaceContainerHigh", on: "m3onSurface", glyph: "star" },
    { role: "m3onSurfaceVariant", fill: "m3surfaceContainerHigh", on: "m3onSurface", glyph: "bookmark" }
];

// Fills %1..%n in one pass, so a title holding "%2" is never filled in turn, as chained arg() would.
function fill(template, values) {
    return template.replace(/%(\d)/g, (match, digit) => {
        const value = values[Number(digit) - 1];
        return value === undefined ? match : String(value);
    });
}

function pad2(number) {
    return String(number).padStart(2, "0");
}

// "YYYY-MM-DD" as [year, month 0..11, day].
function civil(day) {
    const parts = day.split("-").map(Number);
    return [parts[0], parts[1] - 1, parts[2]];
}

function dayOf(ms) {
    const date = new Date(ms);
    return date.getFullYear() + "-" + pad2(date.getMonth() + 1) + "-" + pad2(date.getDate());
}

function daysBetween(fromMs, toMs) {
    const from = new Date(fromMs);
    const to = new Date(toMs);
    const fromDay = Date.UTC(from.getFullYear(), from.getMonth(), from.getDate());
    const toDay = Date.UTC(to.getFullYear(), to.getMonth(), to.getDate());
    return Math.round((toDay - fromDay) / DAY_MS);
}

function timeText(ms) {
    const date = new Date(ms);
    return pad2(date.getHours()) + ":" + pad2(date.getMinutes());
}

// "ddd, dd/MM" from a time in ms or a "YYYY-MM-DD" day.
function dateText(value, tr) {
    const translate = tr ?? (text => text);
    const date = typeof value === "string" ? new Date(...civil(value)) : new Date(value);
    return translate(SHORT_WEEKDAYS[date.getDay()]) + ", " + pad2(date.getDate()) + "/" + pad2(date.getMonth() + 1);
}

// The ISO week number of a "YYYY-MM-DD" day: weeks start on Monday, and week 1 holds the year's first
// Thursday.
function weekNumber(day) {
    const [year, month, date] = civil(day);
    const weekday = (new Date(Date.UTC(year, month, date)).getUTCDay() + 6) % 7;
    const thursday = new Date(Date.UTC(year, month, date + 3 - weekday));
    const firstOfYear = Date.UTC(thursday.getUTCFullYear(), 0, 1);
    return 1 + Math.floor((thursday.getTime() - firstOfYear) / (7 * DAY_MS));
}

// The [from, to) a view asks calendar.list for: "week" the Monday on or before `day` and 7 days,
// "month" the 42 days of the month grid (calendar_layout.js: Monday first, from the Monday on or before
// the 1st), "agenda" 90 days from `day`'s start.
function rangeOf(view, day) {
    const [year, month, date] = civil(day);
    const span = (start, days) => ({
            from: new Date(year, month, start).getTime(),
            to: new Date(year, month, start + days).getTime()
        });
    switch (view) {
    case "week":
        return span(date - (new Date(year, month, date).getDay() + 6) % 7, 7);
    case "month":
        return span(1 - (new Date(year, month, 1).getDay() + 6) % 7, 42);
    case "agenda":
        return span(date, 90);
    }
    throw new Error("rangeOf: unknown view " + view);
}

// Spread, not Array.from: QV4's Array.from walks a string by UTF-16 unit and would cut a pair in half.
function clampQuery(query) {
    return [...query].slice(0, QUERY_MAX_CHARS).join("");
}

function whenText(item, tr) {
    const translate = tr ?? (text => text);
    if (item.start_at === null)
        return translate("Undated");
    if (item.all_day)
        return dateText(item.start_at, tr);
    return dateText(item.start_at, tr) + " " + timeText(item.start_at);
}

function rowOf(item, tr) {
    return {
        calendarItem: item,
        name: item.title,
        clickActionName: "",
        type: whenText(item, tr)
    };
}

// The words for a refusal or a topic error, keyed by its code and details.reason, never by the
// topic's status (C29); "" when the engine's own message says it best.
function reasonText(code, reason, message, tr) {
    switch (reason) {
    case "store_full":
        return tr("the calendar is full");
    case "read_only":
        return tr("events of a subscribed calendar are read-only");
    case "expired":
        return tr("the undo has expired");
    case "not_reminded":
        return tr("no reminder was posted for it");
    case "muted":
        return tr("all reminders are muted");
    case "rate_limited":
        return tr("the server asked axon to wait");
    case "offline":
        return tr("you are offline");
    case "too_many_feeds":
        return tr("there is no room for another calendar");
    case "too_many_exceptions":
        return tr("the event has too many removed occurrences");
    case "too_complex":
        return tr("the calendar is too complex to read in time");
    case "not_present":
        return tr("this axon has no calendar");
    }
    switch (code) {
    case "corrupt_file":
        return tr("the calendar file was damaged and has been set aside");
    case "write_failed":
        return message ? tr("a change could not be saved: %1").arg(message) : tr("a change could not be saved");
    case "internal":
        return message ? tr("internal error: %1").arg(message) : tr("internal error");
    case "disabled":
        return tr("the calendar is off");
    case "unknown_topic":
        return tr("this axon has no calendar");
    case "disconnected":
        return tr("Calendar is not running");
    case "timeout":
        return tr("axon did not answer");
    case "frame_too_large":
        return tr("too long to send through axon");
    case "busy":
        return tr("another calendar change is in progress; try again");
    case "not_configured":
        return tr("its link is missing");
    case "placeholder_secret":
        return tr("its link is still the placeholder");
    case "rate_limited":
        return tr("the server asked axon to wait");
    case "fetch_failed":
        return message || tr("the calendar could not be fetched");
    case "too_large":
        return message || tr("the calendar is too large");
    case "bad_reply":
        return message || tr("the reply is not a calendar");
    case "unavailable":
        return message || tr("the calendar is not available");
    case "not_found":
        return message || tr("it no longer exists");
    case "invalid_args":
        return message || tr("the request was not valid");
    case "conflict":
        return message || tr("it conflicts with another change");
    }
    return "";
}

function refusalText(code, reason, message, tr) {
    return reasonText(code, reason, message, tr) || message || code;
}

// The one line under the calendar's views for the topic's status (copy.md "Loading", "Axon down",
// "Calendar off", "Error"); "" when there is nothing to say.
function statusLine(status, errorCode, errorMessage, hasData, knownAt, up, zoneTime, tr) {
    if (!up)
        return hasData ? tr("Calendar is not running. Showing what it last sent.") : tr("Calendar is not running.");
    const reason = reasonText(errorCode, "", errorMessage, tr) || errorMessage || BackendHelpers.statusText(status, tr);
    const off = tr("Calendar is off. Turn it on in the axon settings.");
    const subject = {
        engine: "Calendar",
        loading: tr("Calendar is starting…"),
        unavailable: errorCode === "disabled" ? off : tr("Calendar reported a problem: %1.").arg(reason),
        troubled: errorCode === "disabled" ? off : tr("Calendar reported a problem: %1. Showing what it last sent.").arg(reason)
    };
    return BackendHelpers.statusLine(subject, status, errorMessage, hasData, knownAt, zoneTime, tr);
}

// A feed's line in the tab ("Feed offline", "Feed error"); "" while it is ok.
function feedStatusText(feed, zoneTime, tr) {
    if (feed.status === "ok")
        return "";
    const known = feed.fetched_at !== null;
    if (feed.status === "offline")
        return known ? fill(tr("%1 is offline. Showing its events as of %2."), [feed.label, zoneTime(feed.fetched_at)]) : fill(tr("%1 is offline."), [feed.label]);
    const error = feed.error ?? {};
    const reason = refusalText(error.code ?? "", error.details?.reason ?? "", error.message ?? "", tr) || BackendHelpers.statusText(feed.status, tr);
    return known ? fill(tr("%1: %2. Showing its events as of %3."), [feed.label, reason, zoneTime(feed.fetched_at)]) : fill(tr("%1: %2."), [feed.label, reason]);
}

function slotStyle(slot) {
    return SLOTS[((slot % SLOTS.length) + SLOTS.length) % SLOTS.length];
}

// "dd/mm/yyyy" as {ok: true, date: "YYYY-MM-DD"}, or {ok: false} for any other shape and for a day the
// month does not have. Nothing rolls over or is clamped: 31/02 is refused, never 03/03 (F41).
function checkDateText(text) {
    const shape = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(text.trim());
    if (shape === null)
        return { ok: false };
    const date = Number(shape[1]);
    const month = Number(shape[2]);
    const year = Number(shape[3]);
    const leap = year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0);
    const lengths = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (year < 1 || month < 1 || month > 12 || date < 1 || date > lengths[month - 1])
        return { ok: false };
    return { ok: true, date: shape[3] + "-" + shape[2] + "-" + shape[1] };
}

// The Next up countdown (copy.md tab "Countdown"): "in 5 min", "in 2 h 5 min", "tomorrow, 09:00", then
// "Sat, 05/12, 14:00" (copy-added round 2). An all-day event says "tomorrow" or its day.
function countdownText(startAt, now, tr, allDay) {
    const minutes = Math.ceil((startAt - now) / MINUTE_MS);
    const days = daysBetween(now, startAt);
    if (allDay)
        return days === 1 ? tr("tomorrow") : days > 1 ? dateText(startAt, tr) : tr("now");
    if (minutes <= 0)
        return tr("now");
    if (minutes < 60)
        return tr("in %1 min").arg(minutes);
    if (days === 0)
        return fill(tr("in %1 h %2 min"), [Math.floor(minutes / 60), minutes % 60]);
    if (days === 1)
        return tr("tomorrow, %1").arg(timeText(startAt));
    return fill(tr("%1, %2"), [dateText(startAt, tr), timeText(startAt)]);
}

// The date fields that put `row` back where it is: its day for an all-day row, its times for a timed
// one, and undated for an item without a day.
function dateFieldsOf(row) {
    if (row.start_at === null)
        return { date: null, start_at: null };
    if (row.all_day)
        return { date: dayOf(row.start_at), end_date: dayOf(row.end_at) };
    return { start_at: row.start_at, end_at: row.end_at };
}

// The offer the Undo snackbar shows after a delete, a tick or a day given (C30), with its copy.md
// "Shared messages" label. Only a delete has a token, which calendar.restore takes.
function undoOffer(kind, facts, now, tr) {
    let text = "";
    switch (kind) {
    case "delete":
        text = facts.scope === "occurrence" ? tr("Deleted this event of \"%1\".").arg(facts.title) : facts.series ? tr("Deleted all events of \"%1\".").arg(facts.title) : tr("Deleted \"%1\".").arg(facts.title);
        break;
    case "tick":
        text = tr("Marked \"%1\" done.").arg(facts.title);
        break;
    case "day":
        text = fill(tr("Moved \"%1\" to %2."), [facts.title, dateText(facts.date, tr)]);
        break;
    default:
        throw new Error("undoOffer: unknown kind " + kind);
    }
    return {
        kind: kind,
        text: text,
        at: now,
        expiresAt: kind === "delete" ? now + UNDO_KEEP_MS : null,
        undo: facts.undo ?? null,
        id: facts.id,
        previous: facts.previous ?? null
    };
}

function undoCall(offer) {
    switch (offer.kind) {
    case "delete":
        return { method: "calendar.restore", args: { undo: offer.undo } };
    case "tick":
        return { method: "calendar.set_done", args: { id: offer.id, done: false } };
    case "day":
        return { method: "calendar.update", args: Object.assign({ id: offer.id }, offer.previous) };
    }
    throw new Error("undoCall: unknown kind " + offer.kind);
}

// Ms left before the offer's token dies; Infinity for an offer without one, 0 without an offer.
function undoRemaining(offer, now) {
    if (offer === null)
        return 0;
    if (offer.expiresAt === null)
        return Infinity;
    return Math.max(0, offer.expiresAt - now);
}

// A reminder's words (copy.md quick-create "Reminder choices"): 0 is "At the time".
function reminderText(minutes, tr) {
    if (minutes === 0)
        return tr("At the time");
    if (minutes % (24 * 60) === 0)
        return tr("%1 day before").arg(minutes / (24 * 60));
    if (minutes % 60 === 0)
        return tr("%1 hour before").arg(minutes / 60);
    return tr("%1 min before").arg(minutes);
}

// The Reminder Select's options, [{text, value}]: None (null), At the time, 10 and 30 min, 1 hour and
// 1 day before, and the engine's default when it is none of these.
function reminderOptions(defaultMin, tr) {
    const minutes = [0, 10, 30, 60, 24 * 60];
    if (defaultMin >= 0 && !minutes.includes(defaultMin))
        minutes.push(defaultMin);
    minutes.sort((a, b) => a - b);
    return [{ text: tr("None"), value: null }].concat(minutes.map(value => ({ text: reminderText(value, tr), value: value })));
}

// The add field's preview of a dated `calendar.parse` reply. `allDayTime` is axon's
// calendar.all_day_reminder_time, "" while unknown, when the all-day sentence is left out.
function datedPreviewText(parsed, reminderMin, allDayTime, tr) {
    const date = dateText(parsed.date, tr);
    const reminded = reminderMin >= 0;
    if (parsed.time === null) {
        const what = fill(tr("%1, %2, all day."), [parsed.title, date]);
        if (!reminded)
            return what + " " + tr("No reminder.");
        return allDayTime === "" ? what : what + " " + fill(tr("Reminder at %1 on the day."), [allDayTime]);
    }
    const what = fill(tr("%1, %2 at %3."), [parsed.title, date, parsed.time]);
    return what + " " + (reminded ? fill(tr("Reminder %1 min before."), [reminderMin]) : tr("No reminder."));
}
