pragma ComponentBehavior: Bound

import "../../services/calendar.js" as CalendarText
import "days.js" as Days
import QtQuick
import QtQuick.Controls

// Pages a view's periods on three SwipeView pages; each PeriodPage holds a `pageDelegate` instance, given as `periodPage`.
SwipeView {
    id: root

    required property string period
    property string shownDay: ""
    property var pageRows: [[], [], []]
    property var pageKnown: [true, true, true]
    property bool reducedMotion: false
    required property Component pageDelegate
    readonly property var pageDays: _pageDays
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
    readonly property bool turning: _phase !== ""

    property var _pageDays: ["", "", ""]
    // Each wait spans two frame swaps, so the slide's first and last frames carry no other work.
    property string _phase: ""
    property int _side: 0
    property int _swaps: 0
    property bool _changing: false

    function same(day, other) {
        return day !== "" && other !== "" && Days.firstDayOf(period, day) === Days.firstDayOf(period, other);
    }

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

    function settle() {
        if (_phase === "starting")
            currentIndex += _side;
        (contentItem as ListView).positionViewAtIndex(currentIndex, ListView.Beginning);
        if (_phase !== "")
            _arrange();
    }

    function _arrange() {
        _phase = "";
        if (currentIndex === 0)
            moveItem(2, 0);
        else if (currentIndex === 2)
            moveItem(0, 2);
        // Before layout there is no width to position by.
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

    // Hidden views skip arranging, so they never rebuild under another view's turn.
    onShownDayChanged: {
        if (!_changing && _phase === "" && count === 3 && visible)
            _arrange();
    }
    onVisibleChanged: {
        if (visible && _phase === "" && count === 3 && !same((currentItem as PeriodPage).day, shownDay))
            _arrange();
    }
    onCountChanged: {
        if (count === 3) {
            currentIndex = 1;
            _arrange();
        }
    }

    // Polled per frame, not on contentX: a resize during the slide moves the page after contentX's last change.
    FrameAnimation {
        running: root._phase === "sliding"
        onTriggered: {
            if (Math.abs((root.contentItem as ListView).contentX - root.currentItem.x) < 0.5) {
                root._swaps = 0;
                root._phase = "landed";
            }
        }
    }

    // The phase changes nothing on screen, so an idle window draws no frame to count; ask for one.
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
