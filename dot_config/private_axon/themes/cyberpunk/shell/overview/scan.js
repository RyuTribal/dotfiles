.pragma library

.import qs.lib.axon 1.0 as AxonLib

// The scan's words (Overview board): two-digit workspace numbers, each tile's caption count, the header's
// totals, a target's meta line, and the scan's state when the hypr topic has nothing good to show.

function two(number) {
    return String(number).padStart(2, "0");
}

function count(windows) {
    if (windows === 0)
        return "EMPTY";
    return windows === 1 ? "1 TARGET" : `${windows} TARGETS`;
}

// "9 TARGETS · 7 OF 10 OCCUPIED": the windows on the shown workspaces and how many of them hold one.
function summary(windowRows, shown) {
    const occupied = new Set(windowRows.map(row => row.workspace)).size;
    const targets = windowRows.length === 1 ? "1 TARGET" : `${windowRows.length} TARGETS`;
    return `${targets} · ${occupied} OF ${shown} OCCUPIED`;
}

// "WS1 · FLOAT": the window's workspace, then what Hyprland says of it that the picture does not show.
function meta(row) {
    const parts = [`WS${row.workspace}`];
    if (row.floating)
        parts.push("FLOAT");
    if ((row.fullscreen ?? 0) !== 0)
        parts.push("FULL");
    if (row.pinned)
        parts.push("PIN");
    return parts.join(" · ");
}

// What the scan shows instead of, or over, the grid: "ok" for the grid alone; "stale" dims the grid under
// `line`; "loading", "down" and "error" replace it with `line`, the last two glitched.
function state(up, status, errorMessage, hasData, knownAt, zoneTime) {
    if (!up)
        return hasData ? {
            kind: "stale",
            line: `LINK DOWN · AS OF ${zoneTime(knownAt)}`
        } : {
            kind: "down",
            line: "AXON IS NOT RUNNING"
        };
    const reason = errorMessage || AxonLib.AxonScripts.axon.statusText(status);
    const line = AxonLib.AxonScripts.axon.statusLine({
        engine: "hypr",
        loading: "ACQUIRING",
        unavailable: reason,
        troubled: reason
    }, status, errorMessage, hasData, knownAt, zoneTime);
    if (line === "")
        return {
            kind: "ok",
            line: ""
        };
    if (hasData)
        return {
            kind: "stale",
            line: line.toUpperCase()
        };
    return {
        kind: status === "starting" || status === "waiting" ? "loading" : "error",
        line: line.toUpperCase()
    };
}
