import QtQuick
import qs.lib.axon
import qs.lib.config
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.bar as Base
import "rail.js" as Rail

// RAM (Main board MEM): the used amount in the label and a 10-cell cyan meter of the used share. At
// bar.resources.memoryWarningThreshold it turns into a danger plate. Hovering shows RAM and swap; a
// click opens the top menu's Stats tab.
Readout {
    id: root

    property var screen: null
    readonly property var memory: usage.data?.memory ?? null
    readonly property var swap: usage.data?.swap ?? null
    readonly property bool memoryHigh: (memory?.used_pct ?? 0) >= Config.options.bar.resources.memoryWarningThreshold
    readonly property bool swapHigh: (swap?.used_pct ?? 0) >= Config.options.bar.resources.swapWarningThreshold

    danger: memoryHigh
    stale: usage.hasData && !usage.live
    onClicked: Popups.open("top_menu", {
        tab: "stats"
    })

    AxonTopic {
        id: usage
        name: "resources"
    }

    // The width with every cell whole, and the least it narrows to: the label's.
    readonly property real naturalWidth: Math.max(label.implicitWidth, cells.implicitWidth)
    readonly property real leastWidth: label.implicitWidth

    Lbl {
        id: label
        objectName: "memoryLabel"
        tone: "cy"
        onPlate: root.danger
        text: root.memory ? `MEM · ${Rail.gib(root.memory.used_bytes)}` : "MEM · --"
    }

    Cells {
        id: cells
        objectName: "memoryCells"
        width: Math.min(implicitWidth, root.width)
        value: (root.memory?.used_pct ?? 0) / 100
        onPlate: root.danger
    }

    HoverCard {
        target: root
        screen: root.screen
        wanted: root.hovered
        hot: root.danger
        kicker: "SYS · MEMORY"
        title: "RAM"
        hint: "Open stats"

        CardRow {
            key: "Used"
            value: root.memory ? Base.BarScripts.bar.gigabytes(root.memory.used_bytes) : "--"
        }

        CardRow {
            key: "Total"
            value: root.memory ? Base.BarScripts.bar.gigabytes(root.memory.total_bytes) : "--"
        }

        CardRow {
            key: "Usage"
            value: root.memory ? `${Math.round(root.memory.used_pct)}%` : "--"
            tone: root.memoryHigh ? "hi" : "ink"
        }

        CardSection {
            visible: (root.swap?.total_bytes ?? 0) > 0
            label: "Swap"
            tone: "cy"
        }

        CardRow {
            visible: (root.swap?.total_bytes ?? 0) > 0
            key: "Used"
            value: root.swap ? Base.BarScripts.bar.gigabytes(root.swap.used_bytes) : "--"
            tone: root.swapHigh ? "hi" : "ink"
        }

        CardRow {
            visible: (root.swap?.total_bytes ?? 0) > 0
            key: "Total"
            value: root.swap ? Base.BarScripts.bar.gigabytes(root.swap.total_bytes) : "--"
        }

        CardNote {
            visible: root.stale
            text: Base.BarScripts.bar.ageLine(usage.ageMs, Axon.now)
        }
    }
}
