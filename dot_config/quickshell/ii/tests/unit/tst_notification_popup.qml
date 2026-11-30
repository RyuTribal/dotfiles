import QtQuick
import QtTest
import qs
import qs.services
import qs.modules.notificationPopup

TestCase {
    id: testCase

    property double rev: 0
    readonly property double base: Date.now() - 30000
    readonly property var ids1: row(101, "check-ids", 0, "ids one")
    readonly property var dnd1: row(130, "check-dnd", 1000, "dnd one")
    readonly property var new1: row(140, "check-new", 2000, "new one")

    function row(id, app, offset, summary) {
        return {
            id: String(id),
            rev: 1,
            app_name: app,
            app_icon: "",
            desktop_entry: app,
            summary: summary,
            body: "",
            image: "",
            urgency: "critical",
            time: testCase.base + offset,
            actions: [],
            popup: true,
            popup_at: testCase.base,
            popup_until: null,
            held: false,
            transient: false
        };
    }

    function frame(items) {
        testCase.rev += 1;
        Notifications.topic._apply({
            t: "snapshot",
            topic: "notify",
            rev: testCase.rev,
            status: "ok",
            source: "live",
            observed_at: 1,
            ops: [],
            data: {
                server: {
                    name: "org.freedesktop.Notifications",
                    owned: true
                },
                dnd: false,
                count: items.length,
                items: items.slice().reverse()
            }
        });
    }

    function makePopup() {
        const scope = createTemporaryObject(popupComponent, testCase);
        const window = scope.data.find(child => child.mask !== undefined);
        verify(window, "the popup has its window");
        const list = window.contentItem.children.find(child => child.popup === true);
        verify(list, "the window holds the popup list");
        return {
            window: window,
            list: list
        };
    }

    function windowRect(item) {
        const origin = item.mapToItem(null, 0, 0);
        const extent = item.mapToItem(null, item.width, item.height);
        return {
            x: Math.trunc(origin.x),
            y: Math.trunc(origin.y),
            width: Math.ceil(extent.x - origin.x),
            height: Math.ceil(extent.y - origin.y)
        };
    }

    function text(rect) {
        return `(${rect.x}, ${rect.y}, ${rect.width}x${rect.height})`;
    }

    function checkMaskCoversGroups(popup, label) {
        const list = popup.list;
        verify(list.count > 0, `${label}: the popup shows a group`);
        const mask = windowRect(popup.window.mask.item);
        const where = `the mask ${text(mask)} (originY ${list.originY}, contentY ${list.contentY})`;
        for (let index = 0; index < list.count; index++) {
            const group = list.itemAtIndex(index);
            verify(group, `${label}: group ${index} has a delegate`);
            const drawn = windowRect(group);
            const insideX = drawn.x >= mask.x && drawn.x + drawn.width <= mask.x + mask.width;
            const insideY = drawn.y >= mask.y && drawn.y + drawn.height <= mask.y + mask.height;
            const inside = insideX && insideY;
            verify(inside, `${label}: ${group.modelData} is drawn at ${text(drawn)}, outside ${where}`);
        }
        const first = windowRect(list.itemAtIndex(0));
        const last = windowRect(list.itemAtIndex(list.count - 1));
        verify(Math.abs(mask.y - first.y) <= 1, `${label}: ${where} starts at the first group's top ${first.y}`);
        const lastBottom = last.y + last.height;
        verify(Math.abs(mask.y + mask.height - lastBottom) <= 1, `${label}: ${where} ends at the last group's bottom ${lastBottom}`);
    }

    function shownGroups(list) {
        return list.contentItem.children.filter(child => child.modelData !== undefined && child.visible && child.opacity > 0);
    }

    function groupItem(list, appName) {
        return list.contentItem.children.find(child => child.modelData === appName) ?? null;
    }

    function fadeOf(group) {
        return group.data.find(child => child.property === "opacity" && child.to === 0);
    }

    function settled(list, apps) {
        const shown = shownGroups(list);
        if (shown.map(group => group.modelData).sort().join() !== apps.slice().sort().join())
            return false;
        if (!shown.every(group => group.opacity === 1 && group.scale === 1))
            return false;
        if (list.contentItem.children.some(child => child.modelData !== undefined && child.ListView.delayRemove))
            return false;
        const height = shown.reduce((sum, group) => sum + group.height, 0) + list.spacing * Math.max(0, shown.length - 1);
        return Math.abs(list.contentHeight - height) < 0.5;
    }

    function settle(list, apps) {
        tryVerify(() => settled(list, apps), 5000, `the list settles on [${apps.join(", ")}]`);
    }

    function onDelegateMade(list, appName, made) {
        let done = false;
        list.contentItem.childrenChanged.connect(() => {
            if (done)
                return;
            const group = groupItem(list, appName);
            if (group) {
                done = true;
                made(group);
            }
        });
    }

    function init() {
        GlobalStates.screenLocked = false;
        frame([]);
        compare(Notifications.popupList.length, 0, "no popup is left from the last test");
    }

    function test_mask_covers_first_groups() {
        const popup = makePopup();
        frame([ids1, dnd1]);
        settle(popup.list, ["check-ids", "check-dnd"]);
        compare(popup.list.originY, 0, "nothing has left yet");
        checkMaskCoversGroups(popup, "first groups");
    }

    function test_mask_covers_groups_after_one_left_above() {
        const popup = makePopup();
        frame([ids1, new1]);
        settle(popup.list, ["check-ids", "check-new"]);
        frame([ids1]);
        settle(popup.list, ["check-ids"]);
        compare(popup.list.count, 1, "check-new is gone");
        verify(popup.list.originY > 0, `the list's origin moved (originY ${popup.list.originY})`);
        checkMaskCoversGroups(popup, "after check-new left above check-ids");
    }

    function test_mask_covers_next_popup_after_the_last_one_left() {
        const popup = makePopup();
        frame([new1]);
        settle(popup.list, ["check-new"]);
        frame([]);
        tryVerify(() => !popup.window.visible, 5000, "the window hides once check-new has left");
        frame([dnd1]);
        settle(popup.list, ["check-dnd"]);
        compare(popup.list.count, 1, "only check-dnd shows");
        checkMaskCoversGroups(popup, "the next popup");
    }

    function test_last_group_leaves_before_the_window_hides() {
        const popup = makePopup();
        frame([new1]);
        settle(popup.list, ["check-new"]);
        const fade = fadeOf(groupItem(popup.list, "check-new"));
        verify(fade, "check-new has its fade");
        let shownAtFade = null;
        let heightAtHide = null;
        fade.runningChanged.connect(() => {
            if (fade.running && shownAtFade === null)
                shownAtFade = popup.window.visible;
        });
        popup.window.visibleChanged.connect(() => {
            if (!popup.window.visible && heightAtHide === null)
                heightAtHide = popup.list.contentHeight;
        });
        frame([]);
        tryVerify(() => !popup.window.visible, 5000, "the window hides once check-new has left");
        compare(shownAtFade, true, "check-new's fade started in the shown window");
        compare(heightAtHide, 0, "the window hid once the list had given its space back");
        compare(windowRect(popup.window.mask.item).height, 0, "the hidden window's mask is empty");
        let besideDnd = null;
        onDelegateMade(popup.list, "check-dnd", () => {
            besideDnd = shownGroups(popup.list).filter(group => group.modelData !== "check-dnd").map(group => `${group.modelData} (opacity ${group.opacity})`).join(", ");
        });
        frame([dnd1]);
        tryVerify(() => besideDnd !== null, 5000, "check-dnd's delegate is made");
        compare(besideDnd, "", "no other group shows beside check-dnd");
    }

    function test_popup_that_shows_the_window_appears() {
        const popup = makePopup();
        verify(!popup.window.visible, "the window is hidden with no popup");
        let made = null;
        let lowest = null;
        onDelegateMade(popup.list, "check-dnd", group => {
            made = group;
            lowest = {
                opacity: group.opacity,
                scale: group.scale
            };
            group.opacityChanged.connect(() => lowest.opacity = Math.min(lowest.opacity, group.opacity));
            group.scaleChanged.connect(() => lowest.scale = Math.min(lowest.scale, group.scale));
        });
        frame([dnd1]);
        tryVerify(() => made !== null, 5000, "check-dnd's delegate is made");
        verify(lowest.opacity < 1 && lowest.scale < 1, `check-dnd appears from small and clear (lowest opacity ${lowest.opacity}, scale ${lowest.scale})`);
        tryVerify(() => made.opacity === 1 && made.scale === 1, 5000, "check-dnd ends opaque at full size");
    }

    function test_group_dismissed_while_locked_is_gone_at_unlock() {
        const popup = makePopup();
        frame([dnd1, new1]);
        settle(popup.list, ["check-dnd", "check-new"]);
        GlobalStates.screenLocked = true;
        verify(!popup.window.visible, "the window hides while locked");
        let shownWhileLocked = false;
        popup.window.visibleChanged.connect(() => {
            if (popup.window.visible && GlobalStates.screenLocked)
                shownWhileLocked = true;
        });
        const fade = fadeOf(groupItem(popup.list, "check-new"));
        let faded = false;
        fade.runningChanged.connect(() => {
            if (fade.running)
                faded = true;
        });
        frame([dnd1]);
        tryVerify(() => groupItem(popup.list, "check-new") === null, 5000, "check-new is gone while locked");
        verify(!faded, "check-new left without its fade");
        verify(!shownWhileLocked, "the window never showed while locked");
        GlobalStates.screenLocked = false;
        const shown = shownGroups(popup.list).map(group => `${group.modelData} (opacity ${group.opacity})`);
        compare(shown.join(", "), "check-dnd (opacity 1)", "only check-dnd shows at unlock, as it was");
    }

    name: "NotificationPopup"
    when: windowShown
    width: 420
    height: 800

    Component {
        id: popupComponent

        NotificationPopup {}
    }
}
