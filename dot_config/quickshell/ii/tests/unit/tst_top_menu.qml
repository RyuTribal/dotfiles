import QtQuick
import QtQuick.Controls
import QtTest
import qs
import qs.modules.topMenu

// The top menu's strip and pages: the real TopMenuContent.qml with the real WeatherTab and stand-ins
// for the other tabs and the strip (backend_tests.sh, weather_root). The strip is Media, Calendar,
// Weather and Stats; the timer is gone. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "TopMenu"
    visible: true
    when: windowShown
    width: 860
    height: 520

    Component {
        id: contentComponent
        TopMenuContent {
            scopeRoot: null
        }
    }

    function init() {
        GlobalStates.topMenuTab = "";
        GlobalStates.topMenuOpen = true;
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    function typeName(object) {
        return String(object).split("_QML")[0].split("(")[0];
    }

    function make() {
        const content = createTemporaryObject(contentComponent, tc);
        verify(content !== null);
        return content;
    }

    function strip(content) {
        const found = descendants(content).filter(child => typeName(child) === "PrimaryTabBar");
        compare(found.length, 1);
        return found[0];
    }

    function pages(content) {
        const found = descendants(content).filter(child => child instanceof SwipeView);
        compare(found.length, 1);
        return found[0].contentChildren;
    }

    function test_stripIsMediaCalendarWeatherStats() {
        const buttons = strip(make()).tabButtonList;
        compare(buttons.map(button => button.name), ["Media", "Calendar", "Weather", "Stats"]);
        compare(buttons.map(button => button.icon), ["music_note", "calendar_month", "partly_cloudy_day", "monitoring"]);
    }

    function test_pagesFollowTheStrip() {
        compare(pages(make()).map(typeName), ["MediaTab", "CalendarTab", "WeatherTab", "StatsTab"]);
    }

    // The tab-jump API (GlobalStates.topMenuTab, set by the bar's pills and `qs ipc call topMenu
    // openTab`) selects the tab of that id and consumes the request.
    function test_tabJumpSelectsEachTabById() {
        const content = make();
        const ids = ["media", "calendar", "weather", "stats"];
        for (const id of ids.slice().reverse()) {
            GlobalStates.topMenuTab = id;
            compare(content.selectedTab, ids.indexOf(id), id);
            compare(GlobalStates.topMenuTab, "");
        }
    }

    function test_timerIsNoTab() {
        const content = make();
        GlobalStates.topMenuTab = "weather";
        ignoreWarning(/unknown tab name: timer/);
        GlobalStates.topMenuTab = "timer";
        compare(content.selectedTab, 2);
        compare(GlobalStates.topMenuTab, "");
    }
}
