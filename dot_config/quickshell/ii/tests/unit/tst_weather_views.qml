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
// through the stand-in Backend: the bar's icon and temperature, the popup and calendar pane's
// WeatherContent, the pane's relocate button, BarContent's weather group and BarConfig's weather
// switch, which writes axon's `weather.enabled` through the real AxonConfig. Run it through
// backend_tests.sh.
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

    Component {
        id: calendarComponent
        CalendarTab {
            width: 700
            height: 400
        }
    }

    // The top menu's tab as TopMenu.qml draws it: 860 px wide, less the case harness's 12 px margins.
    Component {
        id: menuTabComponent
        CalendarTab {
            width: 836
            height: 456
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

    // The WeatherContent of the calendar pane, the one place its relocate button can be clicked.
    function pane() {
        const tab = createTemporaryObject(calendarComponent, tc);
        const panes = descendants(tab).filter(child => typeName(child) === "WeatherContent");
        compare(panes.length, 1);
        return panes[0];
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

    function test_barClickOpensCalendarTab() {
        const bar = createTemporaryObject(barComponent, tc);
        mouseClick(bar, 5, 5);
        compare(GlobalStates.topMenuTab, "calendar");
        compare(GlobalStates.topMenuOpen, true);
    }

    function test_contentCardsBindTheFacade() {
        const content = createTemporaryObject(contentComponent, tc);
        const shown = texts(content);
        for (const text of ["Stockholm", "10°C • Feels like 8°C", "1", "(SW) 15 km/h", "0.0 mm", "81%", "24 km", "1012 hPa", clock(1792909440000), clock(1792941720000)])
            verify(shown.includes(text), text + " is not shown: " + JSON.stringify(shown));
    }

    function test_relocateButtonVisibleBusyAndCalls() {
        const content = pane();
        const button = named(content, "relocateButton");
        compare(typeName(button), "CalendarHeaderButton");
        compare(button.forceCircle, true);
        compare(button.tooltipText, "Find my location again");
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
        const content = pane();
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
        const button = named(pane(), "relocateButton");
        weatherFrame("ok", runningData());
        compare(button.enabled, false);
        weatherFrame("failed", null, {
            code: "engine_failed",
            message: "panicked at actor.rs"
        });
        compare(button.enabled, true);
    }

    function test_relocateButtonNotBusyWhenAxonIsDown() {
        const button = named(pane(), "relocateButton");
        weatherFrame("ok", runningData());
        compare(button.enabled, false);
        Backend.downSince = tc.observedAt + 2 * 60 * 1000;
        Backend.up = false;
        compare(button.enabled, true);
    }

    function test_relocateErrorUnderTheHeader() {
        const content = pane();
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

    function test_weatherPaneUnchanged() {
        const tab = createTemporaryObject(calendarComponent, tc);
        compare(tab.children.length, 2);
        const calendarPane = tab.children[0];
        const weatherPane = tab.children[1];
        compare(calendarPane.children.map(typeName), ["CalendarList"]);
        compare(calendarPane.Layout.horizontalStretchFactor, 3);
        compare(weatherPane.Layout.horizontalStretchFactor, 2);
        compare(weatherPane.color, Appearance.colors.colLayer1);
        compare(weatherPane.radius, Appearance.rounding.normal);
        compare(weatherPane.clip, true);
        compare(weatherPane.children.map(typeName), ["WeatherContent"]);
        const content = weatherPane.children[0];
        compare(content.textColor, Appearance.colors.colOnLayer1);
        compare(content.relocatable, true);
        verify(Math.abs(content.x + content.width / 2 - weatherPane.width / 2) < 1, "centred across");
        verify(Math.abs(content.y + content.height / 2 - weatherPane.height / 2) < 1, "centred down");
        verify(texts(content).includes("Stockholm"));
    }

    // The weather pane's every line lies inside it, the engine's long failure line included (Task 7's
    // step 3 crops: "Feels like" and the status line cut at the pane's left edge).
    function test_weatherPaneHoldsItsContentWithALongStatusLine() {
        weatherFrame("stale", exampleData("geoclue"), {
            code: "internal",
            message: "Weather engine failed: 5 failures in 60 s; last: internal: No such file or directory (os error 2)"
        });
        const tab = createTemporaryObject(menuTabComponent, tc);
        const weatherPane = tab.children[1];
        waitForItemPolished(tab);
        const statusLine = named(weatherPane, "statusLine");
        compare(statusLine.visible, true);
        for (const find of [() => named(weatherPane, "statusLine"), () => named(weatherPane, "attribution"), () => textItem(weatherPane, "Stockholm"), () => named(weatherPane, "temp")]) {
            const item = find();
            const left = item.mapToItem(weatherPane, 0, 0).x;
            const right = item.mapToItem(weatherPane, item.width, 0).x;
            verify(left >= 0 && right <= weatherPane.width + 0.5, (item.text ?? "") + " spans " + left + " to " + right + " in a pane " + weatherPane.width + " wide");
            verify(item.contentWidth <= item.width + 0.5, (item.text ?? "") + " is " + item.contentWidth + " wide in " + item.width);
        }
    }

    function test_calendarPaneSharesTheContent() {
        const content = pane();
        verify(texts(content).includes("Stockholm"));
        const button = named(content, "relocateButton");
        compare(typeName(button), "CalendarHeaderButton");
        compare(button.visible, true);
    }
}
