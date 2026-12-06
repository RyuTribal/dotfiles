import qs.modules.topMenu.calendar
import QtQuick

Item {
    Keys.forwardTo: [calendarList]

    CalendarList {
        id: calendarList
        anchors.fill: parent
    }
}
