.pragma library

.import "backend.js" as BackendHelpers

const NONE = "--";

function clockText(ms, timeFormat) {
    return Qt.locale().toString(new Date(ms), timeFormat);
}

function dataOf(data, timeFormat) {
    if (data === null || data === undefined)
        return {
            temp: NONE,
            tempFeelsLike: NONE,
            city: NONE,
            icon: null,
            uv: NONE,
            windDir: NONE,
            wind: NONE,
            precip: NONE,
            humidity: NONE,
            visib: NONE,
            press: NONE,
            sunrise: NONE,
            sunset: NONE
        };
    const units = data.units;
    const current = data.current;
    const pressure = units.pressure === "inHg" ? current.pressure.toFixed(2) : Math.round(current.pressure);
    const sunTime = ms => ms === null ? NONE : clockText(ms, timeFormat);
    return {
        temp: Math.round(current.temp) + units.temp,
        tempFeelsLike: Math.round(current.feels_like) + units.temp,
        city: data.location.name,
        icon: current.icon,
        uv: Math.round(current.uv_index),
        windDir: current.wind_dir,
        wind: Math.round(current.wind_speed) + " " + units.wind,
        precip: current.precip.toFixed(1) + " " + units.precip,
        humidity: current.humidity_pct + "%",
        visib: Math.round(current.visibility) + " " + units.visibility,
        press: pressure + " " + units.pressure,
        sunrise: sunTime(data.sun.sunrise_at),
        sunset: sunTime(data.sun.sunset_at)
    };
}

function isShown(status, errorCode) {
    if (status === "waiting" || errorCode === "unknown_topic")
        return false;
    return !(status === "unconfigured" && errorCode === "disabled");
}

function codeText(errorCode, tr) {
    switch (errorCode) {
    case "not_configured":
        return tr("Set a location");
    case "disabled":
        return tr("Weather is off");
    }
    return "";
}

function statusLine(status, errorCode, errorMessage, hasData, knownAt, up, zoneTime, tr) {
    if (hasData && !up)
        return tr("axon is not running, as of %1").arg(zoneTime(knownAt));
    const reason = codeText(errorCode, tr) || errorMessage || BackendHelpers.statusText(status, tr);
    const subject = {
        engine: "weather",
        loading: tr("Loading"),
        unavailable: reason,
        troubled: status === "stale" ? tr("As of %1: %2").arg(zoneTime(knownAt)).arg(reason) : reason
    };
    return BackendHelpers.statusLine(subject, status, errorMessage, hasData, knownAt, zoneTime, tr);
}

function relocateErrorText(error, tr) {
    return tr("Location not updated: %1").arg(error.message);
}

// The daylight bar (layout.md "weather"): where `now` falls between today's sunrise and sunset, 0 to 1,
// and the bar's one reading. null while either time is unknown.
function daylight(sun, now, clock, tr) {
    if (sun === null || sun === undefined || sun.sunrise_at === null || sun.sunset_at === null)
        return null;
    const left = ms => [Math.floor(ms / 3600000), Math.floor(ms / 60000) % 60];
    if (now < sun.sunrise_at)
        return {
            at: 0,
            text: tr("Sun rises in %1 h %2 min").arg(left(sun.sunrise_at - now)[0]).arg(left(sun.sunrise_at - now)[1])
        };
    if (now < sun.sunset_at)
        return {
            at: (now - sun.sunrise_at) / (sun.sunset_at - sun.sunrise_at),
            text: tr("Sun sets in %1 h %2 min").arg(left(sun.sunset_at - now)[0]).arg(left(sun.sunset_at - now)[1])
        };
    return {
        at: 1,
        text: tr("Sun rose at %1 and set at %2").arg(clock(sun.sunrise_at)).arg(clock(sun.sunset_at))
    };
}

// The kind of the status line over the last values: a value that is only old warns, a missing
// location informs, anything else is an error.
function statusKind(status, errorCode, hasData, up) {
    if (hasData && !up)
        return "warn";
    if (errorCode === "not_configured")
        return "info";
    return status === "stale" || status === "offline" ? "warn" : "error";
}
