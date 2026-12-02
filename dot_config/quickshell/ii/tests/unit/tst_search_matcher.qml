import QtQuick
import QtTest
import Quickshell
import qs.modules.settings
import qs.services

// The real ServicesConfig.qml's matcher switch and the real AppSearch and Emojis singletons, fed
// `config` snapshots through the stand-in Backend of fakes/Backend.qml: the app and emoji search follow
// clipboard.search.matcher, and the switch writes it only on a click and is disabled while the config is not writable. The apps are fakes/clipboard's
// DesktopEntry objects. Nothing here depends on time. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "SearchMatcher"
    visible: true
    when: windowShown
    width: 800
    height: 1600

    Component {
        id: entryComponent
        DesktopEntry {}
    }

    Component {
        id: settingsComponent
        ServicesConfig {
            width: 700
        }
    }

    property double rev: 0
    readonly property string switchText: "Use Levenshtein distance-based algorithm instead of fuzzy"

    function initTestCase() {
        DesktopEntries.applications.values = ["Firefox", "GIMP", "Files"].map(name => entryComponent.createObject(tc, {
                name: name
            }));
    }

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        configFrame("fuzzy", []);
    }

    function configFrame(matcher, issues) {
        tc.rev += 1;
        AxonConfig.topic._apply({
            t: "snapshot",
            topic: "config",
            rev: tc.rev,
            status: "ok",
            source: "live",
            observed_at: 1000,
            error: null,
            data: {
                values: {
                    clipboard: {
                        enabled: true,
                        max_items: 750,
                        search: {
                            matcher: matcher
                        }
                    }
                },
                issues: issues
            }
        });
    }

    function appNames(query) {
        return AppSearch.fuzzyQuery(query).map(entry => entry.name);
    }

    function emojiList() {
        const list = [];
        for (let index = 0; index < 150; index++)
            list.push(index === 120 ? "🦊 fox face" : "🙂 smiley number " + index);
        return list;
    }

    function findSwitch(page) {
        const found = [];
        const visit = item => {
            if (item.text === tc.switchText && item.checked !== undefined)
                found.push(item);
            for (const child of item.children ?? [])
                visit(child);
        };
        visit(page);
        compare(found.length, 1);
        return found[0];
    }

    function configSets() {
        return Backend.calls.filter(call => call.method === "config.set");
    }

    function test_appSearchFollowsTheMatcher() {
        compare(appNames("fierfox"), []);
        configFrame("levenshtein", []);
        compare(appNames("fierfox")[0], "Firefox");
    }

    function test_emojiLevenshteinFindsAnEmojiPastTheHundredth() {
        Emojis.list = emojiList();
        configFrame("levenshtein", []);
        const found = Emojis.fuzzyQuery("fxo face");
        verify(found.indexOf("🦊 fox face") >= 0, JSON.stringify(found.slice(0, 5)));
        Emojis.list = [];
    }

    function test_emojiLevenshteinBranchReturnsScoredResultsWithoutReferenceError() {
        failOnWarning(/.*/);
        Emojis.list = emojiList();
        configFrame("levenshtein", []);
        const found = Emojis.fuzzyQuery("fox fcae");
        compare(found[0], "🦊 fox face");
        verify(found.length < 150, "the threshold drops what does not match");
        Emojis.list = [];
    }

    function test_switchingBackToFuzzyChangesResultsOnTheNextQuery() {
        configFrame("levenshtein", []);
        compare(appNames("fierfox")[0], "Firefox");
        configFrame("fuzzy", []);
        compare(appNames("fierfox"), []);
        compare(appNames("fire")[0], "Firefox");
    }

    function test_matcherSwitchWritesOnlyOnAClick() {
        const page = createTemporaryObject(settingsComponent, tc);
        const control = findSwitch(page);
        compare(control.checked, false);
        configFrame("fuzzy", []);
        configFrame("levenshtein", []);
        compare(control.checked, true);
        configFrame("fuzzy", []);
        compare(configSets(), []);

        control.clicked();
        compare(configSets().length, 1);
        compare(configSets()[0].args, {
            key: "clipboard.search.matcher",
            value: "levenshtein"
        });
        compare(control.checked, true);
        configSets()[0].done({
            ok: true,
            result: null
        });
        configFrame("levenshtein", []);
        compare(control.checked, true);

        control.clicked();
        compare(configSets().length, 2);
        compare(configSets()[1].args, {
            key: "clipboard.search.matcher",
            value: "fuzzy"
        });
        compare(control.checked, false);
    }

    function test_matcherSwitchDisabledWhileConfigNotWritable() {
        const page = createTemporaryObject(settingsComponent, tc);
        const control = findSwitch(page);
        compare(control.enabled, true);
        configFrame("fuzzy", [
            {
                path: "/home/u/.config/axon/axon.toml",
                line: 3,
                column: 1,
                key: "clipboard.search.matcher",
                message: "unknown variant"
            }
        ]);
        compare(control.enabled, false);
        configFrame("fuzzy", []);
        compare(control.enabled, true);
    }
}
