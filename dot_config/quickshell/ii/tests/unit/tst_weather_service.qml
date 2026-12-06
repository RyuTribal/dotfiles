import QtQuick
import QtTest
import qs.modules.common
import qs.services

// The real services/Weather.qml over the stand-in Backend of fakes/Backend.qml: the keys the weather
// views bind, from `weather` snapshots shaped as section 32's example (the engine's golden frame),
// the status line per row of section 32's "Offline and failure" table, and weather.relocate.
// backend_tests.sh copies Weather.qml without its `pragma Singleton` line as WeatherService, so each
// test makes its own instance. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "WeatherService"

    Component {
        id: serviceComponent
        WeatherService {}
    }

    property double rev: 0

    readonly property double observedAt: new Date(2026, 9, 25, 10, 55).getTime()
    readonly property var textKeys: ["temp", "tempFeelsLike", "city", "uv", "windDir", "wind", "precip", "humidity", "visib", "press", "sunrise", "sunset"]

    function init() {
        Backend.calls = [];
        Backend.attachments = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = tc.observedAt + 5 * 60 * 1000;
        Backend.downSince = 0;
        Config.options = Config.defaults();
        tc.rev = 0;
    }

    function make() {
        return createTemporaryObject(serviceComponent, tc);
    }

    // Section 32's example data (engines/weather/tests/golden/weather.json).
    function metricData() {
        return {
            location: {
                name: "Stockholm",
                lat: 59.33,
                lon: 18.07,
                source: "geoclue",
                accuracy_m: 25000.0
            },
            units: {
                system: "metric",
                temp: "°C",
                wind: "km/h",
                precip: "mm",
                pressure: "hPa",
                visibility: "km"
            },
            current: {
                temp: 10.1,
                feels_like: 7.6,
                humidity_pct: 81,
                wmo_code: 3,
                is_day: true,
                icon: "cloud",
                wind_speed: 14.8,
                wind_dir_deg: 232,
                wind_dir: "SW",
                precip: 0.0,
                pressure: 1012.4,
                visibility: 24.1,
                uv_index: 0.6
            },
            sun: {
                sunrise_at: 1792909440000,
                sunset_at: 1792941720000
            },
            next_fetch_at: 1792922712000,
            relocate: {
                state: "idle",
                started_at: null,
                error: null
            }
        };
    }

    // Converted with the engine's factors in engines/weather src/units.rs.
    function usData() {
        const data = metricData();
        data.units = {
            system: "us",
            temp: "°F",
            wind: "mph",
            precip: "in",
            pressure: "inHg",
            visibility: "mi"
        };
        data.current.temp = 10.1 * 1.8 + 32;
        data.current.feels_like = 7.6 * 1.8 + 32;
        data.current.wind_speed = 14.8 / 1.609344;
        data.current.precip = 0.0 / 25.4;
        data.current.pressure = 1012.4 / 33.86388640341;
        data.current.visibility = 24100 / 1609.344;
        return data;
    }

    function withLocationSource(source) {
        const data = metricData();
        data.location.source = source;
        if (source !== "geoclue")
            data.location.accuracy_m = null;
        return data;
    }

    function withRelocate(relocate) {
        const data = metricData();
        data.relocate = relocate;
        return data;
    }

    function frame(service, status, data, error) {
        tc.rev += 1;
        service.topic._apply({
            t: "snapshot",
            topic: "weather",
            rev: tc.rev,
            status: status,
            source: "live",
            observed_at: data === null ? null : tc.observedAt,
            error: error ?? null,
            data: data
        });
    }

    function clock(ms) {
        const date = new Date(ms);
        return String(date.getHours()).padStart(2, "0") + ":" + String(date.getMinutes()).padStart(2, "0");
    }

    function test_dataKeysMatchTheParityTable() {
        const service = make();
        frame(service, "ok", metricData());
        compare(service.data.temp, "10°C");
        compare(service.data.tempFeelsLike, "8°C");
        compare(service.data.city, "Stockholm");
        compare(service.data.icon, "cloud");
        compare(service.data.uv, 1);
        compare(service.data.windDir, "SW");
        compare(service.data.wind, "15 km/h");
        compare(service.data.precip, "0.0 mm");
        compare(service.data.humidity, "81%");
        compare(service.data.visib, "24 km");
        compare(service.data.press, "1012 hPa");
        frame(service, "ok", usData());
        compare(service.data.temp, "50°F");
        compare(service.data.tempFeelsLike, "46°F");
        compare(service.data.city, "Stockholm");
        compare(service.data.uv, 1);
        compare(service.data.windDir, "SW");
        compare(service.data.wind, "9 mph");
        compare(service.data.precip, "0.0 in");
        compare(service.data.humidity, "81%");
        compare(service.data.visib, "15 mi");
        compare(service.data.press, "29.90 inHg");
    }

    function test_sunTimesUseTimeFormat() {
        const service = make();
        frame(service, "ok", metricData());
        compare(service.data.sunrise, clock(1792909440000));
        compare(service.data.sunset, clock(1792941720000));
        const options = Config.defaults();
        options.time.format = "hh.mm";
        Config.options = options;
        compare(service.data.sunrise, clock(1792909440000).replace(":", "."));
        const noSun = metricData();
        noSun.sun = {
            sunrise_at: null,
            sunset_at: null
        };
        frame(service, "ok", noSun);
        compare(service.data.sunrise, "--");
        compare(service.data.sunset, "--");
    }

    function test_noZerosBeforeFirstSnapshot() {
        const service = make();
        compare(service.status, "waiting");
        for (const key of tc.textKeys)
            compare(service.data[key], "--", key);
        compare(service.data.icon, null);
        compare(service.enabled, false);
        compare(service.knownAt, null);
        compare(service.canRelocate, false);
        compare(service.relocating, false);
        compare(service.relocateError, "");
    }

    function test_unconfiguredDisabledHidesAndNotConfiguredShowsSetALocation() {
        const service = make();
        frame(service, "unconfigured", null, {
            code: "disabled",
            message: "weather is disabled"
        });
        compare(service.enabled, false);
        frame(service, "unconfigured", null, {
            code: "not_configured",
            message: "no location"
        });
        compare(service.enabled, true);
        compare(service.statusLine, "Set a location");
        for (const key of tc.textKeys)
            compare(service.data[key], "--", key);
    }

    function test_staleAndOfflineKeepValuesWithAgeText() {
        const service = make();
        frame(service, "ok", metricData());
        frame(service, "stale", metricData(), {
            code: "fetch_failed",
            message: "HTTP 503"
        });
        compare(service.data.temp, "10°C");
        compare(service.statusLine, "As of 10:55: HTTP 503");
        compare(service.fresh, false);
        frame(service, "offline", metricData());
        compare(service.data.temp, "10°C");
        compare(service.data.city, "Stockholm");
        compare(service.statusLine, "Offline, as of 10:55");
        compare(service.fresh, false);
    }

    function test_axonDownKeepsValues() {
        const service = make();
        frame(service, "ok", metricData());
        compare(service.fresh, true);
        Backend.downSince = tc.observedAt + 2 * 60 * 1000;
        Backend.up = false;
        compare(service.data.temp, "10°C");
        compare(service.data.press, "1012 hPa");
        compare(service.enabled, true);
        compare(service.fresh, false);
        compare(service.knownAt, Backend.downSince);
    }

    function test_canRelocateIsNotConfigSource() {
        const service = make();
        frame(service, "ok", withLocationSource("geoclue"));
        compare(service.canRelocate, true);
        frame(service, "ok", withLocationSource("cached"));
        compare(service.canRelocate, true);
        frame(service, "ok", withLocationSource("config"));
        compare(service.canRelocate, false);
        const waitingForAFix = make();
        frame(waitingForAFix, "unconfigured", null, {
            code: "not_configured",
            message: "waiting for a location fix"
        });
        compare(waitingForAFix.canRelocate, true);
    }

    function test_canRelocateFalseWhenWeatherIsOff() {
        const service = make();
        frame(service, "ok", withLocationSource("geoclue"));
        compare(service.canRelocate, true);
        frame(service, "unconfigured", null, {
            code: "disabled",
            message: "weather is disabled"
        });
        compare(service.canRelocate, false);
    }

    function runningData() {
        return withRelocate({
            state: "running",
            started_at: tc.observedAt,
            error: null
        });
    }

    function test_relocatingWhileRunning() {
        const service = make();
        frame(service, "ok", runningData());
        compare(service.relocating, true);
        frame(service, "ok", metricData());
        compare(service.relocating, false);
    }

    function test_relocatingEndsWhenTheEngineFails() {
        const service = make();
        frame(service, "ok", runningData());
        compare(service.relocating, true);
        frame(service, "failed", null, {
            code: "engine_failed",
            message: "panicked at actor.rs"
        });
        compare(service.relocating, false);
    }

    function test_relocatingEndsWhenAxonIsDown() {
        const service = make();
        frame(service, "ok", runningData());
        compare(service.relocating, true);
        Backend.downSince = tc.observedAt + 2 * 60 * 1000;
        Backend.up = false;
        compare(service.relocating, false);
    }

    function test_relocateErrorShown() {
        const service = make();
        frame(service, "ok", withRelocate({
            state: "failed",
            started_at: null,
            error: {
                code: "unavailable",
                message: "no location fix within 30 s"
            }
        }));
        compare(service.relocating, false);
        compare(service.relocateError, "Location not updated: no location fix within 30 s");
        frame(service, "ok", metricData());
        compare(service.relocateError, "");
    }

    function test_relocateCallsWeatherRelocate() {
        const service = make();
        frame(service, "ok", metricData());
        service.relocate();
        compare(Backend.calls.length, 1);
        compare(Backend.calls[0].method, "weather.relocate");
        compare(JSON.stringify(Backend.calls[0].args), "{}");
        compare(service.relocating, true);
        Backend.calls[0].done({
            ok: true,
            result: null
        });
        compare(service.relocating, false);
        compare(service.relocateError, "");
    }

    function test_noMethodCallOnLoad() {
        const service = make();
        frame(service, "ok", metricData());
        frame(service, "stale", metricData(), {
            code: "fetch_failed",
            message: "timed out"
        });
        compare(Backend.calls.length, 0);
        compare(JSON.stringify(Backend.attachments), JSON.stringify(["+weather"]));
    }

    function test_nightIconsPassThrough() {
        const service = make();
        const night = metricData();
        night.current.wmo_code = 0;
        night.current.is_day = false;
        night.current.icon = "clear_night";
        frame(service, "ok", night);
        compare(service.data.icon, "clear_night");
        const cloudyNight = metricData();
        cloudyNight.current.wmo_code = 2;
        cloudyNight.current.is_day = false;
        cloudyNight.current.icon = "partly_cloudy_night";
        frame(service, "ok", cloudyNight);
        compare(service.data.icon, "partly_cloudy_night");
    }

    function test_relocateRefusedShowsTheReason() {
        const service = make();
        frame(service, "ok", metricData());
        service.relocate();
        Backend.calls[0].done({
            ok: false,
            error: {
                code: "unavailable",
                message: "GeoClue2 is not available",
                details: {
                    reason: "geoclue_unavailable"
                }
            }
        });
        compare(service.relocating, false);
        compare(service.relocateError, "Location not updated: GeoClue2 is not available");
        service.relocate();
        compare(service.relocateError, "");
        Backend.calls[1].done({
            ok: false,
            error: {
                code: "disconnected",
                message: "axon is not connected"
            }
        });
        compare(service.relocating, false);
        compare(service.relocateError, "Location not updated: axon is not connected");
    }

    function test_statusStartingWithoutDataIsLoading() {
        const service = make();
        frame(service, "starting", null);
        compare(service.enabled, true);
        compare(service.statusLine, "Loading");
        compare(service.data.temp, "--");
    }

    function test_statusStaleIsAsOfWithTheMessage() {
        const service = make();
        frame(service, "ok", metricData());
        compare(service.statusLine, "");
        frame(service, "stale", metricData(), {
            code: "fetch_failed",
            message: "no fetch since 10:55",
            retry_at: tc.observedAt + 60000
        });
        compare(service.statusLine, "As of 10:55: no fetch since 10:55");
        frame(service, "stale", metricData(), {
            code: "rate_limited",
            message: "Open-Meteo asked axon to wait",
            retry_at: tc.observedAt + 60000
        });
        compare(service.statusLine, "As of 10:55: Open-Meteo asked axon to wait");
        compare(service.data.temp, "10°C");
    }

    function test_statusOfflineIsOfflineAsOf() {
        const service = make();
        frame(service, "ok", metricData());
        frame(service, "offline", metricData());
        compare(service.statusLine, "Offline, as of 10:55");
    }

    function test_statusNotConfiguredIsSetALocation() {
        const service = make();
        frame(service, "unconfigured", null, {
            code: "not_configured",
            message: "no location"
        });
        compare(service.statusLine, "Set a location");
        const withData = make();
        frame(withData, "ok", metricData());
        frame(withData, "unconfigured", metricData(), {
            code: "not_configured",
            message: "waiting for a location fix"
        });
        compare(withData.statusLine, "Set a location");
    }

    function test_statusDisabledHidesTheGroup() {
        const service = make();
        frame(service, "unconfigured", null, {
            code: "disabled",
            message: "weather is disabled"
        });
        compare(service.enabled, false);
        compare(service.statusLine, "Weather is off");
        const noEngine = make();
        noEngine.topic._unknown();
        compare(noEngine.enabled, false);
    }

    function test_statusErrorKeepsValuesWithTheMessage() {
        const service = make();
        frame(service, "ok", metricData());
        frame(service, "error", metricData(), {
            code: "bad_reply",
            message: "the forecast has no current.temperature_2m"
        });
        compare(service.statusLine, "the forecast has no current.temperature_2m");
        compare(service.data.temp, "10°C");
        compare(service.enabled, true);
    }

    function test_statusFailedIsWeatherEngineFailed() {
        const service = make();
        frame(service, "ok", metricData());
        frame(service, "failed", metricData(), {
            code: "engine_failed",
            message: ""
        });
        compare(service.statusLine, "weather engine failed");
        compare(service.data.temp, "10°C");
        frame(service, "failed", metricData(), {
            code: "engine_failed",
            message: "panicked at actor.rs"
        });
        compare(service.statusLine, "weather engine failed: panicked at actor.rs");
    }

    function test_statusAxonDownKeepsValuesDimmed() {
        const service = make();
        frame(service, "ok", metricData());
        compare(service.statusLine, "");
        Backend.downSince = tc.observedAt + 2 * 60 * 1000;
        Backend.up = false;
        compare(service.statusLine, "axon is not running, as of 10:57");
        compare(service.fresh, false);
        compare(service.data.temp, "10°C");
    }

    // The Weather tab's daylight bar (copy.md "Daylight"): before sunrise, between, and after sunset.
    // The sun times are section 32's example; now moves around them.
    function test_daylightBeforeBetweenAndAfter() {
        const service = make();
        frame(service, "ok", metricData());
        const sunrise = 1792909440000;
        const sunset = 1792941720000;
        Backend.now = sunrise - 30 * 60000;
        compare(service.daylight.at, 0);
        compare(service.daylight.text, "Sun rises in 0 h 30 min");
        Backend.now = sunset - 71 * 60000;
        compare(service.daylight.at, (Backend.now - sunrise) / (sunset - sunrise));
        compare(service.daylight.text, "Sun sets in 1 h 11 min");
        Backend.now = sunset + 60000;
        compare(service.daylight.at, 1);
        compare(service.daylight.text, "Sun rose at " + clock(sunrise) + " and set at " + clock(sunset));
    }

    function test_daylightNullWithoutSunTimes() {
        const service = make();
        compare(service.daylight, null);
        const noSun = metricData();
        noSun.sun = {
            sunrise_at: null,
            sunset_at: 1792941720000
        };
        frame(service, "ok", noSun);
        compare(service.daylight, null);
    }

    // The status line's kind per state of the Weather tab (layout.md "weather" States).
    function test_statusKindPerState() {
        const service = make();
        frame(service, "stale", metricData(), {
            code: "fetch_failed",
            message: "the forecast server did not answer"
        });
        compare(service.statusKind, "warn");
        frame(service, "offline", metricData());
        compare(service.statusKind, "warn");
        frame(service, "error", metricData(), {
            code: "internal",
            message: "bad reply"
        });
        compare(service.statusKind, "error");
        frame(service, "ok", metricData());
        Backend.up = false;
        compare(service.statusKind, "warn");
        Backend.up = true;
        frame(service, "unconfigured", null, {
            code: "not_configured",
            message: "no location"
        });
        compare(service.statusKind, "info");
    }

    function test_loadingOnlyBeforeTheFirstData() {
        const service = make();
        compare(service.loading, true);
        frame(service, "starting", null);
        compare(service.loading, true);
        frame(service, "ok", metricData());
        compare(service.loading, false);
        frame(service, "starting", metricData());
        compare(service.loading, false);
    }
}
