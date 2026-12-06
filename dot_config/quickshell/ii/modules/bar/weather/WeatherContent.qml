import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// The bar's hover popup (WeatherPopup.qml): header and 8-card metrics grid. The top menu's Weather tab
// lays the same Weather singleton out at its own size (WeatherTab.qml).
ColumnLayout {
    id: root
    spacing: 5

    // Header
    // Unbounded, as in the bar's popup, each line keeps its one line.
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
                color: Appearance.colors.colOnSurfaceVariant
            }

            StyledText {
                text: Weather.data.city
                font {
                    weight: Font.Medium
                    pixelSize: Appearance.font.pixelSize.normal
                }
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        StyledText {
            id: temp
            objectName: "temp"
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colOnSurfaceVariant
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
