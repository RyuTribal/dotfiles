.pragma library

.import "backend.js" as BackendHelpers

// Core's MAX_CLIENT_FRAME (wire.rs): the longest call line in UTF-8 bytes, its newline not counted.
const MAX_CLIENT_FRAME = 64 * 1024;
// Core's MAX_REQ_ID (wire.rs), the highest id a call may carry, so a text that fits here fits under
// every real id.
const MAX_REQUEST_ID = Number.MAX_SAFE_INTEGER;
const REFUSAL_SHOWN_MS = 60 * 1000;
const QUERY_MAX_CHARS = 200;

function clampQuery(query) {
    return query.slice(0, QUERY_MAX_CHARS);
}

function rowOf(item) {
    return {
        clipboardItem: item,
        name: item.preview,
        clickActionName: "",
        type: "#" + item.id
    };
}

function codeText(code, message, tr) {
    switch (code) {
    case "not_supported":
        return tr("The compositor offers no clipboard access");
    case "corrupt_file":
        return tr("Clipboard history was damaged and has been reset");
    case "internal":
        return message ? tr("Clipboard history failed: %1").arg(message) : tr("Clipboard history failed");
    case "source_down":
        return message ? tr("Clipboard not connected: %1").arg(message) : tr("Clipboard not connected");
    case "unavailable":
        return message ? tr("Clipboard unavailable: %1").arg(message) : tr("Clipboard unavailable");
    case "disabled":
        return tr("Clipboard history is off");
    case "not_found":
        return message ? tr("No such entry: %1").arg(message) : tr("No such entry");
    case "frame_too_large":
        return tr("Too long to copy through axon");
    case "disconnected":
        return tr("axon is not running");
    case "timeout":
        return tr("axon did not answer");
    }
    return "";
}

function reasonText(status, errorCode, errorMessage, tr) {
    return codeText(errorCode, errorMessage, tr) || errorMessage || BackendHelpers.statusText(status, tr);
}

function refusalText(code, message, tr) {
    return codeText(code, message, tr) || message || code;
}

function statusLine(status, errorCode, errorMessage, hasData, knownAt, up, zoneTime, tr) {
    if (!up)
        return tr("axon is not running");
    const reason = reasonText(status, errorCode, errorMessage, tr);
    const subject = {
        engine: "clipboard",
        loading: tr("Loading"),
        unavailable: reason,
        troubled: reason
    };
    return BackendHelpers.statusLine(subject, status, errorMessage, hasData, knownAt, zoneTime, tr);
}

function notice(statusLine, lastRefusal, now) {
    if (lastRefusal !== null && now - lastRefusal.at < REFUSAL_SHOWN_MS)
        return lastRefusal.text;
    return statusLine;
}

// Core answers a line over MAX_CLIENT_FRAME with a fatal frame_too_large that ends the whole
// connection (conn.rs, read_failure), not with a refusal of that one call: every topic of the shell
// would drop until the reconnect. So a call that would not fit is refused here and never sent.
function fitsOneFrame(method, args) {
    const line = JSON.stringify({ t: "call", id: MAX_REQUEST_ID, method: method, args: args });
    return utf8Length(line) <= MAX_CLIENT_FRAME;
}

function utf8Length(text) {
    let bytes = 0;
    for (let i = 0; i < text.length; i++) {
        const unit = text.charCodeAt(i);
        const next = text.charCodeAt(i + 1);
        if (unit < 0x80) {
            bytes += 1;
        } else if (unit < 0x800) {
            bytes += 2;
        } else if (unit >= 0xd800 && unit < 0xdc00 && next >= 0xdc00 && next < 0xe000) {
            bytes += 4;
            i++;
        } else {
            bytes += 3;
        }
    }
    return bytes;
}
