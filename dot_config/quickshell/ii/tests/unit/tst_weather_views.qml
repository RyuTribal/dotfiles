import QtQuick
import QtQuick.Layouts
import QtTest
import qs
import qs.modules.bar.weather
import qs.modules.common
import qs.modules.settings
import qs.modules.topMenu
import qs.services

// The real weather views over the real services/Weather.qml singleton, fed `weather` snapshots
// through the stand-in Backend: the bar's icon and temperature, the popup's WeatherContent, the top
// menu's Weather tab in each state layout.md "weather" lists, BarContent's weather group and
// BarConfig's weather switch, which writes axon's `weather.enabled` through the real AxonConfig. Run
// it through backend_tests.sh.
TestCase {
    id: tc
    name: "WeatherViews"
    visible: true
    when: windowShown
    width: 800
    height: 1600

    Component {
        id: barComponent
        WeatherBar {}
    }

    Component {
        id: contentComponent
        WeatherContent {}
    }

    Component {
        id: popupComponent
        WeatherPopup {}
    }

    Component {
        id: settingsComponent
        BarConfig {
            width: 600
        }
    }

    // The Weather tab at the size the top menu gives a tab (830 by 416, the SwipeView page the nested-Hyprland crops measured).
    Component {
        id: weatherTabComponent
        WeatherTab {
            width: 830
            height: 416
        }
    }

    // Both singletons outlive a test, so the revs only grow: a frame is never dropped as old.
    property double rev: 0

    readonly property double observedAt: new Date(2026, 9, 25, 10, 55).getTime()

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = tc.observedAt + 5 * 60 * 1000;
        Backend.downSince = 0;
        GlobalStates.topMenuOpen = false;
        GlobalStates.topMenuTab = "";
        weatherFrame("ok", exampleData("geoclue"));
        configFrame(false);
    }

    function cleanup() {
        motion(0);
    }

    // Gives the motion tokens the Weather tab reads a duration: 0 is the fake's own, motion off.
    function motion(ms) {
        tokens(ms, ms, ms, ms);
    }

    // The spatial durations (fast, default, slow) and every other token's.
    function tokens(fast, standard, slow, others) {
        Appearance.animationCurves.expressiveFastSpatialDuration = fast;
        Appearance.animationCurves.expressiveDefaultSpatialDuration = standard;
        Appearance.animationCurves.expressiveSlowSpatialDuration = slow;
        Appearance.animationCurves.expressiveEffectsDuration = others;
        Appearance.animation.elementMoveFast.duration = others;
        Appearance.animation.elementMoveEnter.duration = others;
    }

    // A tab coming into view with every token at a second, so a sample soon after lands mid-motion.
    function openedTab() {
        const made = tab();
        made.reducedMotion = false;
        motion(1000);
        made.shown = true;
        return made;
    }

    function tiles(made) {
        return descendants(made).filter(child => typeName(child) === "WeatherCard");
    }

    function lift(item, made) {
        return item.mapToItem(made, 0, 0).y - item.y - item.parent.mapToItem(made, 0, 0).y;
    }

    // Section 32's example data (engines/weather/tests/golden/weather.json), from `source`.
    function exampleData(source) {
        return {
            location: {
                name: "Stockholm",
                lat: 59.33,
                lon: 18.07,
                source: source,
                accuracy_m: source === "geoclue" ? 25000.0 : null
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

    function weatherFrame(status, data, error) {
        tc.rev += 1;
        Weather.topic._apply({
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

    function configFrame(weatherEnabled, issues) {
        tc.rev += 1;
        AxonConfig.topic._apply({
            t: "snapshot",
            topic: "config",
            rev: tc.rev,
            status: "ok",
            source: "live",
            observed_at: tc.observedAt,
            error: null,
            data: {
                values: {
                    weather: {
                        enabled: weatherEnabled
                    }
                },
                issues: issues ?? []
            }
        });
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    function named(root, name) {
        const item = descendants(root).find(child => child.objectName === name);
        verify(item !== undefined, "no item named " + name);
        return item;
    }

    function texts(root) {
        return descendants(root).filter(child => typeof child.text === "string" && child.visible).map(child => child.text);
    }

    function textItem(root, text) {
        const item = descendants(root).find(child => child.text === text);
        verify(item !== undefined, "no item with the text " + text);
        return item;
    }

    function typeName(object) {
        return String(object).split("_QML")[0].split("(")[0];
    }

    function clock(ms) {
        const date = new Date(ms);
        return String(date.getHours()).padStart(2, "0") + ":" + String(date.getMinutes()).padStart(2, "0");
    }

    function weatherSwitch(page) {
        const control = descendants(page).find(child => child.buttonIcon === "check" && child.text === "Enable");
        verify(control !== undefined, "no weather switch");
        return control;
    }

    function configWrites() {
        return Backend.calls.filter(call => call.method === "config.set");
    }

    function tab() {
        const made = createTemporaryObject(weatherTabComponent, tc);
        verify(made !== null);
        waitForItemPolished(made);
        return made;
    }

    // An item is on screen when it and every parent up to the tab are visible.
    function onScreen(item, root) {
        for (let at = item; at && at !== root; at = at.parent) {
            if (!at.visible)
                return false;
        }
        return true;
    }

    function shownTexts(root) {
        return descendants(root).filter(child => typeof child.text === "string" && child.text !== "" && onScreen(child, root)).map(child => child.text);
    }

    // The singleton keeps its data across frames; a tab state without data starts from none.
    function forgetData() {
        Weather.topic._hasData = false;
        Weather._data = null;
    }

    function runningData() {
        const running = exampleData("geoclue");
        running.relocate = {
            state: "running",
            started_at: tc.observedAt,
            error: null
        };
        return running;
    }

    function barContentWeatherGroup() {
        const request = new XMLHttpRequest();
        request.open("GET", Qt.resolvedUrl("../../modules/bar/BarContent.qml"), false);
        request.send();
        const lines = request.responseText.split("\n");
        const start = lines.findIndex(line => line.trim() === "// Weather") + 1;
        verify(start > 0 && lines[start].trim() === "Loader {", "BarContent.qml has no weather Loader after its // Weather line");
        const indent = lines[start].indexOf("Loader");
        const end = lines.findIndex((line, index) => index > start && line === " ".repeat(indent) + "}");
        verify(end > start, "the weather Loader does not close");
        const source = "import QtQuick\nimport QtQuick.Layouts\nimport qs.modules.bar\nimport qs.modules.bar.weather\nimport qs.services\nRowLayout {\n" + lines.slice(start, end + 1).join("\n") + "\n}";
        const row = Qt.createQmlObject(source, tc, "BarContentWeatherGroup");
        return row.children[0];
    }

    function test_barShowsIconAndTemp() {
        const bar = createTemporaryObject(barComponent, tc);
        verify(texts(bar).includes("cloud"));
        compare(textItem(bar, "10°C").opacity, 1);
        const night = exampleData("geoclue");
        night.current.icon = "clear_night";
        weatherFrame("ok", night);
        verify(texts(bar).includes("clear_night"));
    }

    function test_barDimsWhenNotOkWithStatusLine() {
        const bar = createTemporaryObject(barComponent, tc);
        const temperature = textItem(bar, "10°C");
        const statusLine = named(bar, "statusLine");
        compare(statusLine.visible, false);
        weatherFrame("stale", exampleData("geoclue"), {
            code: "fetch_failed",
            message: "HTTP 503"
        });
        compare(temperature.text, "10°C");
        compare(temperature.opacity, 0.5);
        compare(statusLine.visible, true);
        compare(statusLine.text, "As of 10:55: HTTP 503");
        weatherFrame("ok", exampleData("geoclue"));
        compare(temperature.opacity, 1);
        Backend.downSince = tc.observedAt + 2 * 60 * 1000;
        Backend.up = false;
        compare(temperature.text, "10°C");
        compare(temperature.opacity, 0.5);
        compare(statusLine.text, "axon is not running, as of 10:57");
    }

    function test_barCallsNothingOnLoad() {
        const bar = createTemporaryObject(barComponent, tc);
        weatherFrame("ok", exampleData("cached"));
        verify(bar !== null);
        compare(Backend.calls.length, 0);
    }

    function test_barGroupFollowsWeatherEnabled() {
        const group = barContentWeatherGroup();
        compare(group.active, true);
        compare(typeName(group.item.items[0]), "WeatherBar");
        weatherFrame("unconfigured", null, {
            code: "disabled",
            message: "weather is disabled"
        });
        compare(group.active, false);
        weatherFrame("unconfigured", null, {
            code: "not_configured",
            message: "no location"
        });
        compare(group.active, true);
        group.parent.destroy();
    }

    function test_settingsSwitchWritesOnlyOnAClick() {
        const page = createTemporaryObject(settingsComponent, tc);
        const control = weatherSwitch(page);
        compare(control.checked, false);
        compare(control.enabled, true);
        mouseClick(control);
        compare(configWrites().length, 1);
        compare(configWrites()[0].args.key, "weather.enabled");
        compare(configWrites()[0].args.value, true);
        compare(control.checked, true);
        configWrites()[0].done({
            ok: true,
            result: null
        });
        configFrame(true);
        compare(control.checked, true);
        weatherFrame("starting", null);
        configFrame(false);
        compare(control.checked, false);
        compare(configWrites().length, 1);
    }

    function test_settingsSwitchDisabledWhileAxonTomlIsInvalid() {
        configFrame(false, [
            {
                path: "axon.toml",
                line: 3,
                column: 1,
                key: "weather.enabled",
                message: "expected a boolean"
            }
        ]);
        const page = createTemporaryObject(settingsComponent, tc);
        const control = weatherSwitch(page);
        compare(control.enabled, false);
        mouseClick(control);
        compare(configWrites().length, 0);
    }

    function test_settingsSwitchWritesNothingOnLoad() {
        weatherFrame("unconfigured", null, {
            code: "disabled",
            message: "weather is disabled"
        });
        configFrame(true);
        const page = createTemporaryObject(settingsComponent, tc);
        const control = weatherSwitch(page);
        compare(control.checked, true);
        configFrame(false);
        weatherFrame("ok", exampleData("geoclue"));
        configFrame(true);
        compare(control.checked, true);
        compare(Backend.calls.length, 0);
    }

    function test_barClickOpensWeatherTab() {
        const bar = createTemporaryObject(barComponent, tc);
        mouseClick(bar, 5, 5);
        compare(GlobalStates.topMenuTab, "weather");
        compare(GlobalStates.topMenuOpen, true);
    }

    function test_contentCardsBindTheFacade() {
        const content = createTemporaryObject(contentComponent, tc);
        const shown = texts(content);
        for (const text of ["Stockholm", "10°C • Feels like 8°C", "1", "(SW) 15 km/h", "0.0 mm", "81%", "24 km", "1012 hPa", clock(1792909440000), clock(1792941720000)])
            verify(shown.includes(text), text + " is not shown: " + JSON.stringify(shown));
    }

    function test_relocateButtonVisibleBusyAndCalls() {
        const content = tab();
        const button = named(content, "relocateButton");
        compare(button.Accessible.name, "Find my location again");
        compare(button.contentItem.text, "my_location");
        compare(button.visible, true);
        compare(button.enabled, true);
        mouseClick(button);
        compare(Backend.calls.length, 1);
        compare(Backend.calls[0].method, "weather.relocate");
        compare(button.enabled, false);
        mouseClick(button);
        compare(Backend.calls.length, 1);
        Backend.calls[0].done({
            ok: true,
            result: null
        });
        weatherFrame("ok", runningData());
        compare(button.enabled, false);
        weatherFrame("ok", exampleData("geoclue"));
        compare(button.enabled, true);
    }

    function test_relocateButtonHiddenForConfigPlace() {
        const content = tab();
        const button = named(content, "relocateButton");
        weatherFrame("ok", exampleData("config"));
        compare(button.visible, false);
        weatherFrame("ok", exampleData("cached"));
        compare(button.visible, true);
    }

    function test_relocateButtonAbsentInThePopup() {
        const popup = createTemporaryObject(popupComponent, tc);
        compare(Weather.canRelocate, true);
        verify(texts(popup).includes("Stockholm"));
        verify(!descendants(popup).some(child => child.objectName === "relocateButton" && child.visible));
    }

    function test_relocateButtonNotBusyWhenTheEngineFails() {
        const button = named(tab(), "relocateButton");
        weatherFrame("ok", runningData());
        compare(button.enabled, false);
        weatherFrame("failed", null, {
            code: "engine_failed",
            message: "panicked at actor.rs"
        });
        compare(button.enabled, true);
    }

    function test_relocateButtonNotBusyWhenAxonIsDown() {
        const button = named(tab(), "relocateButton");
        weatherFrame("ok", runningData());
        compare(button.enabled, false);
        Backend.downSince = tc.observedAt + 2 * 60 * 1000;
        Backend.up = false;
        compare(button.enabled, true);
    }

    function test_relocateErrorIsAnErrorLine() {
        const content = tab();
        const error = named(content, "relocateError");
        compare(error.visible, false);
        mouseClick(named(content, "relocateButton"));
        Backend.calls[0].done({
            ok: false,
            error: {
                code: "unavailable",
                message: "GeoClue2 is not available"
            }
        });
        compare(error.visible, true);
        compare(error.kind, "error");
        compare(error.text, "Location not updated: GeoClue2 is not available");
        compare(named(content, "relocateButton").enabled, true);
    }

    function test_statusLineOnlyWhenNotOk() {
        const content = createTemporaryObject(contentComponent, tc);
        const statusLine = named(content, "statusLine");
        compare(statusLine.visible, false);
        weatherFrame("offline", exampleData("geoclue"));
        compare(statusLine.visible, true);
        compare(statusLine.text, "Offline, as of 10:55");
        weatherFrame("ok", exampleData("geoclue"));
        compare(statusLine.visible, false);
    }

    // The real StyledPopup sizes its window from the content's implicit height, and the stand-in lays
    // the content out in place at that height, so whatever falls outside it is cut off on screen.
    function test_popupFitsItsContent() {
        const failed = exampleData("geoclue");
        failed.relocate = {
            state: "failed",
            started_at: null,
            error: {
                code: "unavailable",
                message: "no location fix within 30 s"
            }
        };
        weatherFrame("stale", failed, {
            code: "fetch_failed",
            message: "HTTP 503"
        });
        const popup = createTemporaryObject(popupComponent, tc);
        waitForItemPolished(popup.contentItem);
        for (const name of ["statusLine", "relocateError", "attribution"])
            compare(named(popup, name).visible, true, name);
        const city = textItem(popup, "Stockholm");
        const top = city.mapToItem(popup, 0, 0).y;
        verify(top >= 0, "the city row starts at " + top + ", above the popup");
        const footer = named(popup, "attribution");
        const bottom = footer.mapToItem(popup, 0, 0).y + footer.height;
        verify(popup.height >= bottom, "the popup is " + popup.height + " tall, the footer ends at " + bottom);
    }

    function test_attributionFooterOsmOnlyInGeoclueOrCached() {
        const content = createTemporaryObject(contentComponent, tc);
        const footer = named(content, "attribution");
        verify(footer.text.includes("Open-Meteo"));
        verify(footer.text.includes("© OpenStreetMap contributors"));
        weatherFrame("ok", exampleData("cached"));
        verify(footer.text.includes("© OpenStreetMap contributors"));
        weatherFrame("ok", exampleData("config"));
        verify(footer.text.includes("Open-Meteo"));
        verify(!footer.text.includes("OpenStreetMap"));
    }

    // Default (layout.md "weather"): the place, the reading, the daylight bar, the six tiles and the
    // credit; no status line.
    function test_tabDefaultShowsTheReadingTilesAndDaylight() {
        Backend.now = 1792941720000 - 71 * 60000;
        const made = tab();
        const shown = shownTexts(made);
        for (const text of ["Stockholm", "10°C", "Feels like 8°C", "Daylight", "Sunrise " + clock(1792909440000), "Sunset " + clock(1792941720000), "Sun sets in 1 h 11 min", "Conditions", "Wind", "(SW) 15 km/h", "Precipitation", "0.0 mm", "Humidity", "81%", "UV Index", "1", "Visibility", "24 km", "Pressure", "1012 hPa", "Weather data by Open-Meteo.com · © OpenStreetMap contributors"])
            verify(shown.includes(text), text + " is not shown: " + JSON.stringify(shown));
        for (const text of ["Sunrise", "Sunset"])
            verify(!shown.includes(text), "a tile still holds " + text);
        compare(named(made, "statusLine").visible, false);
        compare(named(made, "loading").visible, false);
        compare(named(made, "now").visible, true);
    }

    function test_tabStaleWarnsOverTheLastValues() {
        weatherFrame("stale", exampleData("geoclue"), {
            code: "fetch_failed",
            message: "the forecast server did not answer"
        });
        const made = tab();
        const line = named(made, "statusLine");
        compare(line.visible, true);
        compare(line.kind, "warn");
        compare(line.text, "As of 10:55: the forecast server did not answer");
        verify(shownTexts(made).includes("10°C"));
    }

    function test_tabAxonDownWarnsOverTheLastValues() {
        const made = tab();
        Backend.downSince = tc.observedAt + 2 * 60 * 1000;
        Backend.up = false;
        const line = named(made, "statusLine");
        compare(line.visible, true);
        compare(line.kind, "warn");
        compare(line.text, "axon is not running, as of 10:57");
        verify(shownTexts(made).includes("10°C"));
    }

    function test_tabNoLocationAsksForOneWithEveryValueUnknown() {
        forgetData();
        weatherFrame("unconfigured", null, {
            code: "not_configured",
            message: "no location"
        });
        const made = tab();
        const line = named(made, "statusLine");
        compare(line.visible, true);
        compare(line.kind, "info");
        compare(line.text, "Set a location");
        compare(named(made, "temp").text, "--");
        compare(named(made, "feelsLike").text, "Feels like --");
        compare(named(made, "relocateButton").visible, true);
        compare(named(made, "relocateButton").enabled, true);
        compare(named(made, "daylightText").text, "");
    }

    function test_tabRelocatingDimsTheButtonAndSaysSo() {
        const made = tab();
        compare(named(made, "relocating").visible, false);
        weatherFrame("ok", runningData());
        compare(named(made, "relocateButton").enabled, false);
        compare(named(made, "relocating").visible, true);
        compare(named(made, "relocating").text, "Finding your location…");
    }

    function test_tabOffShowsOnlyItsLine() {
        weatherFrame("unconfigured", null, {
            code: "disabled",
            message: "weather is off"
        });
        const made = tab();
        const line = named(made, "statusLine");
        compare(line.visible, true);
        compare(line.kind, "info");
        compare(line.text, "Weather is off. Turn it on in the axon settings.");
        compare(named(made, "now").visible, false);
        compare(named(made, "conditions").visible, false);
        compare(named(made, "attribution").visible, false);
        compare(named(made, "relocateError").visible, false);
    }

    function test_tabLoadingShowsOnlyTheProgressLine() {
        forgetData();
        weatherFrame("starting", null);
        const made = tab();
        compare(named(made, "loading").visible, true);
        verify(shownTexts(made).includes("Loading"));
        compare(named(made, "statusLine").visible, false);
        compare(named(made, "now").visible, false);
        compare(named(made, "conditions").visible, false);
    }

    // Nothing scrolls (layout.md "Frame"): with the status line and the relocate error both shown, every
    // shown text lies inside the tab and keeps its words.
    function test_tabHoldsEveryLineInItsFrame() {
        const failed = exampleData("geoclue");
        failed.relocate = {
            state: "failed",
            started_at: null,
            error: {
                code: "unavailable",
                message: "no location fix within 30 s"
            }
        };
        weatherFrame("stale", failed, {
            code: "fetch_failed",
            message: "the forecast server did not answer"
        });
        const made = tab();
        compare(named(made, "relocateError").visible, true);
        for (const item of descendants(made).filter(child => typeof child.text === "string" && child.text !== "" && onScreen(child, made))) {
            const corner = item.mapToItem(made, 0, 0);
            const far = item.mapToItem(made, item.width, item.height);
            verify(corner.x >= -0.5 && corner.y >= -0.5 && far.x <= made.width + 0.5 && far.y <= made.height + 0.5, item.text + " lies at " + corner + " to " + far);
            verify(!item.truncated, item.text + " is cut");
        }
    }

    // Coming into view: the reading rises and fades in, the six tiles after it one by one, and the
    // daylight bar fills to the hour; each lands at rest.
    function test_tabOpenRisesTheReadingThenTheTiles() {
        Backend.now = 1792941720000 - 71 * 60000;
        const made = openedTab();
        const now = named(made, "now");
        const cards = tiles(made);
        compare(cards.length, 6);
        const fill = named(made, "daylightFill");
        const full = named(made, "daylightTrack").width * made.daylight.at;
        wait(100);
        verify(now.opacity > 0 && now.opacity < 1, "the reading fades in: " + now.opacity);
        verify(lift(now, made) > 0.01, "the reading rises: " + lift(now, made));
        verify(cards[5].opacity < cards[0].opacity, "the tiles come one after another: " + cards.map(card => card.opacity));
        verify(fill.width > 0 && fill.width < full - 0.5, "the daylight bar fills: " + fill.width + " of " + full);
        tryVerify(() => cards.every(card => card.opacity === 1) && now.opacity === 1, 3000);
        tryVerify(() => cards.every(card => Math.abs(lift(card, made)) < 0.01) && Math.abs(lift(now, made)) < 0.01, 3000);
        tryVerify(() => Math.abs(fill.width - full) < 0.01, 3000);
    }

    // A value that changes fades in on its own tile or line; the others stay as they are.
    function test_tabChangedValueFadesIn() {
        const made = openedTab();
        const cards = tiles(made);
        tryVerify(() => cards.every(card => card.opacity === 1), 3000);
        const temp = named(made, "temp");
        const humidity = cards.find(card => card.title === "Humidity");
        const wind = cards.find(card => card.title === "Wind");
        const changed = exampleData("geoclue");
        changed.current.temp = 12.4;
        changed.current.humidity_pct = 70;
        weatherFrame("ok", changed);
        compare(temp.text, "12°C");
        compare(humidity.value, "70%");
        wait(100);
        verify(temp.opacity < 1, "the new temperature fades in: " + temp.opacity);
        verify(humidity.valueItem.opacity < 1, "the new humidity fades in: " + humidity.valueItem.opacity);
        compare(wind.valueItem.opacity, 1, "an unchanged value does not move");
        compare(humidity.opacity, 1, "the tile itself stays");
        tryCompare(temp, "opacity", 1, 3000);
        tryCompare(humidity.valueItem, "opacity", 1, 3000);
    }

    // While the place is being found the relocate crosshair turns; after, it stands upright.
    function test_tabRelocateIconTurnsWhileRelocating() {
        const made = openedTab();
        const icon = named(made, "relocateIcon");
        compare(icon.rotation, 0);
        weatherFrame("ok", runningData());
        wait(150);
        verify(icon.rotation > 0, "it turns: " + icon.rotation);
        weatherFrame("ok", exampleData("geoclue"));
        compare(icon.rotation, 0);
    }

    // A click during the motion acts: the relocate button answers while the reading is still rising.
    function test_tabClickDuringTheOpeningActs() {
        const made = openedTab();
        wait(50);
        const now = named(made, "now");
        verify(now.opacity < 1, "still coming in");
        mouseClick(named(made, "relocateButton"));
        const asked = Backend.calls.filter(call => call.method === "weather.relocate");
        compare(asked.length, 1);
        asked[0].done({
            ok: true,
            result: null
        });
        weatherFrame("ok", exampleData("geoclue"));
        compare(Weather.relocating, false);
    }

    // Reduced motion: the tab opens at rest, values change in place, the crosshair stands still.
    function test_tabReducedMotionSnaps() {
        Backend.now = 1792941720000 - 71 * 60000;
        const made = tab();
        made.reducedMotion = true;
        motion(1000);
        made.shown = true;
        const now = named(made, "now");
        compare(now.opacity, 1);
        compare(lift(now, made), 0);
        for (const card of tiles(made)) {
            compare(card.opacity, 1);
            compare(lift(card, made), 0);
        }
        compare(named(made, "daylightFill").width, named(made, "daylightTrack").width * made.daylight.at);
        const changed = exampleData("geoclue");
        changed.current.temp = 12.4;
        weatherFrame("ok", changed);
        compare(named(made, "temp").opacity, 1);
        weatherFrame("ok", runningData());
        wait(150);
        compare(named(made, "relocateIcon").rotation, 0);
    }

    // The named animation under `item`, read while it runs.
    function animation(item, name) {
        const found = findChild(item, name);
        verify(found !== null, "no animation named " + name);
        return found;
    }

    // Coming into view is a region-sized move on the spatial durations (the live 350, 500 and 650; every
    // other token 200): the reading and each tile rise and fade over the default one, the tiles 80 ms
    // apart; the daylight bar fills over the slow one; a changed value fades over the fast one.
    function test_tabMotionTakesTheSpatialDurations() {
        Backend.now = 1792941720000 - 71 * 60000;
        const made = tab();
        made.reducedMotion = false;
        tokens(350, 500, 650, 200);
        made.shown = true;
        const curves = Appearance.animationCurves;
        const reading = animation(made, "nowIn");
        verify(reading.running, "the reading comes in");
        compare(animation(reading, "fade").duration, curves.expressiveDefaultSpatialDuration);
        compare(animation(reading, "rise").duration, curves.expressiveDefaultSpatialDuration);
        const cards = tiles(made);
        compare(cards.length, 6);
        for (const card of cards) {
            const rise = animation(card, "tileIn");
            verify(rise.running, card.title + " comes in");
            compare(animation(rise, "fade").duration, curves.expressiveDefaultSpatialDuration, card.title);
            compare(animation(rise, "rise").duration, curves.expressiveDefaultSpatialDuration, card.title);
            compare(rise.delay, 80 * (cards.indexOf(card) + 1), card.title + " waits its turn");
        }
        const fill = animation(made, "daylightFillMotion");
        verify(fill.running, "the daylight bar fills");
        compare(fill.duration, curves.expressiveSlowSpatialDuration);
        tryVerify(() => !fill.running && cards.every(card => !animation(card, "tileIn").running), 3000);
        const changed = exampleData("geoclue");
        changed.current.temp = 12.4;
        changed.current.humidity_pct = 70;
        weatherFrame("ok", changed);
        verify(animation(made, "tempFade").running, "the temperature fades in");
        compare(animation(animation(made, "tempFade"), "fade").duration, curves.expressiveFastSpatialDuration);
        const humidity = animation(cards.find(card => card.title === "Humidity"), "valueFade");
        verify(humidity.running, "the humidity fades in");
        compare(animation(humidity, "fade").duration, curves.expressiveFastSpatialDuration);
    }

    // Lays out every item under `item`: a layout places its children at its own polish, not at once.
    function laidOut(item) {
        const all = [item];
        for (let at = 0; at < all.length; at++) {
            waitForItemPolished(all[at]);
            for (const child of all[at].children)
                all.push(child);
        }
    }

    // The relocate button ends the place's row, so a short place name and a long one leave it where it is.
    function test_tabRelocateButtonStandsStillForAnyPlace() {
        const made = tab();
        made.shown = true;
        const relocate = named(made, "relocateButton");
        verify(relocate.visible, "the place came from geoclue, so it can be found again");
        const at = () => relocate.mapToItem(made, 0, 0).x;
        const short = exampleData("geoclue");
        short.location.name = "Ed";
        weatherFrame("ok", short);
        laidOut(made);
        const shortAt = at();
        const long = exampleData("geoclue");
        long.location.name = "Invented Upper Långträsk by the Long Lake";
        weatherFrame("ok", long);
        laidOut(made);
        verify(textItem(made, "Invented Upper Långträsk by the Long Lake") !== undefined);
        compare(at(), shortAt);
    }
}
