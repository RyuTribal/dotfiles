pragma ComponentBehavior: Bound

import QtQuick
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import qs.surfaces.bar as Base
import "rail.js" as Rail

// CPU load, CPU temperature and the / disk (Main board CPU · TMP · DSK): one label over three figures
// 12 px apart, each figure its own readout with its own card. CPU load from bar.resources.cpuWarningThreshold and a
// temperature from 80 °C stand on a danger plate. A click on any opens the top menu's Stats tab.
Item {
    id: root

    property var screen: null
    readonly property var cpu: usage.data?.cpu ?? null
    readonly property var rootMount: usage.data?.mounts.find(mount => mount.target === "/") ?? null
    readonly property bool cpuHigh: (cpu?.usage_pct ?? 0) >= Config.options.bar.resources.cpuWarningThreshold
    readonly property string sensor: cpu?.temp_sensor ?? "none"
    readonly property bool hasTemperature: sensor !== "none" && typeof cpu?.temp_c === "number"
    readonly property bool hotTemperature: hasTemperature && cpu.temp_c >= Rail.hotTemperature
    readonly property bool stale: usage.hasData && !usage.live

    implicitWidth: stack.implicitWidth
    implicitHeight: stack.implicitHeight

    AxonTopic {
        id: usage
        name: "resources"
    }

    component Stat: Readout {
        id: stat

        required property string value
        property bool alarm: false // the figure stands on a danger plate

        stale: root.stale
        onClicked: Popups.open("top_menu", {
            tab: "stats"
        })

        Fig {
            objectName: "statFigure"
            text: stat.value
            hot: stat.alarm
            live: stat.hovered && !stat.alarm
        }
    }

    Column {
        id: stack
        spacing: 5

        Lbl {
            objectName: "loadLabel"
            opacity: root.stale ? 0.5 : 1
            text: "CPU · TMP · DSK"
        }

        Row {
            spacing: 12

            Stat {
                id: load
                objectName: "cpuStat"
                value: root.cpu ? `${Math.round(root.cpu.usage_pct)}%` : "--"
                alarm: root.cpuHigh
            }

            Stat {
                id: temperature
                objectName: "temperatureStat"
                value: root.hasTemperature ? `${Math.round(root.cpu.temp_c)}°` : "--"
                alarm: root.hotTemperature
            }

            Stat {
                id: disk
                objectName: "diskStat"
                value: root.rootMount ? `${root.rootMount.used_pct}%` : "--"
            }
        }
    }

    HoverCard {
        target: load
        screen: root.screen
        wanted: load.hovered
        hot: root.cpuHigh
        kicker: "SYS · LOAD"
        title: "CPU"
        hint: "Open stats"

        CardRow {
            key: "Load"
            value: root.cpu ? `${Math.round(root.cpu.usage_pct)}%` : "--"
            tone: root.cpuHigh ? "hi" : "ink"
        }

        CardNote {
            visible: root.stale
            text: Base.BarScripts.bar.ageLine(usage.ageMs, Axon.now)
        }
    }

    HoverCard {
        target: temperature
        screen: root.screen
        wanted: temperature.hovered
        hot: root.hotTemperature
        kicker: "SYS · THERMAL"
        title: DomainScripts.resources.temperatureHeading(root.sensor)
        hint: "Open stats"

        CardRow {
            key: "Now"
            value: root.hasTemperature ? `${root.cpu.temp_c.toFixed(0)}°C` : "--"
            tone: root.hotTemperature ? "hi" : "ink"
        }

        CardRow {
            key: "Sensor"
            value: root.hasTemperature ? DomainScripts.resources.temperatureSource(root.sensor) : "none"
            words: true
        }

        CardNote {
            visible: root.stale
            text: Base.BarScripts.bar.ageLine(usage.ageMs, Axon.now)
        }
    }

    HoverCard {
        target: disk
        screen: root.screen
        wanted: disk.hovered
        kicker: "SYS · STORAGE"
        title: "Disk /"
        hint: "Open stats"

        CardRow {
            key: "Used"
            value: root.rootMount ? `${root.rootMount.used_pct}%` : "–"
        }

        CardRow {
            key: "Free"
            value: root.rootMount ? DomainScripts.resources.freeSpace(root.rootMount.avail_bytes) : "–"
        }

        CardNote {
            visible: root.stale
            text: Base.BarScripts.bar.ageLine(usage.ageMs, Axon.now)
        }
    }
}
