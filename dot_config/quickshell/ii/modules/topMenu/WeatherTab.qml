import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bar.weather
import qs.modules.calendar
import QtQuick
import QtQuick.Layouts

// The top menu's Weather tab (layout.md "weather"): the reading in a tonal panel with the place and the
// daylight bar, the six conditions as tiles beside it, the credit under both. Nothing scrolls. While the
// data is not fresh one status line sits over the last values; while the weather is off or has not
// started, that line is all the tab shows.
Item {
    id: root

    readonly property bool off: !Weather.enabled && Weather.status !== "waiting"
    readonly property bool bodyShown: !off && !Weather.loading
    readonly property var daylight: Weather.daylight

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            objectName: "loading"
            Layout.fillWidth: true
            visible: Weather.loading
            spacing: 8
            StyledIndeterminateProgressBar {
                Layout.preferredWidth: 48
            }
            StyledText {
                Layout.fillWidth: true
                text: Weather.statusLine
                color: Appearance.colors.colSubtext
                Accessible.role: Accessible.StaticText
                Accessible.name: text
            }
        }

        StatusLine {
            objectName: "statusLine"
            Layout.fillWidth: true
            text: root.off ? Translation.tr("Weather is off. Turn it on in the axon settings.") : Weather.loading ? "" : Weather.statusLine
            kind: root.off ? "info" : Weather.statusKind
        }

        StatusLine {
            objectName: "relocateError"
            Layout.fillWidth: true
            text: root.bodyShown ? Weather.relocateError : ""
            kind: "error"
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.bodyShown
            spacing: 20

            Rectangle {
                objectName: "now"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.horizontalStretchFactor: 5
                radius: Appearance.rounding.normal
                color: Appearance.colors.colPrimaryContainer

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        MaterialSymbol {
                            text: "location_on"
                            iconSize: Appearance.font.pixelSize.larger
                            color: Appearance.colors.colOnPrimaryContainer
                            Accessible.ignored: true
                        }
                        StyledText {
                            Layout.maximumWidth: implicitWidth
                            Layout.fillWidth: true
                            text: Weather.data.city
                            elide: Text.ElideRight
                            font.weight: Font.Medium
                            color: Appearance.colors.colOnPrimaryContainer
                        }
                        RippleButton {
                            id: relocateButton
                            objectName: "relocateButton"
                            visible: Weather.canRelocate
                            enabled: !Weather.relocating
                            implicitWidth: 35
                            implicitHeight: 35
                            buttonRadius: Appearance.rounding.full
                            colBackground: Appearance.colors.colLayer2
                            Accessible.name: Translation.tr("Find my location again")
                            onClicked: Weather.relocate()
                            contentItem: MaterialSymbol {
                                text: "my_location"
                                iconSize: 19
                                horizontalAlignment: Text.AlignHCenter
                                Accessible.ignored: true
                            }

                            StyledToolTip {
                                content: relocateButton.Accessible.name
                            }
                        }
                        StyledText {
                            objectName: "relocating"
                            Layout.fillWidth: true
                            visible: Weather.relocating
                            text: Translation.tr("Finding your location…")
                            elide: Text.ElideRight
                            color: Appearance.colors.colOnPrimaryContainer
                        }
                        Item {
                            Layout.fillWidth: true
                            visible: !Weather.relocating
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16

                        MaterialSymbol {
                            text: Weather.data.icon ?? "question_mark"
                            iconSize: Appearance.font.pixelSize.huge * 3
                            color: Appearance.colors.colOnPrimaryContainer
                            Accessible.ignored: true
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                objectName: "temp"
                                Layout.fillWidth: true
                                text: Weather.data.temp
                                elide: Text.ElideRight
                                font.pixelSize: Appearance.font.pixelSize.huge * 3
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnPrimaryContainer
                            }
                            StyledText {
                                objectName: "feelsLike"
                                Layout.fillWidth: true
                                text: Translation.tr("Feels like %1").arg(Weather.data.tempFeelsLike)
                                elide: Text.ElideRight
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colOnPrimaryContainer
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    StyledText {
                        text: Translation.tr("Daylight")
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnPrimaryContainer
                        Accessible.role: Accessible.Heading
                    }
                    Rectangle {
                        objectName: "daylightTrack"
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Appearance.colors.colSecondaryContainer
                        Accessible.role: Accessible.Indicator
                        Accessible.name: root.daylight === null ? Translation.tr("No daylight times") : root.daylight.text

                        Rectangle {
                            visible: root.daylight !== null
                            width: parent.width * (root.daylight?.at ?? 0)
                            height: parent.height
                            radius: parent.radius
                            color: Appearance.colors.colPrimary
                        }
                        Rectangle {
                            visible: root.daylight !== null
                            x: parent.width * (root.daylight?.at ?? 0) - width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 10
                            height: 10
                            radius: 5
                            color: Appearance.colors.colPrimary
                        }
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        StyledText {
                            text: Translation.tr("Sunrise %1").arg(Weather.data.sunrise)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnPrimaryContainer
                        }
                        StyledText {
                            objectName: "daylightText"
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: root.daylight?.text ?? ""
                            wrapMode: Text.Wrap
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            font.weight: Font.Medium
                            color: Appearance.colors.colOnPrimaryContainer
                        }
                        StyledText {
                            text: Translation.tr("Sunset %1").arg(Weather.data.sunset)
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnPrimaryContainer
                        }
                    }
                }
            }

            ColumnLayout {
                objectName: "conditions"
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.horizontalStretchFactor: 6
                spacing: 8

                StyledText {
                    text: Translation.tr("Conditions")
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    font.weight: Font.Medium
                    color: Appearance.colors.colSubtext
                    Accessible.role: Accessible.Heading
                }
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8
                    uniformCellWidths: true
                    uniformCellHeights: true

                    Repeater {
                        model: [["air", Translation.tr("Wind"), `(${Weather.data.windDir}) ${Weather.data.wind}`], ["rainy_light", Translation.tr("Precipitation"), Weather.data.precip], ["humidity_low", Translation.tr("Humidity"), Weather.data.humidity], ["wb_sunny", Translation.tr("UV Index"), Weather.data.uv], ["visibility", Translation.tr("Visibility"), Weather.data.visib], ["readiness_score", Translation.tr("Pressure"), Weather.data.press]]
                        delegate: WeatherCard {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            large: true
                            symbol: modelData[0]
                            title: modelData[1]
                            value: String(modelData[2])
                        }
                    }
                }
            }
        }

        StyledText {
            objectName: "attribution"
            Layout.fillWidth: true
            visible: root.bodyShown
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.font.pixelSize.smaller
            color: Appearance.colors.colSubtext
            // Open-Meteo's licence (CC BY 4.0) and Nominatim's policy ask for this credit.
            text: Weather.placeFromOpenStreetMap ? Translation.tr("Weather data by Open-Meteo.com · © OpenStreetMap contributors") : Translation.tr("Weather data by Open-Meteo.com")
        }

        Item {
            Layout.fillHeight: true
            visible: !root.bodyShown
        }
    }
}
