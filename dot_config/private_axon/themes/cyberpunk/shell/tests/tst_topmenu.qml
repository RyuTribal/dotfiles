import QtQuick
import QtTest
import Quickshell.Io
import qs.lib.axon
import qs.lib.shell
import qs.lib.theme
import qs.lib.topics
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.topmenu
import "cyberpunk.js" as Cyberpunk

// The cyberpunk top menu over FakeAxon and axon's goldens: the strip is Media, Calendar, Weather and
// Stats and the pages follow it; an opener's tab is selected and an unknown one logged; the last tab
// comes back; Ctrl+PgUp/PgDn switch; the underline slides on Motion's underline durations; the foot's
// right side is the page's; media.spectrum is wanted only on Media; the deck's controls, the weather's
// relocate and the stats' thresholds act on and show axon's data.
TestCase {
    id: tc
    name: "CyberpunkTopMenu"
    visible: true
    when: windowShown
    width: 860
    height: 520

    // The goldens' own clock: the claude windows were observed at this instant.
    readonly property double fixtureNow: 1792922441000

    Component {
        id: menuComponent
        TopMenu {}
    }

    // The pages at the size the menu gives them (828 by 399), in this window, so the pointer reaches them.
    Component {
        id: mediaComponent
        MediaPage {
            width: 828
            height: 399
            showing: true
        }
    }

    Component {
        id: weatherComponent
        WeatherPage {
            width: 828
            height: 399
            showing: true
        }
    }

    Component {
        id: statsComponent
        StatsPage {
            width: 828
            height: 399
            showing: true
        }
    }

    function make(component) {
        const item = createTemporaryObject(component, tc);
        verify(item !== null);
        waitForItemPolished(item);
        return item;
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
        Popups.close(Popups.current);
        Axon.up = true;
        Axon.now = fixtureNow;
        Axon.calls = [];
        Axon.attachments = [];
        Axon.replayLast = true;
        for (const topic of ["calendar", "weather", "claude", "claude.stats", "resources", "config"])
            Axon.serve(topic);
        serveMedia();
    }

    // The media golden without its cover paths: they name files this machine does not have, and an Image
    // that cannot open its file warns.
    function serveMedia() {
        const media = Axon.fixture("media");
        for (const player of media.players)
            player.art_path = null;
        Axon.serve("media", {
            data: media
        });
    }

    function cleanup() {
        Axon.replayLast = false;
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    function card(menu) {
        return descendants(menu.contentItem).find(item => item.pages !== undefined && item.strip !== undefined) ?? null;
    }

    function named(item, name) {
        const found = descendants(item).find(child => child.objectName === name);
        verify(found !== undefined, "no item named " + name);
        return found;
    }

    function typeName(object) {
        return String(object).split("_QML")[0].split("(")[0];
    }

    function open(args) {
        const menu = createTemporaryObject(menuComponent, tc);
        Popups.open("top_menu", args);
        tryVerify(() => menu.visible);
        tryVerify(() => card(menu).width > 0);
        waitForItemPolished(card(menu));
        return menu;
    }

    function page(menu, index) {
        return card(menu).pages.itemAt(index);
    }

    function test_stripIsMediaCalendarWeatherStats() {
        const menu = open();
        const strip = card(menu).strip;
        compare(strip.tabs.map(tab => tab.name), ["Media", "Calendar", "Weather", "Stats"]);
        compare(strip.tabs.map(tab => tab.icon), ["music_note", "calendar_month", "partly_cloudy_day", "monitoring"]);
        const pages = card(menu).pages;
        compare(pages.contentChildren.map(typeName), ["MediaPage", "CalendarPage", "WeatherPage", "StatsPage"]);
        strip.picked(2);
        compare(pages.currentIndex, 2);
        compare(menu.tab, 2);
    }

    // The strip keeps the panel's width whichever page shows: no page's foot may widen the column it
    // sits in (the long weather credit once did).
    function test_stripFitsThePanelOnEveryTab() {
        const menu = open();
        const strip = card(menu).strip;
        compare(card(menu).panel.width, 860);
        for (const id of ["media", "calendar", "weather", "stats"]) {
            Popups.open("top_menu", {
                tab: id
            });
            waitForItemPolished(card(menu));
            compare(strip.width, 860 - 32, id);
        }
    }

    function test_openerTabSelectsAndAnUnknownOneIsLogged() {
        const menu = open();
        const ids = ["media", "calendar", "weather", "stats"];
        for (const id of ids.slice().reverse()) {
            Popups.open("top_menu", {
                tab: id
            });
            compare(menu.tab, ids.indexOf(id), id);
            compare(card(menu).pages.currentIndex, ids.indexOf(id), id);
        }
        ignoreWarning("top_menu: unknown tab name: timer");
        Popups.open("top_menu", {
            tab: "timer"
        });
        compare(menu.tab, 0);
    }

    function test_theLastTabComesBackOnTheNextOpen() {
        const menu = open({
            tab: "stats"
        });
        Popups.close("top_menu");
        tryVerify(() => !menu.visible);
        Popups.open("top_menu");
        tryVerify(() => menu.visible);
        compare(menu.tab, 3);
        compare(card(menu).pages.currentIndex, 3);
    }

    // The underline slides to the selected tab over Motion.underline, and over the floor when tabs are
    // switched faster than that.
    function test_underlineSlidesOnTheUnderlineToken() {
        const menu = open({
            tab: "media"
        });
        const strip = card(menu).strip;
        menu.tab = 2;
        compare(strip._moveDuration, 450);
        tryCompare(strip.underline, "x", 2 * (strip.tabWidth + strip.gap), 2000);
        menu.tab = 3;
        compare(strip._moveDuration, 450);
        menu.tab = 1;
        compare(strip._moveDuration, 200, "a switch inside the slide takes the floor");
        tryCompare(strip.underline, "x", strip.tabWidth + strip.gap, 2000);
        compare(strip.underline.width, strip.tabWidth);
    }

    function test_footIsThePagesOwn() {
        const menu = open({
            tab: "media"
        });
        const texts = () => descendants(named(card(menu), "foot")).filter(child => typeof child.text === "string" && child.visible && child.text !== "").map(child => child.text);
        verify(texts().includes("On seek bar · ±5 s"), JSON.stringify(texts()));
        Popups.open("top_menu", {
            tab: "weather"
        });
        verify(texts().includes("Weather data by Open-Meteo.com · © OpenStreetMap contributors"), JSON.stringify(texts()));
        verify(!texts().includes("On seek bar · ±5 s"));
        Popups.open("top_menu", {
            tab: "calendar"
        });
        for (const label of ["Add", "Today", "Mute", "Month"])
            verify(texts().includes(label), label + " in " + JSON.stringify(texts()));
    }

    function test_spectrumOnlyWhileMediaShows() {
        const menu = open({
            tab: "media"
        });
        verify(Axon.attachments.includes("+media.spectrum"));
        Popups.open("top_menu", {
            tab: "weather"
        });
        compare(Axon.attachments.filter(entry => entry.endsWith("media.spectrum")), ["+media.spectrum", "-media.spectrum"]);
    }

    // The deck follows the active player (Brave in the golden) until a row is picked; its controls call
    // media.* with the shown player's id, and a control the player cannot use calls nothing.
    function test_deckControlsCallMediaForTheShownPlayer() {
        const media = make(mediaComponent);
        compare(named(media, "playerTitle").text, "Mitt hjärta är ditt");
        compare(named(media, "playerCount").text, "2");
        mouseClick(named(media, "playPauseButton"));
        compare(Axon.callsTo("media.play_pause").map(call => call.args.player), ["brave.instance3292441"]);
        compare(named(media, "shuffleButton").enabled, false, "Brave has no shuffle");
        mouseClick(named(media, "shuffleButton"));
        compare(Axon.callsTo("media.set_shuffle").length, 0);

        const mpvRow = descendants(media).find(child => typeName(child) === "PlayerRow" && child.player?.id === "mpv.instance81234");
        mouseClick(mpvRow);
        compare(media.playerId, "mpv.instance81234");
        tryCompare(named(media, "playerTitle"), "text", "lecture-07.mkv");
        compare(named(media, "playPauseButton").symbol, "play_arrow", "mpv is paused");
        mouseClick(named(media, "shuffleButton"));
        compare(Axon.callsTo("media.set_shuffle").map(call => call.args), [
            {
                player: "mpv.instance81234",
                on: true
            }
        ]);
        mouseClick(named(media, "loopButton"));
        compare(Axon.callsTo("media.set_loop")[0].args.loop, "playlist");
        compare(named(media, "nextButton").enabled, false, "mpv cannot go next");
    }

    function test_seekBarWheelSeeksFiveSeconds() {
        const deck = descendants(make(mediaComponent)).find(child => typeName(child) === "PlayerDeck");
        mouseWheel(deck.seekArea, 20, 10, 0, -120);
        mouseWheel(deck.seekArea, 20, 10, 0, 120);
        compare(Axon.callsTo("media.seek").map(call => call.args.offset_ms), [-5000, 5000]);
    }

    function test_axonDownTakesNoClick() {
        const media = make(mediaComponent);
        Axon.up = false;
        mouseClick(named(media, "playPauseButton"));
        compare(Axon.callsTo("media.play_pause").length, 0);
        Axon.up = true;
    }

    function test_noPlayerShowsTheEmptyPlate() {
        const media = make(mediaComponent);
        Axon.serve("media", {
            data: {
                active_id: null,
                players: []
            }
        });
        tryCompare(named(media, "noPlayer"), "visible", true);
        compare(descendants(media).filter(child => typeName(child) === "PlayerDeck").length, 0, "no deck without a player");
    }

    function test_weatherShowsTheReadingAndRelocates() {
        const weather = make(weatherComponent);
        compare(named(weather, "temp").text, "10°C");
        compare(named(weather, "feelsLike").text, "8°C");
        compare(named(weather, "city").text, "Stockholm");
        compare(descendants(weather).filter(child => child.objectName === "tileValue").map(child => child.text), ["(SW) 15 km/h", "0.0 mm", "81%", "1", "24 km", "1012 hPa"]);
        mouseClick(named(weather, "relocateButton"));
        compare(Axon.callsTo("weather.relocate").length, 1);
        tryCompare(named(weather, "relocating"), "visible", true);
    }

    function test_weatherOffShowsOnlyItsLine() {
        const weather = make(weatherComponent);
        Axon.serve("weather", {
            status: "unconfigured",
            error: {
                code: "disabled",
                message: "weather is off"
            },
            data: null
        });
        tryCompare(named(weather, "statusLine"), "text", "Weather is off. Turn it on in the axon settings.");
        compare(named(weather, "now").visible, false);
        compare(weather.foot.length, 0, "no credit without data");
    }

    function test_statsShowTheWindowsAndThresholds() {
        const stats = make(statsComponent);
        compare(Axon.callsTo("claude.refresh").map(call => call.args.if_older_than_ms), [60000]);
        compare(descendants(stats).filter(child => child.objectName === "windowPct").map(child => child.text), ["42%", "23%"]);
        compare(named(stats, "liveWord").text, "Live");
        const cpu = named(named(stats, "cpuGauge"), "gaugeValue");
        compare(cpu.text, "12%");
        compare(cpu.hot, false);
        const hot = Axon.fixture("resources");
        hot.cpu.usage_pct = 95;
        hot.cpu.temp_c = 86;
        Axon.serve("resources", {
            data: hot
        });
        tryCompare(cpu, "hot", true);
        compare(named(named(stats, "temperatureGauge"), "gaugeValue").text, "86°C");
        compare(named(named(stats, "temperatureGauge"), "gaugeValue").hot, true);
        compare(named(named(stats, "memoryGauge"), "gaugeValue").hot, false);
        compare(named(named(stats, "cpuGauge"), "gaugeMeter").warnAt, Math.round(0.9 * named(named(stats, "cpuGauge"), "gaugeMeter").count));
    }

    function test_statsTrendAndTopProjects() {
        const stats = make(statsComponent);
        compare(named(stats, "todayTokens").text, "41.3M");
        compare(named(stats, "todayCost").text, "$38.17");
        compare(named(stats, "trend").children.filter(child => child.width === 4).length, 2);
    }
}
