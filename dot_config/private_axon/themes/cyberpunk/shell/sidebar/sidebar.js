.pragma library

// What the cyberpunk sidebar shows beside the base sidebar's own logic (surfaces/sidebar_right/
// sidebar_right.js, which decides every call): the line under each quick toggle, the short names the
// slider labels carry, the uptime as the Sidebar board writes it, and the app a Details button starts.
// Each status is { text, tone }, tone "cy" for something of yours that is linked, else "ink".

// "4h 08m", "1d 05h", "12m"; "--" for an unknown uptime (null boot time).
function uptimeShort(ms) {
    if (!Number.isFinite(ms))
        return "--";
    const minutes = Math.floor(Math.max(0, ms) / 60000);
    const days = Math.floor(minutes / 1440);
    const hours = Math.floor(minutes / 60) % 24;
    const pad = n => String(n).padStart(2, "0");
    if (days > 0)
        return `${days}d ${pad(hours)}h`;
    if (hours > 0)
        return `${hours}h ${pad(minutes % 60)}m`;
    return `${minutes % 60}m`;
}

// The network tile's line: the joined network in cyan, WIRED on a cable, else ON or OFF.
function networkStatus(data) {
    if (!data)
        return {
            text: "--",
            tone: "ink"
        };
    if (data.ethernet?.connected)
        return {
            text: data.ethernet.name || "WIRED",
            tone: "cy"
        };
    if (data.wifi?.enabled && data.primary?.kind === "wifi" && data.primary.name)
        return {
            text: data.primary.name,
            tone: "cy"
        };
    return {
        text: data.wifi?.enabled ? "ON" : "OFF",
        tone: "ink"
    };
}

// The Bluetooth tile's line from sidebar_right.js's bluetoothState: the first connected device and how
// many more in cyan, else ON, OFF, BLOCKED (rfkill) or DOWN (bluetoothd gone).
function bluetoothStatus(state, firstName) {
    if (!state.running)
        return {
            text: "DOWN",
            tone: "ink"
        };
    if (state.connectedCount > 0 && firstName)
        return {
            text: state.connectedCount > 1 ? `${firstName} +${state.connectedCount - 1}` : firstName,
            tone: "cy"
        };
    if (state.blocked)
        return {
            text: "BLOCKED",
            tone: "ink"
        };
    return {
        text: state.enabled ? "ON" : "OFF",
        tone: "ink"
    };
}

// The night light tile: "on" while it tints, "auto" while the schedule runs it and it does not, else
// "off"; its line names the schedule's start when automatic.
function nightLightState(data) {
    if (data?.active)
        return "on";
    return data?.automatic ? "auto" : "off";
}

function nightLightStatus(data) {
    if (!data)
        return "--";
    if (data.automatic)
        return data.schedule?.from ? `AUTO ${data.schedule.from}` : "AUTO";
    return data.active ? "ON" : "OFF";
}

// The power mode tile: which of lap, balanced and max is current (the three pips), and "BAL 22W".
const MODES = ["lap", "balanced", "max"];

function modeIndex(mode) {
    return MODES.indexOf(mode ?? "balanced");
}

function modeStatus(data) {
    if (!data)
        return "--";
    const name = ({
            lap: "LAP",
            balanced: "BAL",
            max: "MAX"
        })[data.mode] ?? "--";
    const watts = data.actual?.pl1_w;
    return typeof watts === "number" ? `${name} ${watts}W` : name;
}

// A device name without the sound card's controller in front of it, as the slider label shows it:
// "Meteor Lake-P HD Audio Controller Speaker" is "Speaker". A name without a controller stays whole.
function deviceShort(description) {
    const match = /^.* Controller (.+)$/.exec(description ?? "");
    return match ? match[1] : description ?? "";
}

// The app a Details button starts, by its last argument: nmtui for ["kitty", ..., "nmtui"].
function appName(argv) {
    const words = Array.from(argv ?? []);
    return words.length > 0 ? String(words[words.length - 1]) : "";
}

// The Wi-Fi row's trailing word: CONNECTED, LINKING while axon joins it, OPEN for a network without a
// password, else none (the lock says it).
function wifiRowWord(row, connectingApId) {
    if (row.active)
        return "CONNECTED";
    if (connectingApId === row.id)
        return "LINKING";
    return row.secure ? "" : "OPEN";
}

// A Bluetooth row's second line: CONNECTED or PAIRED with the battery, "" for a device never paired.
function deviceLine(device) {
    if (!device.paired)
        return "";
    const status = device.connected ? "CONNECTED" : "PAIRED";
    const battery = device.battery_percent;
    return battery === null || battery === undefined ? status : `${status} · ${Math.round(battery)}%`;
}

// The Bluetooth dialog's scan line: the adapter's state, then how many devices it lists.
function bluetoothScanLine(state) {
    if (!state.running)
        return "BLUETOOTHD DOWN";
    if (state.blocked)
        return "ADAPTER BLOCKED";
    if (!state.enabled)
        return "ADAPTER OFF";
    const found = `${state.devices.length} FOUND`;
    return state.discovering ? `DISCOVERING · ${found}` : found;
}
