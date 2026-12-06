pragma ComponentBehavior: Bound

import "../../services/calendar.js" as CalendarText
import "days.js" as Days
import QtQuick
import QtQuick.Controls

// A view's periods (its weeks, months or agenda pages), as the top menu's tab strip pages its tabs:
// three pages on a SwipeView, the shown period in the middle and the periods either side built beside
// it with their rows, so a turn of one period only moves pages, on the style's own page move. The
// pointer never drags it; its owner turns it. Each page (a PeriodPage) holds an instance of
// `pageDelegate`, given the page as `periodPage`: its day (a day of its period), range, rows, whether
// they are its range's answer, and whether it is current.
SwipeView {
    id: root

    // CalendarText.rangeOf's view: what a page holds and a turn steps by (Days.page).
    required property string period
    // A day of the period shown; "" while there is none.
    property string shownDay: ""
    // The rows of each page's period, by page, and whether they are its range's answer.
    property var pageRows: [[], [], []]
    property var pageKnown: [true, true, true]
    property bool reducedMotion: false
    required property Component pageDelegate
    // A day of each page's period, by page: at rest the shown period and the periods either side of it.
    readonly property var pageDays: _pageDays
    // The page that holds the shown period, from the turn's start, before its slide has begun; its index
    // and its delegate.
    readonly property int shownPage: {
        const page = _pageDays.findIndex(day => same(day, shownDay));
        return page >= 0 ? page : (currentItem as PeriodPage)?.index ?? 1;
    }
    readonly property PeriodPage shownPeriodPage: {
        for (let at = 0; at < count; at++) {
            const page = itemAt(at) as PeriodPage;
            if (page.index === shownPage)
                return page;
        }
        return null;
    }
    readonly property Item shownContent: shownPeriodPage?.content ?? null
    // From a turn's start until its pages stand: what would change the pages meanwhile waits for them.
    readonly property bool turning: _phase !== ""

    property var _pageDays: ["", "", ""]
    // A turn's phases: "starting" until the frame with the turn's changes is on screen, "sliding" while
    // the pages move, "landed" until the frame with the pages at rest is on screen, then "" once they
    // stand in their places again. Each wait is two frames swapped: the second is a frame synchronised
    // after what came before, so neither the slide's first frame nor its last carries other work.
    property string _phase: ""
    property int _side: 0
    property int _swaps: 0
    // While a turn's `change` moves the shown day, which the turn itself puts on a page.
    property bool _changing: false

    function same(day, other) {
        return day !== "" && other !== "" && Days.firstDayOf(period, day) === Days.firstDayOf(period, other);
    }

    // Turns one page in the direction of `step`, however many periods `change` moves. Only a period
    // farther than one, as Today's, is put on the page beside first. The slide starts once the frame
    // with the turn's changes (the title, the page put beside, its owner's lines) is on screen, so the
    // first frame of the slide never carries their cost.
    function turnPage(step, change) {
        settle();
        _changing = true;
        change();
        _changing = false;
        if (reducedMotion || step === 0) {
            _arrange();
            return;
        }
        const side = step > 0 ? 1 : -1;
        const beside = itemAt(currentIndex + side) as PeriodPage;
        if (!same(beside.day, shownDay))
            _pageDays = _pageDays.map((day, page) => page === beside.index ? shownDay : day);
        _side = side;
        _swaps = 0;
        _phase = "starting";
    }

    // Ends a turn at once, as a click on a page does, so what opens beside it opens at rest.
    function settle() {
        if (_phase === "starting")
            currentIndex += _side;
        (contentItem as ListView).positionViewAtIndex(currentIndex, ListView.Beginning);
        if (_phase !== "")
            _arrange();
    }

    // At rest: the shown page in the middle and the periods either side on the pages beside it. A page
    // whose period changes rebuilds here, out of view.
    function _arrange() {
        _phase = "";
        if (currentIndex === 0)
            moveItem(2, 0);
        else if (currentIndex === 2)
            moveItem(0, 2);
        // Not sized yet, as a view that has just come into view: the view stands on its page once laid out.
        if (width > 0)
            (contentItem as ListView).positionViewAtIndex(currentIndex, ListView.Beginning);
        const days = ["", "", ""];
        for (let at = 0; at < 3; at++) {
            const page = (itemAt(at) as PeriodPage).index;
            const day = shownDay === "" ? "" : at === 1 ? shownDay : Days.page(period, shownDay, at - 1);
            days[page] = same(_pageDays[page], day) ? _pageDays[page] : day;
        }
        if (JSON.stringify(days) !== JSON.stringify(_pageDays))
            _pageDays = days;
    }

    interactive: false
    clip: true

    // Out of view, the pages wait to follow the shown day until they show again, so they never rebuild
    // under another view's turn.
    onShownDayChanged: {
        if (!_changing && _phase === "" && count === 3 && visible)
            _arrange();
    }
    onVisibleChanged: {
        if (visible && _phase === "" && count === 3 && !same((currentItem as PeriodPage).day, shownDay))
            _arrange();
    }
    // The pages are all empty at first: the middle one shows the period.
    onCountChanged: {
        if (count === 3) {
            currentIndex = 1;
            _arrange();
        }
    }

    // The slide ends on the frame the view stands where the shown page is. Checked each frame, not on
    // contentX changes: a view resized during the slide places the page after its last contentX change.
    FrameAnimation {
        running: root._phase === "sliding"
        onTriggered: {
            if (Math.abs((root.contentItem as ListView).contentX - root.currentItem.x) < 0.5) {
                root._swaps = 0;
                root._phase = "landed";
            }
        }
    }

    // A wait asks for each frame it counts: its phase changes nothing on screen, so a window with nothing
    // else to draw would show no frame, and the pages would wait for the next thing drawn.
    on_PhaseChanged: {
        if (_phase === "starting" || _phase === "landed")
            Window.window?.update();
    }

    Connections {
        target: root.Window.window
        enabled: root._phase === "starting" || root._phase === "landed"
        function onFrameSwapped() {
            if (++root._swaps < 2) {
                root.Window.window.update();
                return;
            }
            if (root._phase === "starting") {
                root.currentIndex += root._side;
                root._phase = "sliding";
            } else {
                root._arrange();
            }
        }
    }

    Repeater {
        model: 3
        delegate: PeriodPage {}
    }

    component PeriodPage: Item {
        id: page

        required property int index
        readonly property bool current: SwipeView.isCurrentItem
        readonly property string day: root._pageDays[index]
        readonly property var range: day === "" ? null : CalendarText.rangeOf(root.period, day)
        // Held while the pages turn: what arrives meanwhile waits for them to stand.
        property var rows: []
        property bool known: true
        property Item content: null

        Binding on rows {
            when: !root.turning
            value: root.pageRows[page.index] ?? []
            restoreMode: Binding.RestoreNone
        }
        Binding on known {
            when: !root.turning
            value: root.pageKnown[page.index] ?? true
            restoreMode: Binding.RestoreNone
        }

        Component.onCompleted: page.content = root.pageDelegate.createObject(page, {
            periodPage: page
        })
    }
}
