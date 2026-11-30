import QtQuick
import QtTest
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The group lists of the sidebar and the popups: the real NotificationListView, StyledListView and
// NotificationGroup over the real services/Notifications.qml, fed axon `notify` frames. The rule for
// every settled layout: the first group sits at the top of the list and each later group at the
// previous group's y + height + spacing. Under StyledListView's add and remove transitions a group that grew while one
// ran (a new app's second row within 500 ms) left the groups below in place, overlapping it.
TestCase {
    id: testCase

    property double rev: 0
    readonly property double base: Date.now() - 30000
    readonly property var ids1: row(101, "check-ids", 0, "ids one")
    readonly property var ids2: row(102, "check-ids", 10, "ids two")
    readonly property var dnd1: row(130, "check-dnd", 1000, "dnd one")
    readonly property var dnd2: row(131, "check-dnd", 1012, "dnd two")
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
            urgency: "normal",
            time: testCase.base + offset,
            actions: [],
            popup: true,
            popup_at: testCase.base,
            popup_until: null,
            held: false,
            transient: false
        };
    }

    // One `notify` snapshot holding `items`, oldest first here and newest first on the wire, as
    // axond sends them.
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

    function groupItem(list, appName) {
        for (let index = 0; index < list.count; index++) {
            const group = list.itemAtIndex(index);
            if (group && group.modelData === appName)
                return group;
        }
        return null;
    }

    function geometry(list) {
        const groups = [];
        for (let index = 0; index < list.count; index++) {
            const group = list.itemAtIndex(index);
            groups.push(group ? `${group.modelData} y=${group.y} h=${group.height}` : "null");
        }
        return groups.join(" | ");
    }

    // A group removed at the top moves the list's origin instead of the groups below it, so the first
    // group sits at originY, and the list shows it at its top.
    function checkLayout(list, label) {
        compare(list.contentY, list.originY, `${label}: the list shows its first group at the top`);
        let expectedY = list.originY;
        for (let index = 0; index < list.count; index++) {
            const group = list.itemAtIndex(index);
            verify(group, `${label}: group ${index} has a delegate`);
            const where = `${group.modelData} at y=${group.y}, expected ${expectedY}`;
            verify(Math.abs(group.y - expectedY) < 0.5, `${label}: ${where} (${geometry(list)})`);
            expectedY = group.y + group.height + list.spacing;
        }
    }

    function checkAppearing(group, label) {
        const now = `opacity ${group.opacity}, scale ${group.scale}`;
        verify(group.opacity < 1 && group.scale < 1, `${label} starts small and clear (${now})`);
    }

    function makeList(popup) {
        return createTemporaryObject(popup ? popupListComponent : listComponent, testCase);
    }

    function shownGroups(list) {
        return list.contentItem.children.filter(child => child.modelData !== undefined && child.visible && child.opacity > 0);
    }

    function fadeOf(group) {
        return group.data.find(child => child.property === "opacity" && child.to === 0);
    }

    function appearOf(group) {
        return group.data.find(child => child.properties === "opacity,scale");
    }

    function rowDelegates(item) {
        let rows = [];
        for (const child of item.children) {
            if (child.notificationObject !== undefined)
                rows.push(child);
            else
                rows = rows.concat(rowDelegates(child));
        }
        return rows;
    }

    function atFinalHeight(group) {
        const shownRows = group.expanded ? group.notificationCount : Math.min(2, group.notificationCount);
        if (rowDelegates(group).length !== shownRows)
            return false;
        const background = group.children.find(child => child.clip === true && child.radius !== undefined);
        const content = background.data[0].implicitHeight + group.padding * 2;
        const target = group.expanded ? content : Math.min(80, content);
        return background.implicitHeight === target && group.height === target;
    }

    function settled(list, apps, extra) {
        if (extra && !extra())
            return false;
        const shown = shownGroups(list);
        if (shown.map(group => group.modelData).sort().join() !== apps.slice().sort().join())
            return false;
        if (!shown.every(group => group.opacity === 1 && group.scale === 1 && atFinalHeight(group)))
            return false;
        if (list.contentItem.children.some(child => child.modelData !== undefined && child.ListView.delayRemove))
            return false;
        const height = shown.reduce((sum, group) => sum + group.height, 0) + list.spacing * Math.max(0, shown.length - 1);
        return Math.abs(list.contentHeight - height) < 0.5;
    }

    function settle(list, apps, extra) {
        tryVerify(() => settled(list, apps, extra), 5000, `the list settles on [${apps.join(", ")}]`);
    }

    function holdAt(animation, reached, label) {
        if (reached === null) {
            let held = false;
            animation.runningChanged.connect(() => {
                if (animation.running && !held) {
                    held = true;
                    animation.pause();
                }
            });
            return () => tryVerify(() => animation.paused, 5000, label);
        }
        tryVerify(() => animation.running && reached(), 5000, label);
        animation.pause();
        return () => {};
    }

    function changeWhileHeld(list, animation, change, landed, label) {
        verify(animation.running && animation.paused, `${label}: the animation is held part-way`);
        change();
        list.forceLayout();
        tryVerify(landed, 5000, `${label}: the change takes effect while the animation is held`);
        verify(animation.paused, `${label}: the animation was still held`);
        animation.resume();
    }

    function onDelegateMade(list, appName, made) {
        let done = false;
        list.contentItem.childrenChanged.connect(() => {
            if (done)
                return;
            const group = list.contentItem.children.find(child => child.modelData === appName);
            if (group) {
                done = true;
                made(group);
            }
        });
    }

    function init() {
        frame([]);
        compare(Notifications.list.length, 0, "no notification is left from the last test");
    }

    // Two settled groups, then the upper one gains a row: the lower one moves down by what it gained.
    function test_settled_growth() {
        const list = makeList(false);
        frame([ids1, ids2, dnd1]);
        settle(list, ["check-ids", "check-dnd"]);
        const idsBefore = groupItem(list, "check-ids").y;
        const dndBefore = groupItem(list, "check-dnd").height;
        frame([ids1, ids2, dnd1, dnd2]);
        settle(list, ["check-ids", "check-dnd"], () => groupItem(list, "check-dnd")?.notificationCount === 2);
        const added = groupItem(list, "check-dnd").height - dndBefore;
        verify(added > 0, "check-dnd grew");
        compare(groupItem(list, "check-ids").y, idsBefore + added, "check-ids moved down by what check-dnd gained");
        checkLayout(list, "settled growth");
    }

    // check-dnd's first row makes a new group above check-ids, and its second row lands `gap` ms later,
    // while the new group still appears.
    function test_insert_then_grow_data() {
        return [
            {
                tag: "same frame",
                phase: "same"
            },
            {
                tag: "as it starts",
                phase: 0
            },
            {
                tag: "half way",
                phase: 0.5
            },
            {
                tag: "near its end",
                phase: 0.95
            },
            {
                tag: "after",
                phase: "after"
            }
        ];
    }
    function test_insert_then_grow(data) {
        const list = makeList(false);
        frame([ids1, ids2]);
        settle(list, ["check-ids"]);
        const grown = () => groupItem(list, "check-dnd")?.notificationCount === 2;
        if (data.phase === "same") {
            frame([ids1, ids2, dnd1, dnd2]);
        } else if (data.phase === "after") {
            frame([ids1, ids2, dnd1]);
            settle(list, ["check-ids", "check-dnd"]);
            frame([ids1, ids2, dnd1, dnd2]);
        } else {
            let appear = null;
            let held = null;
            onDelegateMade(list, "check-dnd", group => {
                appear = appearOf(group);
                if (data.phase === 0)
                    held = holdAt(appear, null, "check-dnd's appear animation starts");
            });
            frame([ids1, ids2, dnd1]);
            tryVerify(() => appear !== null, 5000, "check-dnd's delegate is made");
            if (held)
                held();
            else
                holdAt(appear, () => groupItem(list, "check-dnd").opacity >= data.phase, `check-dnd's appear animation reaches opacity ${data.phase}`);
            changeWhileHeld(list, appear, () => frame([ids1, ids2, dnd1, dnd2]), () => rowDelegates(groupItem(list, "check-dnd")).length === 2, "check-dnd's second row");
        }
        settle(list, ["check-ids", "check-dnd"], grown);
        compare(groupItem(list, "check-dnd").notificationCount, 2, "check-dnd holds both rows");
        checkLayout(list, "insert then grow " + data.tag);
    }

    // check-new (the newest group) is dismissed above check-dnd, which gains a row `gap` ms later,
    // while check-new still leaves.
    function test_remove_then_grow_data() {
        return [
            {
                tag: "as it starts",
                phase: 1
            },
            {
                tag: "half way",
                phase: 0.5
            },
            {
                tag: "near its end",
                phase: 0.05
            }
        ];
    }
    function test_remove_then_grow(data) {
        const list = makeList(false);
        frame([ids1, ids2, dnd1, new1]);
        settle(list, ["check-ids", "check-dnd", "check-new"]);
        const leaving = groupItem(list, "check-new");
        const fade = fadeOf(leaving);
        const held = data.phase === 1 ? holdAt(fade, null, "check-new's fade starts") : null;
        frame([ids1, ids2, dnd1]);
        if (held)
            held();
        else
            holdAt(fade, () => leaving.opacity <= data.phase, `check-new's fade reaches opacity ${data.phase}`);
        changeWhileHeld(list, fade, () => frame([ids1, ids2, dnd1, dnd2]), () => rowDelegates(groupItem(list, "check-dnd")).length === 2, "check-dnd's second row");
        settle(list, ["check-ids", "check-dnd"], () => groupItem(list, "check-dnd")?.notificationCount === 2);
        compare(list.count, 2, "check-new is gone");
        checkLayout(list, "remove then grow " + data.tag);
    }

    // A new group takes its space at once and fades and scales in from 0 to 1 in it.
    function test_new_group_appears_in_its_space() {
        const list = makeList(false);
        frame([ids1, ids2]);
        settle(list, ["check-ids"]);
        let held = null;
        let appear = null;
        onDelegateMade(list, "check-dnd", group => {
            appear = appearOf(group);
            held = holdAt(appear, null, "check-dnd's appear animation starts");
        });
        frame([ids1, ids2, dnd1]);
        tryVerify(() => held !== null, 5000, "check-dnd's delegate is made");
        held();
        const dnd = groupItem(list, "check-dnd");
        checkAppearing(dnd, "check-dnd");
        checkLayout(list, "while check-dnd appears");
        appear.resume();
        settle(list, ["check-ids", "check-dnd"]);
        checkLayout(list, "after check-dnd appeared");
    }

    // The groups there when the list is made show as they are.
    function test_first_groups_do_not_animate() {
        frame([ids1, ids2, dnd1]);
        const list = makeList(false);
        compare(list.count, 2);
        for (let index = 0; index < list.count; index++) {
            const group = list.itemAtIndex(index);
            verify(group, `group ${index} is made with the list`);
            compare(group.opacity, 1, group.modelData + " is opaque at once");
            compare(group.scale, 1, group.modelData + " is full size at once");
            verify(!appearOf(group).running, group.modelData + " does not animate");
        }
        settle(list, ["check-ids", "check-dnd"]);
        checkLayout(list, "first show");
    }

    // A dismissed group keeps its space while it fades out, then the groups below close the gap.
    function test_removed_group_keeps_its_space_until_it_has_left() {
        const list = makeList(false);
        frame([ids1, ids2, dnd1, new1]);
        settle(list, ["check-ids", "check-dnd", "check-new"]);
        const leaving = groupItem(list, "check-new");
        const dnd = groupItem(list, "check-dnd");
        const dndBefore = dnd.y;
        verify(dndBefore > 0, "check-dnd sits below check-new");
        let fadedWhileThere = false;
        leaving.opacityChanged.connect(() => {
            if (leaving.opacity > 0 && leaving.opacity < 1 && dnd.y === dndBefore)
                fadedWhileThere = true;
        });
        const fade = fadeOf(leaving);
        frame([ids1, ids2, dnd1]);
        holdAt(fade, () => leaving.opacity < 0.6, "check-new's fade passes opacity 0.6");
        compare(dnd.y, dndBefore, "check-dnd stays while check-new leaves");
        verify(fadedWhileThere, "check-new fades while it holds its space");
        fade.resume();
        settle(list, ["check-ids", "check-dnd"]);
        compare(dnd.y - list.contentY, 0, "check-dnd moves up to the top once check-new has left");
        checkLayout(list, "after check-new left");
    }

    // Cutting a group's fade short still gives its space back.
    function test_stopped_fade_gives_the_space_back() {
        const list = makeList(false);
        frame([ids1, ids2, dnd1, new1]);
        settle(list, ["check-ids", "check-dnd", "check-new"]);
        const leaving = groupItem(list, "check-new");
        const dnd = groupItem(list, "check-dnd");
        const fade = leaving.data.find(child => child.property === "opacity" && child.to === 0);
        verify(fade, "check-new has its fade");
        const held = holdAt(fade, null, "check-new's fade starts");
        frame([ids1, ids2, dnd1]);
        held();
        verify(leaving.opacity > 0, "check-new is still there, fading");
        fade.stop();
        tryVerify(() => dnd.y - list.contentY === 0, 5000, "check-dnd moves up once the fade stops");
        checkLayout(list, "after the stopped fade");
    }

    // A group dismissed while it still appears fades out from where it got to and gives its space back.
    function test_removed_while_appearing() {
        const list = makeList(false);
        frame([ids1, ids2]);
        settle(list, ["check-ids"]);
        let appear = null;
        onDelegateMade(list, "check-dnd", group => appear = appearOf(group));
        frame([ids1, ids2, dnd1]);
        tryVerify(() => appear !== null, 5000, "check-dnd's delegate is made");
        holdAt(appear, () => groupItem(list, "check-dnd").opacity >= 0.2, "check-dnd's appear animation reaches opacity 0.2");
        const dnd = groupItem(list, "check-dnd");
        frame([ids1, ids2]);
        list.forceLayout();
        verify(fadeOf(dnd).running, "check-dnd fades out from where its appear animation got to");
        settle(list, ["check-ids"]);
        compare(list.count, 1, "check-dnd is gone");
        checkLayout(list, "removed while appearing");
    }

    // Expanding the new group while it appears.
    function test_expand_while_appearing() {
        const list = makeList(false);
        frame([ids1, ids2]);
        settle(list, ["check-ids"]);
        let appear = null;
        onDelegateMade(list, "check-dnd", group => appear = appearOf(group));
        frame([ids1, ids2, dnd1, dnd2]);
        tryVerify(() => appear !== null, 5000, "check-dnd's delegate is made");
        holdAt(appear, () => groupItem(list, "check-dnd").opacity >= 0.2, "check-dnd's appear animation reaches opacity 0.2");
        groupItem(list, "check-dnd").toggleExpanded();
        verify(appear.paused, "check-dnd expands while it appears");
        appear.resume();
        settle(list, ["check-ids", "check-dnd"], () => groupItem(list, "check-dnd")?.expanded === true);
        verify(groupItem(list, "check-dnd").expanded, "check-dnd is expanded");
        checkLayout(list, "expanded while appearing");
    }

    // The popup list is the same list over the popup groups.
    function test_popup_list_insert_then_grow() {
        const list = makeList(true);
        frame([ids1, ids2]);
        settle(list, ["check-ids"]);
        let held = null;
        let appear = null;
        onDelegateMade(list, "check-dnd", group => {
            appear = appearOf(group);
            held = holdAt(appear, null, "the popup check-dnd's appear animation starts");
        });
        frame([ids1, ids2, dnd1]);
        tryVerify(() => held !== null, 5000, "the popup check-dnd's delegate is made");
        held();
        const dnd = groupItem(list, "check-dnd");
        checkAppearing(dnd, "the popup check-dnd");
        changeWhileHeld(list, appear, () => frame([ids1, ids2, dnd1, dnd2]), () => rowDelegates(dnd).length === 2, "the popup check-dnd's second row");
        settle(list, ["check-ids", "check-dnd"], () => dnd.notificationCount === 2);
        compare(dnd.opacity, 1);
        compare(dnd.scale, 1);
        compare(dnd.notificationCount, 2, "the popup check-dnd holds both rows");
        checkLayout(list, "popup insert then grow");
    }

    function test_leaving_groups_throw_nothing() {
        failOnWarning(/NotificationGroup\.qml.*TypeError/);
        const list = makeList(true);
        frame([ids1, dnd1, new1]);
        settle(list, ["check-ids", "check-dnd", "check-new"]);
        frame([ids1]);
        settle(list, ["check-ids"]);
        compare(list.count, 1, "check-dnd and check-new are gone");
    }

    function test_drag_past_threshold_dismisses() {
        const list = makeList(true);
        frame([ids1, dnd1]);
        settle(list, ["check-ids", "check-dnd"]);
        Backend.calls = [];
        const group = groupItem(list, "check-dnd");
        verify(group.qmlParent === list, "the group's qmlParent is its list");
        mousePress(group, 100, 20, Qt.LeftButton);
        for (let x = 110; x <= 200; x += 10)
            mouseMove(group, x, 20, 10, Qt.LeftButton);
        compare(list.dragIndex, group.index, "the list holds the dragged group's index");
        verify(list.dragDistance > group.dragConfirmThreshold, `the list holds the drag distance (${list.dragDistance})`);
        mouseRelease(group, 200, 20, Qt.LeftButton);
        tryVerify(() => Backend.calls.some(call => call.method === "notify.dismiss" && call.args.id === "130"), 5000, "check-dnd is dismissed");
        compare(list.dragIndex, -1, "the list's drag is reset");
        verify(!Backend.calls.some(call => call.method === "notify.dismiss" && call.args.id !== "130"), "nothing else is dismissed");
    }

    function test_group_added_while_hidden_appears() {
        const list = makeList(true);
        list.shown = false;
        let made = null;
        let lowest = null;
        onDelegateMade(list, "check-dnd", group => {
            made = group;
            lowest = {
                opacity: group.opacity,
                scale: group.scale
            };
            group.opacityChanged.connect(() => lowest.opacity = Math.min(lowest.opacity, group.opacity));
            group.scaleChanged.connect(() => lowest.scale = Math.min(lowest.scale, group.scale));
        });
        frame([dnd1]);
        tryVerify(() => made !== null, 5000, "check-dnd's delegate is made while the list is hidden");
        list.shown = true;
        verify(lowest.opacity < 1 && lowest.scale < 1, `check-dnd appears from small and clear (lowest opacity ${lowest.opacity}, scale ${lowest.scale})`);
        tryVerify(() => made.opacity === 1 && made.scale === 1, 5000, "check-dnd ends opaque at full size");
    }

    function test_group_removed_while_hidden_leaves_at_once() {
        const list = makeList(true);
        frame([ids1, dnd1]);
        settle(list, ["check-ids", "check-dnd"]);
        const fade = fadeOf(groupItem(list, "check-dnd"));
        let faded = false;
        fade.runningChanged.connect(() => {
            if (fade.running)
                faded = true;
        });
        list.shown = false;
        frame([ids1]);
        tryVerify(() => !list.contentItem.children.some(child => child.modelData === "check-dnd"), 5000, "check-dnd is gone");
        verify(!faded, "check-dnd left without its fade");
    }

    function dragSetup() {
        const list = makeList(true);
        frame([ids1, dnd1]);
        settle(list, ["check-ids", "check-dnd"]);
        Backend.calls = [];
        const group = groupItem(list, "check-dnd");
        const drag = {
            group: group,
            dragArea: group.children.find(child => child.dragReleased !== undefined),
            throwOut: group.data.find(child => child.animations !== undefined),
            now: 1000
        };
        drag.dragArea.clock = () => drag.now;
        return drag;
    }

    function thrownOut(drag) {
        const thrown = drag.throwOut.running;
        const dismissed = () => Backend.calls.some(call => call.method === "notify.dismiss" && call.args.id === "130");
        if (thrown)
            tryVerify(dismissed, 5000, "the thrown check-dnd is dismissed");
        else
            verify(!dismissed(), "check-dnd is not dismissed");
        return thrown;
    }

    function dragGroup(dx, dy, steps, duration) {
        const drag = dragSetup();
        mousePress(drag.group, 100, 20, Qt.LeftButton);
        for (let step = 1; step <= steps; step++)
            mouseMove(drag.group, 100 + dx * step / steps, 20 + dy * step / steps, -1, Qt.LeftButton);
        drag.now += duration;
        mouseRelease(drag.group, 100 + dx, 20 + dy, Qt.LeftButton);
        return thrownOut(drag);
    }

    function dragAndCancel(dx, steps, duration) {
        const drag = dragSetup();
        let canceled = false;
        drag.dragArea.canceled.connect(() => canceled = true);
        mousePress(drag.group, 100, 20, Qt.LeftButton);
        for (let step = 1; step <= steps; step++)
            mouseMove(drag.group, 100 + dx * step / steps, 20, -1, Qt.LeftButton);
        drag.now += duration;
        drag.dragArea.visible = false;
        verify(canceled, "the drag was canceled");
        const thrown = thrownOut(drag);
        mouseRelease(drag.group, 100 + dx, 20, Qt.LeftButton);
        return thrown;
    }

    function test_canceled_flick_does_not_dismiss() {
        verify(!dragAndCancel(60, 4, 20), "a 60 px flick (3000 px/s) that is canceled leaves check-dnd");
    }

    function test_canceled_long_drag_dismisses() {
        verify(dragAndCancel(150, 6, 1200), "a 150 px drag (125 px/s) that is canceled dismisses check-dnd");
    }

    function test_flick_dismisses() {
        verify(dragGroup(60, 0, 4, 20), "a 60 px flick in 20 ms (3000 px/s) dismisses check-dnd");
    }

    function test_short_slow_drag_does_not_dismiss() {
        verify(!dragGroup(60, 0, 6, 1200), "a 60 px drag over 1.2 s (50 px/s) leaves check-dnd");
    }

    function test_diagonal_drag_dismisses() {
        verify(dragGroup(150, 60, 10, 1200), "a drag of 150 px right and 60 px down, over 1.2 s, dismisses check-dnd");
    }

    function test_wheel_range_follows_the_origin() {
        const scrolling = Config.options.interactions.scrolling;
        const saved = Config.options;
        Config.options = {
            interactions: {
                scrolling: Object.assign({}, scrolling, {
                    fasterTouchpadScroll: true
                })
            }
        };
        const list = createTemporaryObject(shortListComponent, testCase);
        const apps = ["check-a", "check-b", "check-c", "check-d", "check-e"].map((app, index) => row(150 + index, app, 3000 + index * 10, app));
        frame(apps);
        settle(list, ["check-a", "check-b", "check-c", "check-d", "check-e"]);
        frame(apps.slice(0, 4));
        settle(list, ["check-a", "check-b", "check-c", "check-d"]);
        verify(list.originY > 0, `the list's origin moved (originY ${list.originY})`);
        list.positionViewAtEnd();
        const end = list.contentY;
        list.positionViewAtBeginning();
        const begin = list.contentY;
        verify(end > begin + 60, `the list scrolls (from ${begin} to ${end})`);
        function wheel(angle) {
            for (let index = 0; index + 1 < list.count; index++) {
                const group = list.itemAtIndex(index);
                const y = group.y + group.height + list.spacing / 2 - list.contentY;
                if (y > 0 && y < list.height) {
                    mouseWheel(list, list.width / 2, y, 0, angle);
                    tryVerify(() => list.contentY === list.scrollTargetY, 5000, `the scroll reaches its target ${list.scrollTargetY}`);
                    return;
                }
            }
            fail(`no gap between groups shows (contentY ${list.contentY})`);
        }
        wheel(-120);
        compare(list.contentY, begin + scrolling.mouseScrollFactor, "one step down");
        for (let step = 0; step < 10; step++)
            wheel(-120);
        compare(list.contentY, end, "the wheel reaches the end");
        for (let step = 0; step < 12; step++)
            wheel(120);
        compare(list.contentY, begin, "the wheel reaches the beginning");
        Config.options = saved;
    }

    name: "NotificationList"
    when: windowShown
    visible: true
    width: 420
    height: 800

    Component {
        id: listComponent

        NotificationListView {
            width: 400
            height: 760
        }
    }

    Component {
        id: shortListComponent

        NotificationListView {
            width: 400
            height: 150
        }
    }

    Component {
        id: popupListComponent

        NotificationListView {
            width: 400
            height: 760
            popup: true
        }
    }
}
