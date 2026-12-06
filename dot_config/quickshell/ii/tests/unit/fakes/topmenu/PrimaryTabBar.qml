import QtQuick
import QtQuick.Layouts

// Stands in for modules/common/widgets/PrimaryTabBar.qml in tst_top_menu.qml and tst_calendar_tab.qml: it
// keeps the strip's buttons as TopMenuContent.qml gives them, which is what the strip shows.
ColumnLayout {
    required property var tabButtonList
    required property var externalTrackedTab
    property bool enableIndicatorAnimation: false
}
