pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import qs.surfaces.bar as Base

// The weather (Main board WX): its glyph and temperature, dimmed while not live; hidden while the
// engine is off or absent. Hovering shows the place, the temperature and what it feels like, and the
// readings in tiles; a click opens the top menu's Weather tab.
Readout {
    id: root

    property var screen: null
    readonly property bool shown: DomainScripts.weather.isShown(weather.status, weather.errorCode)
    readonly property var reading: DomainScripts.weather.dataOf(weather.data, Config.options.time.format)

    visible: shown
    stale: weather.hasData && !weather.live
    onClicked: Popups.open("top_menu", {
        tab: "weather"
    })

    AxonTopic {
        id: weather
        name: "weather"
    }

    Lbl {
        text: "WX"
    }

    Row {
        spacing: 7

        Glyph {
            objectName: "weatherGlyph"
            anchors.verticalCenter: parent.verticalCenter
            name: root.reading.icon ?? "cloud"
            font.pixelSize: 15
        }

        Fig {
            objectName: "weatherTemp"
            anchors.verticalCenter: parent.verticalCenter
            live: root.hovered
            text: root.reading.temp === "--" ? "--" : root.reading.temp.replace(/[CF]$/, "")
        }
    }

    component Tile: CutFrame {
        id: tile

        required property string glyph
        required property string label
        required property string value

        Layout.fillWidth: true
        implicitWidth: tileRow.implicitWidth + 16
        implicitHeight: 38
        cut: 6
        cutTopRight: false
        cutBottomRight: true
        fill: Theme.faded(Neon.void1, 0.7)
        border: Neon.line2

        Row {
            id: tileRow
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                name: tile.glyph
                font.pixelSize: 16
                color: Neon.redMid
            }

            Column {
                spacing: 5

                Lbl {
                    text: tile.label
                    font.letterSpacing: Type.tracking(0.14, 9)
                }

                Line {
                    text: tile.value
                    font.family: Type.mono
                    font.pixelSize: 13
                    color: Neon.ink
                }
            }
        }
    }

    HoverCard {
        target: root
        screen: root.screen
        wanted: root.hovered
        kicker: "WX · CURRENT"
        title: root.reading.city
        titleGlyph: "location_on"
        hint: "Open weather"

        RowLayout {
            spacing: 8

            Fig {
                big: true
                text: root.reading.temp
            }

            Words {
                text: `Feels like ${root.reading.tempFeelsLike}`
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.topMargin: 3
            columns: 2
            rowSpacing: 5
            columnSpacing: 5

            Tile {
                glyph: "wb_sunny"
                label: "UV index"
                value: `${root.reading.uv}`
            }
            Tile {
                glyph: "air"
                label: "Wind"
                value: root.reading.windDir === "--" ? "--" : `${root.reading.windDir} ${root.reading.wind}`
            }
            Tile {
                glyph: "rainy"
                label: "Precipitation"
                value: root.reading.precip
            }
            Tile {
                glyph: "humidity_percentage"
                label: "Humidity"
                value: root.reading.humidity
            }
            Tile {
                glyph: "visibility"
                label: "Visibility"
                value: root.reading.visib
            }
            Tile {
                glyph: "compress"
                label: "Pressure"
                value: root.reading.press
            }
            Tile {
                glyph: "wb_twilight"
                label: "Sunrise"
                value: root.reading.sunrise
            }
            Tile {
                glyph: "bedtime"
                label: "Sunset"
                value: root.reading.sunset
            }
        }

        CardNote {
            visible: root.stale
            text: Base.BarScripts.bar.ageLine(weather.ageMs, Axon.now)
        }
    }
}
