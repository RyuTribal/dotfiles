import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.bar.weather
import qs.modules.calendar
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The top menu's Weather tab (layout.md "weather"): the reading in a tonal panel with the place and the
// daylight bar, the six conditions as tiles beside it, the credit under both. Nothing scrolls. While the
// data is not fresh one status line sits over the last values; while the weather is off or has not
// started, that line is all the tab shows. Coming into view, the reading and then the tiles fade and
// rise into place and the daylight bar fills to the hour; a value that changes fades in.
Item {
    id: root

    // Shown: the tab is the top menu's current page while the menu is open.
    property bool shown: SwipeView.isCurrentItem && GlobalStates.topMenuOpen
    property bool reducedMotion: Application.styleHints.accessibility.motionPreference === Qt.ReducedMotion
    // How much of the daylight bar's value is drawn: 1 at rest, from 0 while it fills.
    property real _fill: 1
    // The gap between one tile starting to rise and the next.
    readonly property int _stagger: 80
    readonly property bool off: !Weather.enabled && Weather.status !== "waiting"
    readonly property bool bodyShown: !off && !Weather.loading
    readonly property var daylight: Weather.daylight
    readonly property var tileValues: [`(${Weather.data.windDir}) ${Weather.data.wind}`, Weather.data.precip, Weather.data.humidity, Weather.data.uv, Weather.data.visib, Weather.data.press]

    signal entering

    onShownChanged: {
        if (!shown)
            return;
        entering();
        if (!reducedMotion)
            daylightFill.restart();
    }

    NumberAnimation {
        id: daylightFill
        objectName: "daylightFillMotion"
        target: root
        property: "_fill"
        from: 0
        to: 1
        duration: Appearance.animationCurves.expressiveSlowSpatialDuration
        easing.type: Appearance.animation.elementMoveEnter.type
        easing.bezierCurve: Appearance.animation.elementMoveEnter.bezierCurve
    }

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
                id: nowPanel
                objectName: "now"
                transform: nowIn.shift
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.horizontalStretchFactor: 5
                radius: Appearance.rounding.normal
                color: Appearance.colors.colPrimaryContainer

                Appear {
                    id: nowIn
                    objectName: "nowIn"
                    target: nowPanel
                    duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                    reduced: root.reducedMotion
                }
                Connections {
                    target: root
                    function onEntering() {
                        nowIn.play();
                    }
                }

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
                            id: city
                            Layout.maximumWidth: implicitWidth
                            Layout.fillWidth: true
                            onTextChanged: cityFade.play()
                            text: Weather.data.city
                            elide: Text.ElideRight
                            font.weight: Font.Medium
                            color: Appearance.colors.colOnPrimaryContainer

                            Appear {
                                id: cityFade
                                target: city
                                distance: 0
                                reduced: root.reducedMotion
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
                        // At the row's end, so the place's name never moves it.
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
                                id: relocateIcon
                                objectName: "relocateIcon"
                                text: "my_location"
                                iconSize: 19
                                horizontalAlignment: Text.AlignHCenter
                                Accessible.ignored: true
                            }

                            // The crosshair turns while the place is being found and stands still after.
                            NumberAnimation {
                                target: relocateIcon
                                property: "rotation"
                                from: 0
                                to: 360
                                duration: 1000
                                loops: Animation.Infinite
                                running: Weather.relocating && !root.reducedMotion
                                onRunningChanged: {
                                    if (!running)
                                        relocateIcon.rotation = 0;
                                }
                            }

                            StyledToolTip {
                                content: relocateButton.Accessible.name
                            }
                        }
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16

                        MaterialSymbol {
                            id: conditionIcon
                            onTextChanged: iconFade.play()
                            text: Weather.data.icon ?? "question_mark"
                            iconSize: Appearance.font.pixelSize.huge * 3
                            color: Appearance.colors.colOnPrimaryContainer
                            Accessible.ignored: true

                            Appear {
                                id: iconFade
                                target: conditionIcon
                                distance: 0
                                reduced: root.reducedMotion
                            }
                        }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            StyledText {
                                id: temp
                                objectName: "temp"
                                onTextChanged: tempFade.play()
                                Layout.fillWidth: true
                                text: Weather.data.temp
                                elide: Text.ElideRight
                                font.pixelSize: Appearance.font.pixelSize.huge * 3
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnPrimaryContainer

                                Appear {
                                    id: tempFade
                                    objectName: "tempFade"
                                    target: temp
                                    distance: 0
                                    reduced: root.reducedMotion
                                }
                            }
                            StyledText {
                                id: feelsLike
                                objectName: "feelsLike"
                                onTextChanged: feelsLikeFade.play()
                                Layout.fillWidth: true
                                text: Translation.tr("Feels like %1").arg(Weather.data.tempFeelsLike)
                                elide: Text.ElideRight
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colOnPrimaryContainer

                                Appear {
                                    id: feelsLikeFade
                                    target: feelsLike
                                    distance: 0
                                    reduced: root.reducedMotion
                                }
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
                            objectName: "daylightFill"
                            visible: root.daylight !== null
                            width: parent.width * (root.daylight?.at ?? 0) * root._fill
                            height: parent.height
                            radius: parent.radius
                            color: Appearance.colors.colPrimary
                        }
                        Rectangle {
                            visible: root.daylight !== null
                            x: parent.width * (root.daylight?.at ?? 0) * root._fill - width / 2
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
                        // The tiles stay while their values change, so a new value fades in on its tile.
                        model: [["air", Translation.tr("Wind")], ["rainy_light", Translation.tr("Precipitation")], ["humidity_low", Translation.tr("Humidity")], ["wb_sunny", Translation.tr("UV Index")], ["visibility", Translation.tr("Visibility")], ["readiness_score", Translation.tr("Pressure")]]
                        delegate: WeatherCard {
                            id: tile
                            required property var modelData
                            required property int index
                            transform: tileIn.shift
                            onValueChanged: valueFade.play()
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            large: true
                            symbol: modelData[0]
                            title: modelData[1]
                            value: String(root.tileValues[index])

                            Appear {
                                id: tileIn
                                objectName: "tileIn"
                                target: tile
                                delay: root._stagger * (tile.index + 1)
                                duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                                reduced: root.reducedMotion
                            }
                            Appear {
                                id: valueFade
                                objectName: "valueFade"
                                target: tile.valueItem
                                distance: 0
                                reduced: root.reducedMotion
                            }
                            Connections {
                                target: root
                                function onEntering() {
                                    tileIn.play();
                                }
                            }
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
