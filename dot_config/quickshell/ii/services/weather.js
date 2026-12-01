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
