import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.topMenu.calendar
import QtQuick
import QtQuick.Layouts

// Shared header + 8-card metrics grid, used by both WeatherPopup.qml (the
// bar's hover popup) and CalendarTab.qml (the top menu's weather pane).
// Extracted so the two stop duplicating the same layout with only the text
// color differing between them.
ColumnLayout {
    id: root
    spacing: 5

    // colOnSurfaceVariant for the popup, colOnLayer1 for the top menu tab.
    property color textColor: Appearance.colors.colOnSurfaceVariant
    // The bar's hover popup closes as the pointer leaves the bar, so only the calendar pane sets this.
    property bool relocatable: false

    // Header
    // Its lines wrap at the width it is given (the calendar pane's); unbounded, as in the bar's popup,
    // each keeps its one line.
    ColumnLayout {
        id: header
        Layout.fillWidth: true
        spacing: 2

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 6

            MaterialSymbol {
                fill: 0
                font.weight: Font.Medium
                text: "location_on"
                iconSize: Appearance.font.pixelSize.large
                color: root.textColor
            }

            StyledText {
                text: Weather.data.city
                font {
                    weight: Font.Medium
                    pixelSize: Appearance.font.pixelSize.normal
                }
                color: root.textColor
            }

            CalendarHeaderButton {
                objectName: "relocateButton" // the tests find the items by these names
                forceCircle: true
                visible: root.relocatable && Weather.canRelocate
                enabled: !Weather.relocating
                tooltipText: Translation.tr("Find my location again")
                onClicked: Weather.relocate()
                contentItem: MaterialSymbol {
                    text: "my_location"
                    iconSize: Appearance.font.pixelSize.larger
                    horizontalAlignment: Text.AlignHCenter
                    color: root.textColor
                }
            }
        }
        StyledText {
            id: temp
            objectName: "temp"
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: root.textColor
            text: Weather.data.temp + " • " + Translation.tr("Feels like %1").arg(Weather.data.tempFeelsLike)
        }
        StyledText {
            objectName: "statusLine"
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            visible: text !== ""
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            text: Weather.statusLine
        }
        StyledText {
            objectName: "relocateError"
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            visible: text !== ""
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colError
            text: Weather.relocateError
        }
    }

    // Metrics grid
    GridLayout {
        id: gridLayout
        Layout.alignment: Qt.AlignHCenter
        columns: 2
        rowSpacing: 5
        columnSpacing: 5
        uniformCellWidths: true

        WeatherCard {
            title: Translation.tr("UV Index")
            symbol: "wb_sunny"
            value: Weather.data.uv
        }
        WeatherCard {
            title: Translation.tr("Wind")
            symbol: "air"
            value: `(${Weather.data.windDir}) ${Weather.data.wind}`
        }
        WeatherCard {
            title: Translation.tr("Precipitation")
            symbol: "rainy_light"
            value: Weather.data.precip
        }
        WeatherCard {
            title: Translation.tr("Humidity")
            symbol: "humidity_low"
            value: Weather.data.humidity
        }
        WeatherCard {
            title: Translation.tr("Visibility")
            symbol: "visibility"
            value: Weather.data.visib
        }
        WeatherCard {
            title: Translation.tr("Pressure")
            symbol: "readiness_score"
            value: Weather.data.press
        }
        WeatherCard {
            title: Translation.tr("Sunrise")
            symbol: "wb_twilight"
            value: Weather.data.sunrise
        }
        WeatherCard {
            title: Translation.tr("Sunset")
            symbol: "bedtime"
            value: Weather.data.sunset
        }
    }

    // Open-Meteo's licence (CC BY 4.0) and Nominatim's policy ask for this credit.
    StyledText {
        objectName: "attribution"
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.font.pixelSize.smallest
        color: Appearance.colors.colSubtext
        text: Weather.placeFromOpenStreetMap ? Translation.tr("Weather data by Open-Meteo.com · © OpenStreetMap contributors") : Translation.tr("Weather data by Open-Meteo.com")
    }
}
