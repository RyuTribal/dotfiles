import QtQuick
import QtTest
import Quickshell
import qs.modules.common
import qs.modules.bar
import qs.services
import TrayTestKit

TestCase {
    id: tc
    name: "TrayViews"
    visible: true
    when: windowShown
    width: 800
    height: 600

    Component {
        id: barComponent
        TrayWindow {
            width: 600
            height: 40
            readonly property alias tray: sysTray
            SysTray {
                id: sysTray
            }
        }
    }

    Component {
        id: itemHost
        TrayWindow {
            id: host
            width: 400
            height: 400
            property string rowId
            property real itemX: 0
            property real itemY: 0
            SysTrayItem {
                objectName: "hostedItem"
                x: host.itemX
                y: host.itemY
                item: Tray.items.find(row => row.id === host.rowId) ?? null
            }
        }
    }

    Component {
        id: menuHost
        TrayWindow {
            id: host
            width: 400
            height: 500
            property string rowId
            readonly property alias menu: hostMenu
            Item {
                id: hostAnchor
                width: 20
                height: 20
            }
            TrayMenu {
                id: hostMenu
                trayItem: Tray.items.find(row => row.id === host.rowId) ?? null
                anchorItem: hostAnchor
            }
        }
    }

    Component {
        id: plainSurfaceHost
        Item {
            id: surface
            width: 400
            height: 400
            property string rowId
            SysTrayItem {
                objectName: "hostedItem"
                item: Tray.items.find(row => row.id === surface.rowId) ?? null
            }
        }
    }

    Component {
        id: keptRowMenuHost
        TrayWindow {
            id: keptHost
            width: 400
            height: 500
            property var keptRow
            readonly property alias menu: keptRowMenu
            Item {
                id: keptAnchor
                width: 20
                height: 20
            }
            TrayMenu {
                id: keptRowMenu
                trayItem: keptHost.keptRow
                anchorItem: keptAnchor
            }
        }
    }

    property double rev: 0
    readonly property string fcitxId: ":1.5987/StatusNotifierItem"
    readonly property string discordId: "org.freedesktop.StatusNotifierItem-3203-1/StatusNotifierItem"
    readonly property string steamId: ":1.487/org/ayatana/NotificationItem/steam"

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        Config.options = Config.defaults();
        frame([]);
    }

    function frame(items, status, error) {
        tc.rev += 1;
        Tray.topic._apply({
            t: "snapshot",
            topic: "tray",
            rev: tc.rev,
            status: status ?? "ok",
            source: "live",
            observed_at: 1792922458200,
            error: error ?? null,
            ops: [],
            data: {
                watcher: {
                    owned: true,
                    host: "org.kde.StatusNotifierHost-41234"
                },
                items: items
            }
        });
    }

    function wire(id, sniId, overrides) {
        return Object.assign({
            id: id,
            rev: 1,
            sni_id: sniId,
            title: "",
            status: "active",
            category: "ApplicationStatus",
            tooltip: {
                title: "",
                description: ""
            },
            icon: {
                path: "/home/test/.cache/axon/tray/icons/" + sniId + ".png"
            },
            attention_icon: null,
            overlay_icon: null,
            item_is_menu: false,
            menu: {
                rev: 2,
                count: 0
            }
        }, overrides ?? {});
    }

    function fcitx(overrides) {
        return wire(tc.fcitxId, "Fcitx", Object.assign({
            title: "Input Method",
            category: "SystemServices"
        }, overrides ?? {}));
    }

    function discord(overrides) {
        return wire(tc.discordId, "discord_status_icon_1", Object.assign({
            tooltip: {
                title: "Discord",
                description: ""
            }
        }, overrides ?? {}));
    }

    function steam(overrides) {
        return wire(tc.steamId, "steam", Object.assign({
            title: "Steam",
            menu: null
        }, overrides ?? {}));
    }

    function tree() {
        return [
            {
                id: "3",
                type: "item",
                label: "Configure",
                enabled: true,
                toggle: null,
                checked: null,
                icon: {
                    name: "configure"
                },
                submenu: false,
                children: []
            },
            {
                id: "4",
                type: "separator"
            },
            {
                id: "5",
                type: "item",
                label: "Input Method",
                enabled: true,
                toggle: null,
                checked: null,
                icon: null,
                submenu: true,
                children: [
                    {
                        id: "6",
                        type: "item",
                        label: "Keyboard - English (US)",
                        enabled: true,
                        toggle: "radio",
                        checked: true,
                        icon: null,
                        submenu: false,
                        children: []
                    },
                    {
                        id: "7",
                        type: "item",
                        label: "Keyboard - Swedish",
                        enabled: true,
                        toggle: "radio",
                        checked: false,
                        icon: null,
                        submenu: false,
                        children: []
                    }
                ]
            },
            {
                id: "8",
                type: "item",
                label: "Show log",
                enabled: true,
                toggle: "checkmark",
                checked: true,
                icon: {
                    path: "/home/test/.cache/axon/tray/icons/0c2d9e7f.png"
                },
                submenu: false,
                children: []
            },
            {
                id: "9",
                type: "item",
                label: "Restart",
                enabled: false,
                toggle: null,
                checked: null,
                icon: null,
                submenu: false,
                children: []
            }
        ];
    }

    function sent() {
        return Backend.calls.map(call => call.method + " " + JSON.stringify(call.args));
    }

    function event(id, entry, name) {
        return "tray.menu_event " + JSON.stringify({
            item: id,
            entry: entry,
            event: name
        });
    }

    function menuCall(id) {
        return "tray.menu " + JSON.stringify({
            item: id
        });
    }

    function answer(index, result) {
        Backend.calls[index].done({
            ok: true,
            result: result
        });
    }

    function fail(index, code) {
        Backend.calls[index].done({
            ok: false,
            error: {
                code: code,
                message: "test"
            }
        });
    }

    function delegates(repeater) {
        const out = [];
        for (let i = 0; i < repeater.count; i++)
            out.push(repeater.itemAt(i));
        return out;
    }

    function shownIds(bar, which) {
        return delegates(findChild(bar, which)).map(delegate => delegate.item.id);
    }

    function delegateFor(bar, which, id) {
        return delegates(findChild(bar, which)).find(delegate => delegate.item.id === id);
    }

    function placed(menu) {
        waitForItemPolished(findChild(menu.contentItem, "trayMenuLayout"));
        waitForItemPolished(findChild(menu.contentItem, "trayMenuColumn"));
    }

    function backRow(menu) {
        placed(menu);
        return findChild(menu.contentItem, "trayMenuBack");
    }

    function entryRow(menu, entry) {
        placed(menu);
        const repeater = findChild(menu.contentItem, "trayMenuEntries");
        for (const delegate of delegates(repeater)) {
            if (delegate.modelData.id === entry)
                return delegate.isSeparator ? delegate : findChild(delegate, "trayMenuEntry");
        }
        return null;
    }

    function shownEntries(menu) {
        return delegates(findChild(menu.contentItem, "trayMenuEntries")).map(delegate => delegate.modelData.id);
    }

    function openMenu(items) {
        frame(items ?? [fcitx()]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        host.menu.open();
        compare(sent(), [menuCall(tc.fcitxId)]);
        answer(0, {
            rev: 2,
            items: tree()
        });
        compare(host.menu.visible, true);
        compare(sent()[1], event(tc.fcitxId, "0", "opened"));
        return host;
    }

    function test_noMethodCallWhenSysTrayLoads() {
        frame([fcitx(), discord(), steam()]);
        const bar = createTemporaryObject(barComponent, tc);
        wait(0);
        compare(shownIds(bar, "pinnedRepeater"), [tc.fcitxId, tc.discordId, tc.steamId]);
        compare(Backend.calls.length, 0);
    }

    function test_noMethodCallWhenSysTrayItemLoads() {
        frame([fcitx()]);
        const host = createTemporaryObject(itemHost, tc, {
            rowId: tc.fcitxId
        });
        wait(0);
        compare(findChild(host, "hostedItem").item.id, tc.fcitxId);
        compare(Backend.calls.length, 0);
    }

    function test_noMethodCallWhenTrayMenuLoads() {
        frame([fcitx()]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        wait(0);
        compare(host.menu.visible, false);
        compare(host.menu.isOpen, false);
        compare(Backend.calls.length, 0);
    }

    function test_passiveItemsHidden() {
        frame([fcitx(), discord({
                status: "passive"
            }), steam({
                status: "needs_attention"
            })]);
        const bar = createTemporaryObject(barComponent, tc);
        compare(shownIds(bar, "pinnedRepeater"), [tc.fcitxId, tc.steamId]);
        let options = Config.defaults();
        options.bar.tray.pinnedItems = ["discord_status_icon_1", "steam"];
        Config.options = options;
        compare(shownIds(bar, "overflowRepeater"), [tc.steamId]);
    }

    function test_pinnedAndUnpinnedSplitBySniId() {
        frame([fcitx(), discord(), steam()]);
        const bar = createTemporaryObject(barComponent, tc);
        let options = Config.defaults();
        options.bar.tray.pinnedItems = ["Fcitx", tc.steamId];
        options.bar.tray.invertPinnedItems = true;
        Config.options = options;
        compare(shownIds(bar, "pinnedRepeater"), [tc.discordId, tc.steamId]);
        compare(shownIds(bar, "overflowRepeater"), [tc.fcitxId]);
        options = Config.defaults();
        options.bar.tray.pinnedItems = ["Fcitx", tc.steamId];
        options.bar.tray.invertPinnedItems = false;
        Config.options = options;
        compare(shownIds(bar, "pinnedRepeater"), [tc.fcitxId]);
        compare(shownIds(bar, "overflowRepeater"), [tc.discordId, tc.steamId]);
    }

    function test_overflowClosesWhenEmpty() {
        frame([fcitx(), discord()]);
        const bar = createTemporaryObject(barComponent, tc);
        let options = Config.defaults();
        options.bar.tray.pinnedItems = ["Fcitx"];
        Config.options = options;
        bar.tray.trayOverflowOpen = true;
        compare(shownIds(bar, "overflowRepeater"), [tc.fcitxId]);
        frame([discord()]);
        compare(bar.tray.trayOverflowOpen, false);
    }

    function test_separatorFollowsItems() {
        const bar = createTemporaryObject(barComponent, tc);
        const separator = findChild(bar, "traySeparator");
        compare(separator.visible, false);
        frame([discord({
                status: "passive"
            })]);
        compare(separator.visible, true);
        bar.tray.showSeparator = false;
        compare(separator.visible, false);
        bar.tray.showSeparator = true;
        frame([], "error", {
            code: "name_taken",
            message: "org.kde.StatusNotifierWatcher is held by qs (pid 2840033)"
        });
        compare(separator.visible, false);
    }

    function test_leftClickActivatesById() {
        frame([fcitx(), discord()]);
        const bar = createTemporaryObject(barComponent, tc);
        const icon = delegateFor(bar, "pinnedRepeater", tc.discordId);
        mouseClick(icon, 10, 10, Qt.LeftButton);
        compare(sent(), ["tray.activate " + JSON.stringify({
                item: tc.discordId
            })]);
    }

    function test_rightClickOpensMenuOnlyWithMenu() {
        frame([fcitx(), steam()]);
        const bar = createTemporaryObject(barComponent, tc);
        mouseClick(delegateFor(bar, "pinnedRepeater", tc.steamId), 10, 10, Qt.RightButton);
        compare(Backend.calls.length, 0);
        compare(findChild(delegateFor(bar, "pinnedRepeater", tc.steamId), "trayMenu").isOpen, false);
        mouseClick(delegateFor(bar, "pinnedRepeater", tc.fcitxId), 10, 10, Qt.RightButton);
        compare(sent(), [menuCall(tc.fcitxId)]);
        compare(findChild(delegateFor(bar, "pinnedRepeater", tc.fcitxId), "trayMenu").isOpen, true);
    }

    function test_tooltipTitleTitleSniIdAndShowItemId() {
        frame([discord({
                tooltip: {
                    title: "Discord",
                    description: "3 unread"
                },
                title: "discord"
            }), fcitx(), wire(":1.9/StatusNotifierItem", "nameless")]);
        const bar = createTemporaryObject(barComponent, tc);
        const tipOf = id => {
            const delegate = delegateFor(bar, "pinnedRepeater", id);
            delegate.entered();
            return findChild(delegate, "trayTooltip").content;
        };
        compare(tipOf(tc.discordId), "Discord • 3 unread");
        compare(tipOf(tc.fcitxId), "Input Method");
        compare(tipOf(":1.9/StatusNotifierItem"), "nameless");
        let options = Config.defaults();
        options.bar.tray.showItemId = true;
        Config.options = options;
        compare(tipOf(tc.fcitxId), "Input Method\n[Fcitx]");
        compare(tipOf(tc.discordId), "Discord • 3 unread\n[discord_status_icon_1]");
    }

    function test_overlayIsInsideTheMonochromeEffect() {
        frame([fcitx({
                overlay_icon: {
                    path: "/home/test/.cache/axon/tray/icons/overlay.png"
                }
            })]);
        const bar = createTemporaryObject(barComponent, tc);
        const delegate = delegateFor(bar, "pinnedRepeater", tc.fcitxId);
        const stack = findChild(delegate, "iconStack");
        const icon = findChild(delegate, "trayIcon");
        const overlay = findChild(delegate, "overlayIcon");
        compare(icon.parent, stack);
        compare(overlay.parent, stack);
        compare(String(overlay.source), "file:///home/test/.cache/axon/tray/icons/overlay.png");
        compare(icon.width, overlay.width);
        compare(icon.height, overlay.height);
        const effect = findChild(delegate, "monochromeEffect");
        verify(effect !== null, "the monochrome effect is drawn (live monochromeIcons is true)");
        compare(effect.source, stack);
        compare(stack.visible, false);
    }

    function test_overlayHiddenWhileNeedsAttention() {
        let options = Config.defaults();
        options.bar.tray.monochromeIcons = false;
        Config.options = options;
        const overlayed = {
            overlay_icon: {
                path: "/home/test/.cache/axon/tray/icons/overlay.png"
            },
            attention_icon: {
                path: "/home/test/.cache/axon/tray/icons/attention.png"
            }
        };
        frame([fcitx(overlayed)]);
        const bar = createTemporaryObject(barComponent, tc);
        const delegate = delegateFor(bar, "pinnedRepeater", tc.fcitxId);
        compare(findChild(delegate, "overlayIcon").visible, true);
        frame([fcitx(Object.assign({
                rev: 2,
                status: "needs_attention"
            }, overlayed))]);
        compare(findChild(delegate, "overlayIcon").visible, false);
        compare(String(findChild(delegate, "trayIcon").source), "file:///home/test/.cache/axon/tray/icons/attention.png");
    }

    function test_lockFilterIsSniIdFcitx() {
        const request = new XMLHttpRequest();
        request.open("GET", Qt.resolvedUrl("../../modules/lock/LockSurface.qml"), false);
        request.send();
        const text = request.responseText;
        verify(text.length > 0, "LockSurface.qml was read");
        verify(text.indexOf("SystemTray") < 0, "LockSurface.qml names no SystemTray");
        const block = text.slice(text.indexOf("Bar.SysTray {"));
        const match = /pinnedItems:\s*(.*)\n/.exec(block);
        verify(match !== null, "Bar.SysTray sets pinnedItems");
        compare(match[1], "Tray.items.filter(i => i.sniId === \"Fcitx\")");
        const filter = new Function("Tray", "return " + match[1] + ";");
        frame([discord(), wire("Fcitx", "not-fcitx"), fcitx({
                status: "passive"
            })]);
        compare(filter(Tray).map(row => row.id), [tc.fcitxId]);
    }

    function test_menuRendersEntriesSeparatorsTogglesDisabled() {
        const host = openMenu();
        const menu = host.menu;
        compare(menu.contentItem.parent, host);
        compare(shownEntries(menu), ["3", "4", "5", "8", "9"]);
        compare(backRow(menu).visible, false);
        const configure = entryRow(menu, "3");
        compare(findChild(configure, "trayMenuLabel").text, "Configure");
        compare(String(findChild(configure, "trayMenuIcon").source), "image://icon/configure");
        compare(findChild(configure, "trayMenuMark").visible, false);
        compare(entryRow(menu, "4").isSeparator, true);
        compare(findChild(entryRow(menu, "4"), "trayMenuSeparator").visible, true);
        compare(findChild(entryRow(menu, "4"), "trayMenuEntry").visible, false);
        compare(entryRow(menu, "5").submenu, true);
        const log = entryRow(menu, "8");
        compare(findChild(log, "trayMenuMark").text, "check_box");
        compare(String(findChild(log, "trayMenuIcon").source), "file:///home/test/.cache/axon/tray/icons/0c2d9e7f.png");
        const restart = entryRow(menu, "9");
        compare(restart.enabled, false);
        mouseClick(restart);
        compare(Backend.calls.length, 2);
        compare(menu.isOpen, true);
    }

    function test_menuDrillDownAndBack() {
        const host = openMenu();
        const menu = host.menu;
        mouseClick(entryRow(menu, "5"));
        compare(sent()[2], event(tc.fcitxId, "5", "opened"));
        compare(backRow(menu).visible, true);
        answer(2, null);
        compare(sent()[3], menuCall(tc.fcitxId));
        answer(3, {
            rev: 2,
            items: tree()
        });
        compare(shownEntries(menu), ["6", "7"]);
        compare(findChild(entryRow(menu, "6"), "trayMenuMark").text, "radio_button_checked");
        compare(findChild(entryRow(menu, "7"), "trayMenuMark").text, "radio_button_unchecked");
        mouseClick(backRow(menu));
        compare(sent()[4], event(tc.fcitxId, "5", "closed"));
        compare(shownEntries(menu), ["3", "4", "5", "8", "9"]);
        compare(backRow(menu).visible, false);
        menu.dismiss();
        compare(sent().slice(5), [event(tc.fcitxId, "0", "closed")]);
        compare(menu.isOpen, false);
    }

    function test_emptySubmenuIsDrillableAndRefetches() {
        const lazy = tree();
        lazy[2].children = [];
        frame([fcitx()]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        const menu = host.menu;
        menu.open();
        answer(0, {
            rev: 2,
            items: lazy
        });
        mouseClick(entryRow(menu, "5"));
        compare(sent()[2], event(tc.fcitxId, "5", "opened"));
        compare(shownEntries(menu), []);
        compare(backRow(menu).visible, true);
        answer(2, null);
        compare(sent()[3], menuCall(tc.fcitxId));
        answer(3, {
            rev: 2,
            items: tree()
        });
        compare(shownEntries(menu), ["6", "7"]);
    }

    function test_menuClickSendsClickedAndCloses() {
        const host = openMenu();
        const menu = host.menu;
        mouseClick(entryRow(menu, "3"));
        compare(sent().slice(2), [event(tc.fcitxId, "0", "closed"), event(tc.fcitxId, "3", "clicked")]);
        compare(menu.visible, false);
        compare(menu.isOpen, false);
        Backend.calls = [];
        menu.open();
        answer(0, {
            rev: 2,
            items: tree()
        });
        mouseClick(entryRow(menu, "5"));
        answer(2, null);
        answer(3, {
            rev: 2,
            items: tree()
        });
        mouseClick(entryRow(menu, "7"));
        compare(sent().slice(4), [event(tc.fcitxId, "5", "closed"), event(tc.fcitxId, "0", "closed"), event(tc.fcitxId, "7", "clicked")]);
    }

    function test_menuRefetchesOnMenuRev() {
        const host = openMenu();
        frame([fcitx({
                rev: 2,
                menu: {
                    rev: 3,
                    count: 5
                }
            })]);
        compare(sent().slice(2), [menuCall(tc.fcitxId)]);
        answer(2, {
            rev: 3,
            items: tree().slice(0, 2)
        });
        compare(shownEntries(host.menu), ["3", "4"]);
        compare(Backend.calls.length, 3);
    }

    function test_menuRefetchKeepsDrillPath() {
        const host = openMenu();
        const menu = host.menu;
        mouseClick(entryRow(menu, "5"));
        answer(2, null);
        answer(3, {
            rev: 2,
            items: tree()
        });
        frame([fcitx({
                rev: 2,
                menu: {
                    rev: 3,
                    count: 5
                }
            })]);
        compare(sent()[4], menuCall(tc.fcitxId));
        const moreLayouts = tree();
        moreLayouts[2].children.push({
            id: "10",
            type: "item",
            label: "Keyboard - German",
            enabled: true,
            toggle: "radio",
            checked: false,
            icon: null,
            submenu: false,
            children: []
        });
        answer(4, {
            rev: 3,
            items: moreLayouts
        });
        compare(shownEntries(menu), ["6", "7", "10"]);
        compare(backRow(menu).visible, true);
        frame([fcitx({
                rev: 3,
                menu: {
                    rev: 4,
                    count: 5
                }
            })]);
        compare(sent()[5], menuCall(tc.fcitxId));
        const without = tree();
        without.splice(2, 1);
        answer(5, {
            rev: 4,
            items: without
        });
        compare(shownEntries(menu), ["3", "4", "8", "9"]);
        compare(backRow(menu).visible, false);
        compare(Backend.calls.length, 6);
        menu.dismiss();
        compare(sent().slice(6), [event(tc.fcitxId, "0", "closed")]);
    }

    function test_menuDoesNotRefetchWhenRevEqualsReplyRev() {
        const host = openMenu();
        frame([fcitx({
                rev: 2,
                title: "Input Method (en)"
            })]);
        compare(Backend.calls.length, 2);
        frame([fcitx({
                rev: 3,
                menu: {
                    rev: 3,
                    count: 5
                }
            })]);
        compare(sent()[2], menuCall(tc.fcitxId));
        frame([fcitx({
                rev: 4,
                menu: {
                    rev: 4,
                    count: 5
                }
            })]);
        compare(Backend.calls.length, 3);
        answer(2, {
            rev: 3,
            items: tree()
        });
        compare(sent()[3], menuCall(tc.fcitxId));
        answer(3, {
            rev: 4,
            items: tree()
        });
        compare(Backend.calls.length, 4);
        compare(host.menu.visible, true);
    }

    function test_menuClosesWhenItemLeaves() {
        const host = openMenu([fcitx(), discord()]);
        ignoreWarning(new RegExp("TrayMenu: menu of " + tc.fcitxId.replace(/[.]/g, "\\.") + " closed"));
        frame([discord()]);
        compare(host.menu.isOpen, false);
        compare(host.menu.visible, false);
        compare(Backend.calls.length, 2);
        Backend.calls = [];
        frame([fcitx(), discord()]);
        const kept = createTemporaryObject(keptRowMenuHost, tc, {
            keptRow: Tray.items[0]
        });
        kept.menu.open();
        answer(0, {
            rev: 2,
            items: tree()
        });
        compare(kept.menu.visible, true);
        ignoreWarning(new RegExp("TrayMenu: menu of " + tc.fcitxId.replace(/[.]/g, "\\.") + " closed: its item left"));
        frame([discord()]);
        compare(kept.menu.isOpen, false);
        compare(kept.menu.visible, false);
        compare(Backend.calls.length, 2);
    }

    function test_menuClosesOnNotFound() {
        frame([fcitx()]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        host.menu.open();
        ignoreWarning(/TrayMenu: menu of .* closed: tray.menu answered not_found/);
        fail(0, "not_found");
        compare(host.menu.isOpen, false);
        compare(host.menu.visible, false);
        compare(Backend.calls.length, 1);
        Backend.calls = [];
        host.menu.open();
        answer(0, {
            rev: 2,
            items: tree()
        });
        frame([fcitx({
                rev: 2,
                menu: {
                    rev: 3,
                    count: 5
                }
            })]);
        ignoreWarning(/TrayMenu: menu of .* closed: tray.menu answered not_found/);
        fail(2, "not_found");
        compare(host.menu.isOpen, false);
        compare(Backend.calls.length, 3);
    }

    function test_menuClosesOnEveryOtherError() {
        for (const code of ["not_supported", "unavailable", "failed"]) {
            init();
            frame([fcitx()]);
            const host = createTemporaryObject(menuHost, tc, {
                rowId: tc.fcitxId
            });
            host.menu.open();
            ignoreWarning(new RegExp("TrayMenu: menu of .* closed: tray.menu answered " + code));
            fail(0, code);
            compare(host.menu.isOpen, false, code);
            compare(Backend.calls.length, 1, code);
            Backend.calls = [];
            host.menu.open();
            answer(0, {
                rev: 2,
                items: tree()
            });
            mouseClick(entryRow(host.menu, "5"));
            ignoreWarning(new RegExp("TrayMenu: menu of .* closed: tray.menu_event answered " + code));
            fail(2, code);
            compare(host.menu.isOpen, false, code);
            compare(host.menu.visible, false, code);
            compare(Backend.calls.length, 3, code);
            host.destroy();
        }
    }

    function test_menuFromOverflowItem() {
        frame([fcitx(), discord()]);
        const bar = createTemporaryObject(barComponent, tc);
        let options = Config.defaults();
        options.bar.tray.pinnedItems = ["Fcitx"];
        Config.options = options;
        bar.tray.trayOverflowOpen = true;
        const popup = findChild(bar, "trayOverflowPopup");
        const delegate = delegateFor(bar, "overflowRepeater", tc.fcitxId);
        mouseClick(delegate, 10, 10, Qt.RightButton);
        const menu = findChild(delegate, "trayMenu");
        compare(menu.anchor.window, popup.qsProxy);
        answer(0, {
            rev: 2,
            items: tree()
        });
        compare(menu.visible, true);
        compare(menu.contentItem.parent, popup);
        bar.tray.trayOverflowOpen = false;
        compare(menu.visible, false);
        compare(menu.isOpen, false);
        compare(sent().slice(1), [event(tc.fcitxId, "0", "opened"), event(tc.fcitxId, "0", "closed")]);
    }

    function test_menuSendsNothingWhenClosed() {
        frame([fcitx()]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        const menu = host.menu;
        menu.open();
        menu.close();
        answer(0, {
            rev: 2,
            items: tree()
        });
        compare(menu.visible, false);
        compare(Backend.calls.length, 1);
        Backend.calls = [];
        menu.open();
        answer(0, {
            rev: 2,
            items: tree()
        });
        const configure = tree()[0];
        menu.close();
        Backend.calls = [];
        menu._activate(configure);
        menu._back();
        ignoreWarning(/TrayMenu: clicked for entry 3 of  not sent/);
        menu._send("3", "clicked");
        ignoreWarning(/TrayMenu: closed for entry 0 of  not sent/);
        menu._send("0", "closed");
        compare(Backend.calls.length, 0);
    }

    function test_menuSendsOnlyForItsItem() {
        frame([fcitx(), discord()]);
        const bar = createTemporaryObject(barComponent, tc);
        const delegate = delegateFor(bar, "pinnedRepeater", tc.discordId);
        mouseClick(delegate, 10, 10, Qt.RightButton);
        compare(sent(), [menuCall(tc.discordId)]);
        const menu = findChild(delegate, "trayMenu");
        answer(0, {
            rev: 2,
            items: tree()
        });
        frame([discord({
                rev: 2,
                tooltip: {
                    title: "Discord - 1 unread",
                    description: ""
                }
            }), fcitx()]);
        compare(shownIds(bar, "pinnedRepeater"), [tc.discordId, tc.fcitxId]);
        compare(delegateFor(bar, "pinnedRepeater", tc.discordId), delegate);
        compare(delegate.item.tooltipTitle, "Discord - 1 unread");
        compare(menu.isOpen, true);
        mouseClick(entryRow(menu, "3"));
        compare(sent().slice(1), [event(tc.discordId, "0", "opened"), event(tc.discordId, "0", "closed"), event(tc.discordId, "3", "clicked")]);
    }

    function test_rowsMoveKeepsDelegates() {
        frame([fcitx(), discord(), steam()]);
        const bar = createTemporaryObject(barComponent, tc);
        const before = {};
        for (const delegate of delegates(findChild(bar, "pinnedRepeater")))
            before[delegate.item.id] = delegate;
        frame([steam({
                rev: 2,
                title: "Steam (2 downloads)"
            }), fcitx({
                rev: 2,
                title: "Input Method (sv)"
            }), discord()]);
        const after = delegates(findChild(bar, "pinnedRepeater"));
        compare(after.map(delegate => delegate.item.id), [tc.steamId, tc.fcitxId, tc.discordId]);
        for (const delegate of after)
            verify(before[delegate.item.id] === delegate, "the delegate of " + delegate.item.id + " is kept");
        compare(after[0].item.title, "Steam (2 downloads)");
        compare(after[1].item.title, "Input Method (sv)");
        compare(after.map(delegate => delegate.item), Tray.items);
    }

    function test_menuWithoutWindowAsksNothing() {
        frame([fcitx()]);
        const surface = createTemporaryObject(plainSurfaceHost, tc, {
            rowId: tc.fcitxId
        });
        const icon = findChild(surface, "hostedItem");
        const menu = findChild(icon, "trayMenu");
        ignoreWarning(new RegExp("TrayMenu: menu of " + tc.fcitxId.replace(/[.]/g, "\\.") + " not opened: no window to show in"));
        mouseClick(icon, 10, 10, Qt.RightButton);
        compare(Backend.calls.length, 0);
        compare(menu.isOpen, false);
        compare(menu.visible, false);
        ignoreWarning(new RegExp("TrayMenu: menu of " + tc.fcitxId.replace(/[.]/g, "\\.") + " not opened: no window to show in"));
        mouseClick(icon, 10, 10, Qt.RightButton);
        compare(Backend.calls.length, 0);
    }

    function test_menuOverflowClosesDuringFetch() {
        frame([fcitx(), discord()]);
        const bar = createTemporaryObject(barComponent, tc);
        let options = Config.defaults();
        options.bar.tray.pinnedItems = ["Fcitx"];
        Config.options = options;
        bar.tray.trayOverflowOpen = true;
        const delegate = delegateFor(bar, "overflowRepeater", tc.fcitxId);
        const menu = findChild(delegate, "trayMenu");
        mouseClick(delegate, 10, 10, Qt.RightButton);
        compare(sent(), [menuCall(tc.fcitxId)]);
        bar.tray.trayOverflowOpen = false;
        ignoreWarning(/TrayMenu: menu of .* closed: no window to show in/);
        answer(0, {
            rev: 2,
            items: tree()
        });
        compare(menu.isOpen, false);
        compare(menu.visible, false);
        compare(Backend.calls.length, 1);
        bar.tray.trayOverflowOpen = true;
        compare(menu.visible, false);
        mouseClick(delegate, 10, 10, Qt.RightButton);
        compare(sent(), [menuCall(tc.fcitxId), menuCall(tc.fcitxId)]);
        compare(menu.isOpen, true);
    }

    function test_staleSessionRepliesIgnored() {
        const host = openMenu();
        const menu = host.menu;
        mouseClick(entryRow(menu, "5"));
        compare(sent()[2], event(tc.fcitxId, "5", "opened"));
        menu.close();
        compare(sent().slice(3), [event(tc.fcitxId, "5", "closed"), event(tc.fcitxId, "0", "closed")]);
        menu.open();
        compare(sent()[5], menuCall(tc.fcitxId));
        fail(2, "unavailable");
        compare(menu.isOpen, true);
        answer(2, null);
        compare(Backend.calls.length, 6);
        Backend.calls[0].done({
            ok: true,
            result: {
                rev: 2,
                items: tree().slice(0, 1)
            }
        });
        compare(menu.visible, false);
        answer(5, {
            rev: 2,
            items: tree()
        });
        compare(menu.visible, true);
        compare(shownEntries(menu), ["3", "4", "5", "8", "9"]);
    }

    function test_rootOpenedErrorCloses() {
        const host = openMenu();
        ignoreWarning(/TrayMenu: menu of .* closed: tray.menu_event answered unavailable/);
        fail(1, "unavailable");
        compare(host.menu.isOpen, false);
        compare(host.menu.visible, false);
        compare(Backend.calls.length, 2);
    }

    function test_appStringsArePlainText() {
        const markup = "<b>Bold</b><img src=\"file:///etc/hostname\">";
        const marked = tree();
        marked[0].label = markup;
        frame([fcitx({
                title: markup,
                tooltip: {
                    title: "",
                    description: "<i>x</i>"
                }
            })]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        host.menu.open();
        answer(0, {
            rev: 2,
            items: marked
        });
        const label = findChild(entryRow(host.menu, "3"), "trayMenuLabel");
        compare(label.textFormat, Text.PlainText);
        compare(label.text, markup);
        const back = findChild(backRow(host.menu), "trayMenuLabel");
        compare(back.textFormat, Text.PlainText);
        const bar = createTemporaryObject(barComponent, tc);
        const delegate = delegateFor(bar, "pinnedRepeater", tc.fcitxId);
        delegate.entered();
        const tooltip = findChild(delegate, "trayTooltip");
        compare(tooltip.content, markup + " • <i>x</i>");
        const shown = tooltip.contentItem.children[0].children[0];
        compare(shown.text, markup + " • <i>x</i>");
        compare(shown.textFormat, Text.PlainText);
    }

    function test_menuClosesWhenDestroyed() {
        frame([fcitx(), discord()]);
        const bar = createTemporaryObject(barComponent, tc);
        mouseClick(delegateFor(bar, "pinnedRepeater", tc.fcitxId), 10, 10, Qt.RightButton);
        answer(0, {
            rev: 2,
            items: tree()
        });
        compare(sent()[1], event(tc.fcitxId, "0", "opened"));
        frame([fcitx({
                rev: 2,
                status: "passive"
            }), discord()]);
        compare(shownIds(bar, "pinnedRepeater"), [tc.discordId]);
        tryVerify(() => sent().length === 3, 1000, "the passive item's menu closed");
        compare(sent().slice(2), [event(tc.fcitxId, "0", "closed")]);
        Backend.calls = [];
        mouseClick(delegateFor(bar, "pinnedRepeater", tc.discordId), 10, 10, Qt.RightButton);
        answer(0, {
            rev: 2,
            items: tree()
        });
        let options = Config.defaults();
        options.bar.tray.pinnedItems = ["discord_status_icon_1"];
        Config.options = options;
        compare(shownIds(bar, "overflowRepeater"), [tc.discordId]);
        tryVerify(() => sent().length === 3, 1000, "the moved item's menu closed");
        compare(sent().slice(1), [event(tc.discordId, "0", "opened"), event(tc.discordId, "0", "closed")]);
    }

    function test_menuHeightBoundedByScreen() {
        frame([fcitx()]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        host.screenHeight = 400;
        host.menu.open();
        const many = [];
        for (let i = 0; i < 100; i++)
            many.push({
                id: String(100 + i),
                type: "item",
                label: "Entry " + i,
                enabled: true,
                toggle: null,
                checked: null,
                icon: null,
                submenu: false,
                children: []
            });
        answer(0, {
            rev: 2,
            items: many
        });
        placed(host.menu);
        verify(host.menu.implicitHeight <= 400, "the menu fits its screen: " + host.menu.implicitHeight);
        const flick = findChild(host.menu.contentItem, "trayMenuFlick");
        verify(flick.contentHeight > flick.height, "the entries scroll inside it");
        compare(flick.interactive, true);
        host.menu.close();
        Backend.calls = [];
        host.menu.open();
        answer(0, {
            rev: 2,
            items: tree()
        });
        placed(host.menu);
        compare(flick.interactive, false);
        verify(host.menu.implicitHeight < 400);
    }

    function longTree(count, submenuChildren) {
        const plain = n => {
            const out = [];
            for (let i = 0; i < n; i++)
                out.push({
                    id: String(100 + i),
                    type: "item",
                    label: "Entry " + i,
                    enabled: true,
                    toggle: null,
                    checked: null,
                    icon: null,
                    submenu: false,
                    children: []
                });
            return out;
        };
        const tree = plain(count);
        if (submenuChildren !== undefined) {
            const children = plain(submenuChildren).map(entry => Object.assign(entry, {
                    id: String(Number(entry.id) + 1000)
                }));
            tree.push({
                id: "5",
                type: "item",
                label: "More",
                enabled: true,
                toggle: null,
                checked: null,
                icon: null,
                submenu: true,
                children: children
            });
        }
        return tree;
    }

    function openHostedMenu(host, tree) {
        const icon = findChild(host, "hostedItem");
        mouseClick(icon, 10, 10, Qt.RightButton);
        const menu = findChild(icon, "trayMenu");
        answer(0, {
            rev: 2,
            items: tree
        });
        compare(menu.visible, true);
        placed(menu);
        return menu;
    }

    function test_submenuStartsAtTheTopWithItsBackRow() {
        frame([fcitx()]);
        const host = createTemporaryObject(menuHost, tc, {
            rowId: tc.fcitxId
        });
        host.screenHeight = 420;
        const menu = host.menu;
        menu.open();
        answer(0, {
            rev: 2,
            items: longTree(30, 30)
        });
        placed(menu);
        const flick = findChild(menu.contentItem, "trayMenuFlick");
        verify(flick.contentHeight > flick.height, "the root scrolls");
        flick.contentY = flick.contentHeight - flick.height;
        const more = entryRow(menu, "5");
        mouseClick(more);
        answer(2, null);
        answer(3, {
            rev: 2,
            items: longTree(30, 30)
        });
        placed(menu);
        compare(shownEntries(menu)[0], "1100");
        compare(flick.contentY, 0);
        const first = entryRow(menu, "1100");
        const firstY = first.mapToItem(flick, 0, 0).y;
        verify(firstY >= 0 && firstY + first.height <= flick.height, "the first entry is in view: " + firstY);
        const back = backRow(menu);
        compare(back.visible, true);
        for (let at = back.parent; at; at = at.parent)
            verify(at !== flick, "the back row is not in the scrolling area");
        const backY = back.mapToItem(menu.contentItem, 0, 0).y;
        verify(backY >= 0 && backY + back.height <= menu.height, "the back row is in view: " + backY);
        flick.contentY = flick.contentHeight - flick.height;
        compare(back.mapToItem(menu.contentItem, 0, 0).y, backY);
    }

    function test_menuHeightFitsBelowTopBar() {
        frame([fcitx()]);
        const host = createTemporaryObject(itemHost, tc, {
            rowId: tc.fcitxId,
            itemY: 10
        });
        host.height = 40;
        host.screenHeight = 400;
        const menu = openHostedMenu(host, longTree(100));
        compare(menu.anchor.gravity & Edges.Top, 0);
        compare(menu.implicitHeight, 360);
        compare(findChild(menu.contentItem, "trayMenuFlick").interactive, true);
    }

    function test_menuHeightFitsAboveBottomBar() {
        let options = Config.defaults();
        options.bar.bottom = true;
        Config.options = options;
        frame([fcitx()]);
        const host = createTemporaryObject(itemHost, tc, {
            rowId: tc.fcitxId,
            itemY: 10
        });
        host.height = 40;
        host.anchoredTop = false;
        host.anchoredBottom = true;
        host.screenHeight = 400;
        const menu = openHostedMenu(host, longTree(100));
        verify((menu.anchor.gravity & Edges.Top) !== 0, "it grows up");
        compare(menu.implicitHeight, 360);
    }

    function test_menuHeightBesideVerticalBar() {
        let options = Config.defaults();
        options.bar.bottom = true;
        options.bar.vertical = true;
        Config.options = options;
        frame([fcitx()]);
        const host = createTemporaryObject(itemHost, tc, {
            rowId: tc.fcitxId,
            itemY: 100
        });
        host.height = 400;
        host.anchoredTop = true;
        host.anchoredBottom = true;
        host.screenHeight = 400;
        const menu = openHostedMenu(host, longTree(100));
        verify((menu.anchor.gravity & Edges.Left) !== 0, "it grows away from the right-hand bar");
        compare(menu.anchor.gravity & Edges.Top, 0);
        compare(menu.implicitHeight, 300);
    }

    function test_menuNearTheEdgeKeepsAMinimum() {
        let options = Config.defaults();
        options.bar.vertical = true;
        Config.options = options;
        frame([fcitx()]);
        const host = createTemporaryObject(itemHost, tc, {
            rowId: tc.fcitxId,
            itemY: 380
        });
        host.height = 400;
        host.anchoredBottom = true;
        host.screenHeight = 400;
        const menu = openHostedMenu(host, longTree(100));
        compare(menu.implicitHeight, 4 * 32 + 12);
        compare(findChild(menu.contentItem, "trayMenuFlick").interactive, true);
    }

    function menuOnScreen(menu, windowLeft, windowTop) {
        const r = menu.anchor.windowRect();
        const edges = menu.anchor.edges;
        const gravity = menu.anchor.gravity;
        const ax = (edges & Edges.Left) ? r.x : (edges & Edges.Right) ? r.x + r.w : r.x + r.w / 2;
        const ay = (edges & Edges.Top) ? r.y : (edges & Edges.Bottom) ? r.y + r.h : r.y + r.h / 2;
        const w = menu.implicitWidth;
        const h = menu.implicitHeight;
        const x = (gravity & Edges.Left) ? ax - w : (gravity & Edges.Right) ? ax : ax - w / 2;
        const y = (gravity & Edges.Top) ? ay - h : (gravity & Edges.Bottom) ? ay : ay - h / 2;
        return {
            x: windowLeft + x,
            y: windowTop + y,
            w: w,
            h: h
        };
    }

    function overlaps(a, b) {
        return a.x < b.x + b.w && b.x < a.x + a.w && a.y < b.y + b.h && b.y < a.y + a.h;
    }

    function barHost(side) {
        let options = Config.defaults();
        options.bar.bottom = side === "bottom" || side === "right";
        options.bar.vertical = side === "left" || side === "right";
        Config.options = options;
        const vertical = options.bar.vertical;
        const host = createTemporaryObject(itemHost, tc, {
            rowId: tc.fcitxId,
            itemX: vertical ? (side === "left" ? 13.6 : 60 - 46 + 13.6) : 500,
            itemY: vertical ? 100 : (side === "top" ? 8.6 : 63 - 40 + 8.6)
        });
        host.width = vertical ? 60 : 1000;
        host.height = vertical ? 400 : 63;
        host.anchoredTop = side !== "bottom";
        host.anchoredBottom = side !== "top";
        host.screenHeight = 400;
        const windowLeft = side === "right" ? 1000 - 60 : 0;
        const windowTop = side === "bottom" ? 400 - 63 : 0;
        const bar = side === "top" ? {
            x: 0,
            y: 0,
            w: 1000,
            h: 40
        } : side === "bottom" ? {
            x: 0,
            y: 360,
            w: 1000,
            h: 40
        } : side === "left" ? {
            x: 0,
            y: 0,
            w: 46,
            h: 400
        } : {
            x: 1000 - 46,
            y: 0,
            w: 46,
            h: 400
        };
        return {
            host: host,
            bar: bar,
            windowLeft: windowLeft,
            windowTop: windowTop
        };
    }

    function test_menuOpensFromTheBarsOuterEdge() {
        for (const side of ["top", "bottom", "left", "right"]) {
            for (const tall of [true, false]) {
                init();
                frame([fcitx()]);
                const at = barHost(side);
                const menu = openHostedMenu(at.host, tall ? longTree(100) : tree());
                const placed = menuOnScreen(menu, at.windowLeft, at.windowTop);
                const label = side + (tall ? " tall" : " short") + " " + JSON.stringify(placed);
                verify(!overlaps(placed, at.bar), "clear of the bar: " + label);
                verify(placed.y >= 0 && placed.y + placed.h <= 400, "on the screen: " + label);
                if (side === "top") {
                    compare(placed.y, 40, label);
                    if (tall)
                        compare(placed.y + placed.h, 400, label);
                } else if (side === "bottom") {
                    compare(placed.y + placed.h, 360, label);
                    if (tall)
                        compare(placed.y, 0, label);
                } else if (side === "left") {
                    compare(placed.x, 46, label);
                    if (tall)
                        compare(placed.y + placed.h, 400, label);
                } else {
                    compare(placed.x + placed.w, 1000 - 46, label);
                    if (tall)
                        compare(placed.y + placed.h, 400, label);
                }
                menu.close();
                at.host.destroy();
                wait(0);
            }
        }
    }

    function test_menuOnAHalfPixelIconOpensAtTheBottomBarsEdge() {
        frame([fcitx()]);
        const at = barHost("bottom");
        at.host.itemY = 63 - 40 + 8.5;
        const icon = findChild(at.host, "hostedItem");
        const menu = findChild(icon, "trayMenu");
        for (const round of [1, 2]) {
            mouseClick(icon, 10, 10, Qt.RightButton);
            answer(Backend.calls.length - 1, {
                rev: 2,
                items: longTree(100)
            });
            compare(menu.visible, true);
            placed(menu);
            const r = menu.anchor.windowRect();
            const label = "open " + round + ": " + JSON.stringify(r);
            compare(r.y, 63 - 40, "the anchor starts at the bar's edge, " + label);
            compare(r.h, 40, label);
            compare(menu._maxHeight, 400 - 40, label);
            const onScreen = menuOnScreen(menu, at.windowLeft, at.windowTop);
            verify(!overlaps(onScreen, at.bar), "clear of the bar: " + JSON.stringify(onScreen));
            compare(onScreen.y, 0, "up to the screen's top: " + JSON.stringify(onScreen));
            menu.close();
        }
    }

    function test_menuOnAHalfPixelIconOpensAtTheRightBarsEdge() {
        frame([fcitx()]);
        const at = barHost("right");
        at.host.itemX = 60 - 46 + 13.5;
        const menu = openHostedMenu(at.host, tree());
        const r = menu.anchor.windowRect();
        compare(r.x, 60 - 46, "the anchor starts at the bar's edge: " + JSON.stringify(r));
        compare(r.w, 46, JSON.stringify(r));
        const onScreen = menuOnScreen(menu, at.windowLeft, at.windowTop);
        compare(onScreen.x + onScreen.w, 1000 - 46, JSON.stringify(onScreen));
    }

    function test_tooltipNeverBlocksTheIcon() {
        frame([fcitx()]);
        const host = createTemporaryObject(itemHost, tc, {
            rowId: tc.fcitxId,
            itemX: 300,
            itemY: 8
        });
        const icon = findChild(host, "hostedItem");
        const tooltip = findChild(icon, "trayTooltip");
        const window = tc.Window.window;
        const windowHeight = window.height;
        window.height = 63;
        tryVerify(() => window.contentItem.height === 63, 1000, "the window is 63 px tall");
        mouseMove(icon, 10, 10);
        tryVerify(() => tooltip.visible && tooltip.opacity === 1, 1000, "the tooltip shows");
        compare(tooltip.content, "Input Method");
        const tipCentre = tooltip.contentItem.mapToItem(null, tooltip.contentItem.width / 2, 0).x;
        const iconCentre = icon.mapToItem(null, icon.width / 2, 0).x;
        verify(Math.abs(tipCentre - iconCentre) <= 1, "centred: tooltip " + tipCentre + ", icon " + iconCentre);
        mouseClick(icon, 10, icon.height - 3, Qt.LeftButton);
        compare(sent(), ["tray.activate " + JSON.stringify({
                item: tc.fcitxId
            })]);
        compare(tooltip.visible, true);
        tooltip.x = 0;
        tooltip.y = 0;
        waitForItemPolished(tooltip.contentItem);
        const over = tooltip.contentItem.mapToItem(icon, 0, 0);
        verify(over.y < icon.height && over.y + tooltip.contentItem.height > icon.height - 3, "the tooltip covers the lower half: " + JSON.stringify(over));
        mouseClick(icon, 10, icon.height - 3, Qt.LeftButton);
        compare(sent().length, 2);
        compare(sent()[1], sent()[0]);
        mouseMove(icon, -50, -5);
        window.height = windowHeight;
        tryVerify(() => window.contentItem.height === windowHeight, 1000, "the window is back");
    }

    function test_escapeCloses() {
        const host = openMenu();
        keyClick(Qt.Key_Escape);
        compare(host.menu.isOpen, false);
        compare(sent().slice(2), [event(tc.fcitxId, "0", "closed")]);
    }
}
