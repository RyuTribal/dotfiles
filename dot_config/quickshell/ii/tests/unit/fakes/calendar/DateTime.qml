pragma Singleton

import QtQuick

// Stands in for services/DateTime.qml in calendar_root (tst_clock_tooltip.qml): the clock and uptime
// ClockWidgetTooltip shows beside the calendar, fixed values with no topic behind them.
QtObject {
    readonly property QtObject clock: QtObject {
        readonly property date date: new Date(2026, 11, 3, 14, 20)
    }
    readonly property string time: "14:20"
    readonly property string uptime: "1d, 5m"
}
