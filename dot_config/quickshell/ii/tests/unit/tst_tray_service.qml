import QtQuick
import QtTest
import Quickshell
import qs.services

TestCase {
    id: tc
    name: "TrayService"

    Component {
        id: trayComponent
        TrayService {}
    }

    property double rev: 0

    function init() {
        Backend.calls = [];
        Backend.attachments = [];
        Backend.up = true;
        Backend.instance = "one";
        tc.rev = 0;
    }

    function frame(tray, status, data, error) {
        tc.rev += 1;
        tray.topic._apply({
            t: "snapshot",
            topic: "tray",
            rev: tc.rev,
            status: status,
            source: "live",
            observed_at: 1792922458200,
            error: error ?? null,
            ops: [],
            data: data
        });
    }

    function fcitx(overrides) {
        return Object.assign({
            id: ":1.5987/StatusNotifierItem",
            rev: 6,
            sni_id: "Fcitx",
            title: "Input Method",
            status: "active",
            category: "SystemServices",
            tooltip: {
                title: "",
                description: ""
            },
            icon: {
                path: "/home/test/.cache/axon/tray/icons/3f9a0c7e1b2d4a5687e1c0f39b6a2d14.png"
            },
            attention_icon: null,
            overlay_icon: null,
            item_is_menu: false,
            menu: {
                rev: 2,
                count: 9
            }
        }, overrides ?? {});
    }

    function steam(overrides) {
        return Object.assign({
            id: ":1.487/org/ayatana/NotificationItem/steam",
            rev: 2,
            sni_id: "steam",
            title: "Steam",
            status: "active",
            category: "ApplicationStatus",
            tooltip: {
                title: "Steam",
                description: "Online"
            },
            icon: {
                name: "steam",
                theme_path: null
            },
            attention_icon: null,
            overlay_icon: null,
            item_is_menu: false,
            menu: null
        }, overrides ?? {});
    }

    function trayData(items, watcher) {
        return {
            watcher: watcher ?? {
                owned: true,
                host: "org.kde.StatusNotifierHost-41234"
            },
            items: items
        };
    }

    function sent() {
        return Backend.calls.map(call => call.method + " " + JSON.stringify(call.args));
    }

    function test_rowsMapFieldNames() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx(), steam()]));
        compare(tray.items.length, 2);
        compare(tray.items[0], {
            id: ":1.5987/StatusNotifierItem",
            rev: 6,
            sniId: "Fcitx",
            title: "Input Method",
            status: "active",
            category: "SystemServices",
            tooltipTitle: "",
            tooltipDescription: "",
            icon: "file:///home/test/.cache/axon/tray/icons/3f9a0c7e1b2d4a5687e1c0f39b6a2d14.png",
            overlayIcon: "",
            hasMenu: true,
            menuRev: 2
        });
        compare(tray.items[1].sniId, "steam");
        compare(tray.items[1].tooltipTitle, "Steam");
        compare(tray.items[1].tooltipDescription, "Online");
        compare(tray.items[1].hasMenu, false);
        compare(tray.items[1].menuRev, 0);
        compare(tray.watcherOwned, true);
    }

    function test_iconFromPathAndName() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx(), steam(), steam({
                id: ":1.9/StatusNotifierItem",
                sni_id: "odd",
                icon: {
                    name: "odd-app-only-in-its-theme-path",
                    theme_path: "/opt/odd/icons"
                }
            }), steam({
                id: ":1.10/StatusNotifierItem",
                sni_id: "blank",
                icon: null
            })]));
        compare(tray.items[0].icon, "file:///home/test/.cache/axon/tray/icons/3f9a0c7e1b2d4a5687e1c0f39b6a2d14.png");
        compare(tray.items[1].icon, "image://icon/steam");
        compare(tray.items[2].icon, "");
        compare(tray.items[3].icon, "");
    }

    function test_menuIconFromNameAndPath() {
        const tray = createTemporaryObject(trayComponent, tc);
        compare(tray.menuIcon({
            name: "configure"
        }), "image://icon/configure");
        compare(tray.menuIcon({
            name: "not-in-the-theme"
        }), "");
        compare(tray.menuIcon({
            path: "/home/test/.cache/axon/tray/icons/0c2d9e7f41a8b3569f0e7d2c18a4b6e3.png"
        }), "file:///home/test/.cache/axon/tray/icons/0c2d9e7f41a8b3569f0e7d2c18a4b6e3.png");
        compare(tray.menuIcon(null), "");
    }

    function test_iconNameNeverAPath() {
        const tray = createTemporaryObject(trayComponent, tc);
        ignoreWarning(/Tray: :1\.9\/StatusNotifierItem has an icon name that is not a theme name/);
        frame(tray, "ok", trayData([steam({
                id: ":1.9/StatusNotifierItem",
                icon: {
                    name: "/home/test/secret.png",
                    theme_path: null
                }
            })]));
        compare(tray.items[0].icon, "");
        ignoreWarning(/Tray: :1\.10\/StatusNotifierItem has an icon name that is not a theme name/);
        ignoreWarning(/Tray: :1\.11\/StatusNotifierItem has an icon name that is not a theme name/);
        frame(tray, "ok", trayData([steam({
                id: ":1.10/StatusNotifierItem",
                status: "needs_attention",
                attention_icon: {
                    name: "/home/test/attention.png",
                    theme_path: null
                }
            }), steam({
                id: ":1.11/StatusNotifierItem",
                sni_id: "overlaid",
                overlay_icon: {
                    name: "/home/test/overlay.png",
                    theme_path: null
                }
            })]));
        compare(tray.items[0].icon, "");
        compare(tray.items[1].overlayIcon, "");
        ignoreWarning(/Tray: a menu entry has an icon name that is not a theme name/);
        compare(tray.menuIcon({
            name: "/etc/hostname"
        }), "");
        ignoreWarning(/Tray: a menu entry has an icon name that is not a theme name/);
        compare(tray.menuIcon({
            name: "steam?fallback=/etc/hostname"
        }), "");
    }

    function test_attentionIconWhileNeedsAttention() {
        const tray = createTemporaryObject(trayComponent, tc);
        const attention = {
            name: "emblem-important",
            theme_path: null
        };
        frame(tray, "ok", trayData([fcitx({
                status: "needs_attention",
                attention_icon: attention
            }), fcitx({
                id: ":1.6/StatusNotifierItem",
                sni_id: "calm",
                status: "active",
                attention_icon: attention
            }), fcitx({
                id: ":1.7/StatusNotifierItem",
                sni_id: "noAttentionIcon",
                status: "needs_attention",
                attention_icon: null
            })]));
        compare(tray.items[0].icon, "image://icon/emblem-important");
        compare(tray.items[1].icon, "file:///home/test/.cache/axon/tray/icons/3f9a0c7e1b2d4a5687e1c0f39b6a2d14.png");
        compare(tray.items[2].icon, "file:///home/test/.cache/axon/tray/icons/3f9a0c7e1b2d4a5687e1c0f39b6a2d14.png");
    }

    function test_overlayIconMapped() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx({
                overlay_icon: {
                    path: "/home/test/.cache/axon/tray/icons/b81e02d4c9f37a60d5e8143ab07c9f2e.png"
                }
            }), steam({
                overlay_icon: {
                    name: "emblem-important",
                    theme_path: "/usr/share/steam/icons"
                }
            })]));
        compare(tray.items[0].overlayIcon, "file:///home/test/.cache/axon/tray/icons/b81e02d4c9f37a60d5e8143ab07c9f2e.png");
        compare(tray.items[1].overlayIcon, "image://icon/emblem-important");
    }

    function test_reuseRowsKeepsObjects() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx(), steam()]));
        const first = tray.items[0];
        const second = tray.items[1];
        frame(tray, "ok", trayData([steam({
                rev: 3,
                title: "Steam (offline)"
            }), fcitx()]));
        verify(tray.items[1] === first, "the unchanged Fcitx row is the same object");
        verify(tray.items[0] !== second, "the changed Steam row is a new object");
        compare(tray.items[0].title, "Steam (offline)");
    }

    function test_noIdWithoutRow() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx()]));
        ignoreWarning(/Tray: activate for :1\.99\/StatusNotifierItem not sent/);
        tray.activate(":1.99/StatusNotifierItem");
        let answer = null;
        ignoreWarning(/Tray: menu for :1\.99\/StatusNotifierItem not sent/);
        tray.fetchMenu(":1.99/StatusNotifierItem", reply => answer = reply);
        compare(answer.ok, false);
        compare(answer.error.code, "not_found");
        let eventAnswer = null;
        ignoreWarning(/Tray: menu_event clicked for :1\.99\/StatusNotifierItem not sent/);
        tray.menuEvent(":1.99/StatusNotifierItem", "3", "clicked", reply => eventAnswer = reply);
        compare(eventAnswer.error.code, "not_found");
        compare(Backend.calls.length, 0);
    }

    function test_nothingBeforeFirstSnapshot() {
        const tray = createTemporaryObject(trayComponent, tc);
        compare(tray.topic.status, "waiting");
        compare(tray.items, []);
        compare(tray.watcherOwned, false);
    }

    function test_nameTakenHasNoItems() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx()]));
        frame(tray, "error", trayData([], {
            owned: false,
            host: null
        }), {
            code: "name_taken",
            message: "org.kde.StatusNotifierWatcher is held by qs (pid 2840033)"
        });
        compare(tray.items, []);
        compare(tray.watcherOwned, false);
        frame(tray, "error", trayData([fcitx()]), {
            code: "name_taken",
            message: "org.kde.StatusNotifierWatcher is held by qs (pid 2840033)"
        });
        compare(tray.items, []);
    }

    function test_unconfiguredHasNoItems() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx()]));
        frame(tray, "unconfigured", null, {
            code: "disabled",
            message: "the tray engine is disabled in axon.toml"
        });
        compare(tray.items, []);
        compare(tray.watcherOwned, false);
    }

    function test_failedHasNoItems() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx()]));
        frame(tray, "failed", null, {
            code: "failed",
            message: "the tray engine failed"
        });
        compare(tray.items, []);
    }

    function test_staleHasNoItems() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx()]));
        frame(tray, "stale", trayData([fcitx()]), {
            code: "source_down",
            message: "the session bus cannot be reached",
            retry_at: null
        });
        compare(tray.items, []);
    }

    function test_corruptFileKeepsItems() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "error", trayData([fcitx()]), {
            code: "corrupt_file",
            message: "registered.json was quarantined"
        });
        compare(tray.items.length, 1);
        compare(tray.items[0].sniId, "Fcitx");
        compare(tray.watcherOwned, true);
    }

    function test_dataNullKeepsRows() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx()]));
        const row = tray.items[0];
        frame(tray, "ok", null);
        compare(tray.items.length, 1);
        verify(tray.items[0] === row);
        frame(tray, "stale", null, {
            code: "source_down",
            message: "the session bus cannot be reached",
            retry_at: null
        });
        compare(tray.items, []);
        frame(tray, "ok", null);
        verify(tray.items[0] === row, "the kept rows come back with the status");
    }

    function test_serviceFunctionsCallTray() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx()]));
        const id = ":1.5987/StatusNotifierItem";
        const callback = reply => {};
        tray.activate(id);
        tray.fetchMenu(id, callback);
        tray.menuEvent(id, "6", "clicked");
        tray.menuEvent(id, "5", "opened", callback);
        tray.menuEvent(id, "5", "closed");
        compare(sent(), ["tray.activate {\"item\":\":1.5987/StatusNotifierItem\"}", "tray.menu {\"item\":\":1.5987/StatusNotifierItem\"}", "tray.menu_event {\"item\":\":1.5987/StatusNotifierItem\",\"entry\":\"6\",\"event\":\"clicked\"}", "tray.menu_event {\"item\":\":1.5987/StatusNotifierItem\",\"entry\":\"5\",\"event\":\"opened\"}", "tray.menu_event {\"item\":\":1.5987/StatusNotifierItem\",\"entry\":\"5\",\"event\":\"closed\"}"]);
        verify(Backend.calls[1].done === callback, "fetchMenu passes its callback to the call");
        verify(Backend.calls[3].done === callback, "menuEvent passes its callback to the call");
    }

    function test_noMethodCallOnLoad() {
        const tray = createTemporaryObject(trayComponent, tc);
        frame(tray, "ok", trayData([fcitx(), steam()]));
        wait(0);
        compare(Backend.calls.length, 0);
        compare(Backend.attachments, ["+tray"]);
    }
}
