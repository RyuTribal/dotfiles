.pragma library

.import "../../services/calendar.js" as CalendarText

const CASCADE_CLOSE_MIN = 30;

function shiftDay(day, count) {
    const [year, month, date] = CalendarText.civil(day);
    return CalendarText.dayOf(new Date(year, month, date + count).getTime());
}

function startOf(day) {
    const [year, month, date] = CalendarText.civil(day);
    return new Date(year, month, date).getTime();
}

function weekday(day) {
    const [year, month, date] = CalendarText.civil(day);
    return (new Date(year, month, date).getDay() + 6) % 7;
}

function mondayOf(day) {
    return shiftDay(day, -weekday(day));
}

function shiftMonth(day, months) {
    const [year, month] = CalendarText.civil(day);
    return CalendarText.dayOf(new Date(year, month + months, 1).getTime());
}

function sameMonth(day, other) {
    return day.slice(0, 7) === other.slice(0, 7);
}

function dayNumber(day) {
    return Number(day.slice(8, 10));
}

function daysFrom(from, count) {
    const list = [];
    for (let index = 0; index < count; index++)
        list.push(shiftDay(from, index));
    return list;
}

function firstDayOf(view, day) {
    switch (view) {
    case "week":
        return mondayOf(day);
    case "month":
        return CalendarText.dayOf(CalendarText.rangeOf("month", day).from);
    case "agenda":
        return day;
    }
    throw new Error("firstDayOf: unknown view " + view);
}

function page(view, day, step) {
    switch (view) {
    case "week":
        return shiftDay(day, 7 * step);
    case "month":
        return shiftMonth(day, step);
    case "agenda":
        return shiftDay(day, 90 * step);
    }
    throw new Error("page: unknown view " + view);
}

// The days of [from, to) a row covers: every day an all-day row spans, the start day of a timed one.
function daysOfRow(row, from, to) {
    if (row.start_at === null)
        return [];
    const first = CalendarText.dayOf(Math.max(row.start_at, from));
    if (!row.all_day)
        return row.start_at >= from && row.start_at < to ? [first] : [];
    const covered = [];
    for (let day = first; startOf(day) < Math.min(row.end_at, to); day = shiftDay(day, 1))
        covered.push(day);
    return covered;
}

// The rows of [from, to) on each day of `days`, as daysOfRow places them: all-day rows first, then by start.
function rowsByDay(days, rows, from, to) {
    return days.map(day => rows.filter(row => daysOfRow(row, from, to).includes(day)).sort((a, b) => b.all_day - a.all_day || a.start_at - b.start_at));
}

// Each timed row cut into its part of each day of [from, to), as minutes from that day's start.
function timedParts(rows, from, to) {
    const parts = [];
    for (const row of rows) {
        if (row.start_at === null || row.all_day)
            continue;
        let day = CalendarText.dayOf(Math.max(row.start_at, from));
        while (startOf(day) < Math.min(row.end_at, to)) {
            const dayStart = startOf(day);
            const dayEnd = startOf(shiftDay(day, 1));
            const start = Math.max(row.start_at, dayStart);
            const end = Math.max(start, Math.min(row.end_at, dayEnd));
            parts.push({
                id: row.id + "@" + day,
                row: row,
                day: day,
                startMin: start > dayStart ? minutesIntoDay(start) : 0,
                endMin: end >= dayEnd ? 24 * 60 : Math.max(minutesIntoDay(end), start > dayStart ? minutesIntoDay(start) : 0)
            });
            if (row.end_at <= dayEnd)
                break;
            day = shiftDay(day, 1);
        }
    }
    return parts;
}

// Event chip overlap (07 specs): an event starting 30 minutes or more after one it overlaps cascades
// over it, one indent further; events starting within the same half hour share the day side by side.
function overlap(parts) {
    const sorted = parts.slice().sort((a, b) => a.startMin - b.startMin || b.endMin - a.endMin);
    const placed = [];
    for (const part of sorted) {
        const laid = Object.assign({
            col: 0,
            cols: 1,
            indent: 0
        }, part);
        const over = placed.filter(other => other.endMin > laid.startMin && other.startMin < laid.endMin);
        const close = over.filter(other => laid.startMin - other.startMin < CASCADE_CLOSE_MIN);
        if (close.length > 0) {
            const group = close.concat([laid]);
            group.forEach((member, index) => {
                member.col = index;
                member.cols = group.length;
                member.indent = close[0].indent;
            });
        } else if (over.length > 0) {
            laid.indent = Math.max(...over.map(other => other.indent)) + 1;
        }
        placed.push(laid);
    }
    return placed;
}

function nextRow(today, upcoming, now) {
    return today.concat(upcoming).find(row => row.start_at !== null && row.start_at > now && row.done_at === null) ?? null;
}

function minutesIntoDay(ms) {
    const date = new Date(ms);
    return date.getHours() * 60 + date.getMinutes() + date.getSeconds() / 60;
}

function nextFullHour(now) {
    const date = new Date(now);
    return Math.min(23, date.getHours() + (date.getMinutes() > 0 || date.getSeconds() > 0 ? 1 : 0));
}

function hourText(hour) {
    return String(hour).padStart(2, "0") + ":00";
}
