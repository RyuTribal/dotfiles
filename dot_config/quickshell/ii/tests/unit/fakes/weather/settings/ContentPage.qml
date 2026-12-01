import QtQuick
import QtQuick.Layouts

// Stands in for modules/common/widgets/ContentPage.qml, a flickable column, in
// tst_weather_views.qml, which loads BarConfig.qml for its weather switch. The same goes for the
// other files here: the page's layout, without the shell's styling.
ColumnLayout {
    property bool forceWidth: false
}
