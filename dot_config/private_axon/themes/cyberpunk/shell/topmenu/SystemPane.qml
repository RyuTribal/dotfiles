pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.axon
import qs.surfaces.top_menu as Base
import qs.themes.cyberpunk.shell.kit

// The Stats tab's right half (Stats board SYSTEM): RAM, CPU and the temperature from the resources
// topic as segmented meters, each with its warning share hatched and ticked: the bar's thresholds, 80 °C
// for the temperature, which has no setting. Past it the figure sits on a danger plate and the lit cells
// beyond the tick turn the hot red (the board's OVER THRESHOLD state). Then a bar per mounted disk. Dimmed
// while the topic is not live. It is drawn on the base SystemPanelState.
Base.SystemPanelState {
    id: root

    component Reading: ColumnLayout {
        id: gauge

        required property string name
        required property string warnText
        property string tone: "red"
        property string detail: ""
        required property string valueText
        required property real value // 0 to 1
        required property real warnShare // 0 to 1
        required property bool over

        Layout.fillWidth: true
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Lbl {
                text: gauge.name
                tone: gauge.tone
            }
            Lbl {
                Layout.fillWidth: true
                text: "· " + gauge.warnText
                tone: "ink"
            }
            Line {
                visible: gauge.detail !== ""
                text: gauge.detail
                font.family: Type.mono
                font.pixelSize: 11
                color: Neon.ink3
            }
            Fig {
                objectName: "gaugeValue"
                size: 20
                hot: gauge.over
                text: gauge.valueText
            }
        }
        Sgm {
            objectName: "gaugeMeter"
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            cell: 5
            pitch: 7
            tone: gauge.tone
            value: gauge.value
            warn: gauge.warnShare
            Accessible.role: Accessible.Indicator
            Accessible.name: `${gauge.name} ${gauge.valueText}, ${gauge.warnText.toLowerCase()}`
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: column.height
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        opacity: root.stale ? 0.6 : 1

        ColumnLayout {
            id: column
            width: flick.width
            spacing: 0

            Lbl {
                Layout.bottomMargin: 14
                text: "System"
            }

            Reading {
                objectName: "memoryGauge"
                name: "RAM"
                tone: "cy"
                warnText: `Warn ${root.memoryWarn}%`
                detail: root.memoryDetail
                valueText: root.memoryText
                value: root.memory / 100
                warnShare: root.memoryWarn / 100
                over: root.memoryOver
            }
            Reading {
                objectName: "cpuGauge"
                Layout.topMargin: 16
                name: "CPU"
                warnText: `Warn ${root.cpuWarn}%`
                valueText: root.cpuText
                value: root.cpu / 100
                warnShare: root.cpuWarn / 100
                over: root.cpuOver
            }
            Reading {
                objectName: "temperatureGauge"
                Layout.topMargin: 16
                name: root.temperatureHeading
                warnText: `Warn ${root.temperatureWarn}°`
                detail: root.temperatureSource.toUpperCase()
                valueText: root.temperatureText
                value: root.hasTemperature ? root.temperatureShare(root.temperature) : 0
                warnShare: root.temperatureShare(root.temperatureWarn)
                over: root.temperatureOver
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Layout.bottomMargin: 12
                implicitHeight: 1
                color: Neon.line2
            }

            Lbl {
                text: "Disk"
                tone: "ink"
            }

            Repeater {
                model: RowModel {
                    rows: root.mounts
                }

                ColumnLayout {
                    id: mount
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.topMargin: 9
                    spacing: 7

                    RowLayout {
                        Layout.fillWidth: true

                        Line {
                            Layout.fillWidth: true
                            text: mount.modelData.target
                            textFormat: Text.PlainText
                            font.family: Type.mono
                            font.pixelSize: 15
                            color: Neon.ink
                            elide: Text.ElideRight
                        }
                        Words {
                            objectName: "diskUse"
                            text: root.mountText(mount.modelData)
                        }
                    }
                    Meter {
                        Layout.fillWidth: true
                        value: mount.modelData.used_pct / 100
                    }
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 10
            }
        }
    }
}
