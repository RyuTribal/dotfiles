import "fakes/calendar/frames.js" as Frames
import QtQuick
import QtTest
import qs.modules.bar
import qs.services

// The bar clock's tooltip: the real ClockWidgetTooltip.qml over fakes/bar's StyledPopup, which lays the
// content out in place, and the real Calendar singleton fed `calendar` frames through the stand-in
// Backend (backend_tests.sh, calendar_root). Every title is invented. Run it through backend_tests.sh.
TestCase {
    id: tc
    name: "ClockTooltip"
    visible: true
    when: windowShown
    width: 600
    height: 600

    Component {
        id: tooltipComponent
        ClockWidgetTooltip {}
    }

    function at(hour, minute) {
        return new Date(2026, 11, 3, hour, minute).getTime();
    }

    function init() {
        Backend.calls = [];
        Backend.up = true;
        Backend.instance = "one";
        Backend.now = at(14, 20);
        feed("ok", {});
    }

    function feed(status, overrides, error) {
        Calendar.topic._apply(Frames.frame(status, overrides === null ? null : Frames.data(overrides), error));
    }

    function make() {
        const tooltip = createTemporaryObject(tooltipComponent, tc);
        verify(tooltip !== null);
        return tooltip;
    }

    function descendants(item) {
        let found = [];
        for (const child of item.children)
            found = found.concat([child], descendants(child));
        return found;
    }

    function shown(item, top) {
        for (let at = item; at && at !== top; at = at.parent) {
            if (!at.visible)
                return false;
        }
        return true;
    }

    function lines(tooltip) {
        return descendants(tooltip).filter(child => typeof child.text === "string" && child.text !== "" && child.font !== undefined && child.iconSize === undefined && shown(child, tooltip)).map(child => child.text);
    }

    function between(all, from, to) {
        const start = all.indexOf(from) + 1;
        const end = to === null ? all.length : all.indexOf(to);
        verify(start > 0 && end >= start, JSON.stringify(all));
        return all.slice(start, end);
    }

    function test_restOfTodayAtMost5() {
        const rows = [Frames.row({
                id: "1:0",
                title: "Invented ended",
                start_at: at(9, 0),
                end_at: at(9, 30)
            }), Frames.row({
                id: "2:0",
                title: "Invented ticked",
                start_at: at(15, 0),
                end_at: at(15, 30),
                done_at: at(10, 0)
            }), Frames.row({
                id: "3:0",
                title: "Invented holiday",
                start_at: at(0, 0),
                end_at: new Date(2026, 11, 4).getTime(),
                all_day: true
            })];
        for (let index = 0; index < 6; index += 1)
            rows.push(Frames.row({
                id: (10 + index) + ":0",
                title: "Invented later " + index,
                start_at: at(16 + index, 0),
                end_at: at(16 + index, 30)
            }));
        feed("ok", {
            today: rows,
            today_more: 2
        });
        const tooltip = make();
        compare(between(lines(tooltip), "Today:", "Undated:"), ["All day Invented holiday", "16:00 Invented later 0", "17:00 Invented later 1", "18:00 Invented later 2", "19:00 Invented later 3", "... and 4 more"]);
        feed("ok", {});
        compare(between(lines(tooltip), "Today:", "Undated:"), ["Nothing more today"]);
    }

    function test_first5OpenUndatedAndAndNMore() {
        const first = [];
        for (let index = 0; index < 5; index += 1)
            first.push({
                id: (20 + index) + ":0",
                rev: 1,
                event: String(20 + index),
                title: "Invented item " + index
            });
        feed("ok", {
            undated_head: {
                open: 7,
                first: first
            }
        });
        const tooltip = make();
        compare(between(lines(tooltip), "Undated:", null), ["1. Invented item 0", "2. Invented item 1", "3. Invented item 2", "4. Invented item 3", "5. Invented item 4", "... and 2 more"]);
        feed("ok", {
            undated_head: {
                open: 2,
                first: first.slice(0, 2)
            }
        });
        compare(between(lines(tooltip), "Undated:", null), ["1. Invented item 0", "2. Invented item 1"]);
        feed("ok", {});
        compare(between(lines(tooltip), "Undated:", null), ["No undated items"]);
    }

    function test_statusLineWhenNotOk() {
        const tooltip = make();
        const quiet = lines(tooltip);
        feed("error", {}, {
            code: "write_failed",
            message: "disk full"
        });
        const line = "Calendar reported a problem: a change could not be saved: disk full. Showing what it last sent.";
        verify(lines(tooltip).indexOf(line) >= 0, JSON.stringify(lines(tooltip)));
        feed("ok", {});
        compare(lines(tooltip), quiet);
        Backend.up = false;
        verify(lines(tooltip).indexOf("Calendar is not running. Showing what it last sent.") >= 0, JSON.stringify(lines(tooltip)));
        Backend.up = true;
    }

    function test_noControlInTheTooltip() {
        feed("ok", {
            today: [Frames.row({
                    id: "1:0",
                    title: "Invented later",
                    start_at: at(16, 0),
                    end_at: at(17, 0),
                    reminder: true,
                    reminded: true
                })],
            undated_head: {
                open: 1,
                first: [
                    {
                        id: "2:0",
                        rev: 1,
                        event: "2",
                        title: "Invented item"
                    }
                ]
            }
        });
        const tooltip = make();
        verify(lines(tooltip).indexOf("16:00 Invented later") >= 0, JSON.stringify(lines(tooltip)));
        const controls = descendants(tooltip).filter(child => child.activeFocusOnTab || typeof child.clicked === "function" || typeof child.tapped === "function" || child.acceptedButtons !== undefined && child.acceptedButtons !== Qt.NoButton);
        compare(controls.map(String), []);
        compare(descendants(tooltip).filter(child => String(child).startsWith("StyledToolTip")).length, 0, "one tooltip, none inside it");
    }
}
