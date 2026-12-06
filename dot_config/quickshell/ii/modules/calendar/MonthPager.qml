pragma ComponentBehavior: Bound

import "../../services/calendar.js" as CalendarText
import "days.js" as Days
import QtQuick
import QtQuick.Controls

// A month's pages, as the top menu's tab strip pages its tabs: three pages on a SwipeView, the shown
// month in the middle and the months either side built beside it with their rows, so a turn of one
// month only moves pages, on the style's own page move. The pointer never drags it; its owner turns it.
// Each page (a MonthPage) holds an instance of `pageDelegate`, given the page as `monthPage`: its
// month (a day of it), range, days (the 42 of its grid), byDay (the rows of each) and whether it is
// current.
SwipeView {
    id: root

    // A day of the month shown; "" while there is none.
    property string shownMonth: ""
    // The rows of each page's month, by page.
    property var pageRows: [[], [], []]
    property bool reducedMotion: false
    required property Component pageDelegate
    // A day of each page's month, by page: at rest the shown month and the months either side of it.
    readonly property var pageMonths: _pageMonths
    // The page that holds the shown month, from the turn's start, before its slide has begun; its index
    // and its delegate.
    readonly property int shownPage: {
        const page = _pageMonths.findIndex(month => month !== "" && Days.sameMonth(month, shownMonth));
        return page >= 0 ? page : (currentItem as MonthPage)?.index ?? 1;
    }
    readonly property MonthPage shownMonthPage: {
        for (let at = 0; at < count; at++) {
            const page = itemAt(at) as MonthPage;
            if (page.index === shownPage)
                return page;
        }
        return null;
    }
    readonly property Item shownContent: shownMonthPage?.content ?? null

    property var _pageMonths: ["", "", ""]
    // A turn's phases: "starting" until the frame with the turn's changes is on screen, "sliding" while
    // the pages move, "landed" until the frame with the pages at rest is on screen, then "" once they
    // stand in their places again. Each wait is two frames swapped: the second is a frame synchronised
    // after what came before, so neither the slide's first frame nor its last carries other work.
    property string _phase: ""
    property int _side: 0
    property int _swaps: 0
    // Rows that arrive during a turn wait for the pages to stand.
    readonly property bool _sliding: _phase !== ""
    // While a turn's `change` moves the month, which the turn itself puts on a page.
    property bool _changing: false

    // Turns one page in the direction of `step`, however many months `change` moves. Only a month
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
        const beside = itemAt(currentIndex + side) as MonthPage;
        if (!Days.sameMonth(beside.month, shownMonth))
            _pageMonths = _pageMonths.map((month, page) => page === beside.index ? shownMonth : month);
        _side = side;
        _swaps = 0;
        _phase = "starting";
    }

    // Ends a turn at once, as a click on a cell does, so what opens beside a cell opens at rest.
    function settle() {
        if (_phase === "starting")
            currentIndex += _side;
        (contentItem as ListView).positionViewAtIndex(currentIndex, ListView.Beginning);
        if (_phase !== "")
            _arrange();
    }

    // At rest: the shown page in the middle and the months either side on the pages beside it. A page
    // whose month changes rebuilds here, out of view.
    function _arrange() {
        _phase = "";
        if (currentIndex === 0)
            moveItem(2, 0);
        else if (currentIndex === 2)
            moveItem(0, 2);
        (contentItem as ListView).positionViewAtIndex(currentIndex, ListView.Beginning);
        const months = ["", "", ""];
        for (let at = 0; at < 3; at++) {
            const page = (itemAt(at) as MonthPage).index;
            const month = shownMonth === "" ? "" : at === 1 ? shownMonth : Days.shiftMonth(shownMonth, at - 1);
            months[page] = _pageMonths[page] !== "" && Days.sameMonth(_pageMonths[page], month) ? _pageMonths[page] : month;
        }
        if (JSON.stringify(months) !== JSON.stringify(_pageMonths))
            _pageMonths = months;
    }

    interactive: false
    clip: true

    onShownMonthChanged: {
        if (!_changing && _phase === "" && count === 3)
            _arrange();
    }
    // The pages are all empty at first: the middle one shows the month.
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

    Connections {
        target: root.Window.window
        enabled: root._phase === "starting" || root._phase === "landed"
        function onFrameSwapped() {
            if (++root._swaps < 2)
                return;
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
        delegate: MonthPage {}
    }

    component MonthPage: Item {
        id: page

        required property int index
        readonly property bool current: SwipeView.isCurrentItem
        readonly property string month: root._pageMonths[index]
        readonly property var range: month === "" ? null : CalendarText.rangeOf("month", month)
        readonly property var days: range === null ? [] : Days.daysFrom(CalendarText.dayOf(range.from), 42)
        property var byDay: []
        property Item content: null

        Binding on byDay {
            when: !root._sliding
            value: page.range === null ? [] : Days.rowsByDay(page.days, root.pageRows[page.index] ?? [], page.range.from, page.range.to)
            restoreMode: Binding.RestoreNone
        }

        Component.onCompleted: page.content = root.pageDelegate.createObject(page, {
            monthPage: page
        })
    }
}
