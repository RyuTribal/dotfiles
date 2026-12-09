import QtQuick
import QtTest
import Quickshell
import Quickshell.Io
import qs.lib.config
import qs.lib.theme
import qs.themes.cyberpunk.shell
import qs.themes.cyberpunk.shell.kit
import "cyberpunk.js" as Cyberpunk

// The reload toast and the config error toast (SystemDialogs board): a success is the quiet panel with a
// cyan tick that leaves after a second, a failure the danger plate with the error and its glitch bands,
// held while hovered and dismissed by a click; a broken config.json is the plate with no countdown.
TestCase {
    id: tc
    name: "CyberpunkDialogs"
    when: windowShown

    Component {
        id: popupComponent
        ReloadPopup {}
    }

    Component {
        id: configComponent
        ConfigErrorToast {}
    }

    function initTestCase() {
        Theme.mode;
        Cyberpunk.load(FileViewProbe.find("/axon/theme/current/iris.json"), Theme.fallback);
    }

    function init() {
        failOnWarning(/./);
    }

    function loadConfig(content) {
        Config.ready;
        const view = FileViewProbe.find("/iris/config.json");
        view.content = content;
        view.loaded();
    }

    function toastOf(scope) {
        return findChild(scope.window.contentItem, "toast");
    }

    function named(item, name) {
        return findChild(item, name);
    }

    function test_aReloadShowsTheQuietToastThenHides() {
        const popup = createTemporaryObject(popupComponent, tc);
        compare(popup.shown, false);
        Quickshell.reloadCompleted();
        compare(popup.shown, true);
        const toast = toastOf(popup);
        verify(!toast.danger);
        compare(named(toast, "toastPlate").fill, Neon.panel);
        compare(named(toast, "toastKicker").text, "reload");
        compare(named(toast, "toastHeadline").text, "iris reloaded");
        verify(named(toast, "toastHeadline").visible);
        verify(!named(toast, "toastGlitch").visible);
        verify(!named(toast, "toastDetail").visible);
        compare(toast.cardWidth, 300);
        tryCompare(popup, "shown", false, 3000);
    }

    function test_aFailedReloadIsTheDangerPlateWithTheError() {
        const popup = createTemporaryObject(popupComponent, tc);
        Quickshell.reloadFailed("shell.qml:3: Expected token }");
        const toast = toastOf(popup);
        verify(toast.danger);
        compare(named(toast, "toastPlate").fill, Neon.redHi);
        compare(named(toast, "toastGlitch").text, "Reload failed");
        verify(named(toast, "toastGlitch").visible);
        compare(named(toast, "toastDetail").text, "shell.qml:3: Expected token }");
        compare(toast.cardWidth, 540);
        tryVerify(() => toast.children.filter(child => child.objectName === "glitchBand").length === 2);
        wait(1500);
        compare(popup.shown, true);
    }

    function test_theCountdownRunsDownAndRestartsOnANewResult() {
        const popup = createTemporaryObject(popupComponent, tc);
        Quickshell.reloadFailed("broken");
        wait(800);
        const before = toastOf(popup).remaining;
        verify(before < 0.95 && before > 0.8, `remaining ${before}`);
        Quickshell.reloadFailed("broken again");
        verify(toastOf(popup).remaining > 0.95, `remaining ${toastOf(popup).remaining}`);
    }

    function test_hoveringHoldsItAndAClickDismisses() {
        const popup = createTemporaryObject(popupComponent, tc);
        Quickshell.reloadCompleted();
        popup.hovered = true;
        wait(1500);
        compare(popup.shown, true);
        popup.hovered = false;
        popup.dismiss();
        compare(popup.shown, false);
    }

    function test_aBrokenConfigShowsThePlateUntilItIsFixed() {
        loadConfig("{}");
        const scope = createTemporaryObject(configComponent, tc);
        compare(scope.shown, false);
        loadConfig("[]");
        compare(scope.shown, true);
        const toast = toastOf(scope);
        verify(toast.danger);
        compare(named(toast, "toastGlitch").text, "config.json invalid");
        compare(named(toast, "toastDetail").text, "config.json has an error; changes are not saved until it is fixed: the top level must be a JSON object");
        verify(!named(toast, "progressTrack").visible);
        loadConfig("{}");
        compare(scope.shown, false);
    }
}
