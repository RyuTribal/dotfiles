import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets

import QtQuick
import QtQuick.Layouts
import qs.modules.bar

StyledPopup {
    id: root

    WeatherContent {
        id: weatherContent
        anchors.centerIn: parent
        textColor: Appearance.colors.colOnSurfaceVariant
    }
}
