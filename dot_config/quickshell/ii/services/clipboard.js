.pragma library

.import "backend.js" as BackendHelpers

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
