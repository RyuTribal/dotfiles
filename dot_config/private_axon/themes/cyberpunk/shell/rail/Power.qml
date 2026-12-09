import QtQuick
import qs.lib.axon
import qs.themes.cyberpunk.shell.kit
import qs.surfaces.bar as Base
import "rail.js" as Rail

// The battery (Main board PWR): its level as a big figure and a 14-cell meter, the time left or to full
// in the label, a bolt and a cyan meter while it charges. Low and not charging it turns into a danger
// plate; while not live it is dimmed. Hidden on a machine without a battery. Hovering shows its card.
Readout {
    id: root

    property var screen: null
    readonly property bool available: AxonScripts.axon.isAvailable(battery.status)
    readonly property bool charging: battery.data?.state === "charging"
    readonly property bool full: battery.data?.state === "fully_charged"
    readonly property real percent: battery.data?.percent ?? 0
    readonly property real rate: battery.data?.energy_rate_w ?? 0
    readonly property real timeLeft: (charging ? battery.data?.time_to_full_s : battery.data?.time_to_empty_s) ?? 0
    readonly property bool timeKnown: !full && timeLeft > 0 && rate > 0.01
    readonly property string time: Rail.span(timeLeft * 1000)

    visible: available
    danger: battery.data?.is_low === true && !charging
    stale: battery.hasData && !battery.live

    // The width with every cell whole, and the least it narrows to: the label's.
    readonly property real naturalWidth: Math.max(label.implicitWidth, figure.implicitWidth + 7 + (bolt.visible ? bolt.implicitWidth + 7 : 0) + seg.implicitWidth)
    readonly property real leastWidth: label.implicitWidth

    AxonTopic {
        id: battery
        name: "power.battery"
    }

    Lbl {
        id: label
        objectName: "powerLabel"
        onPlate: root.danger
        text: root.full ? "PWR · AC · FULL" : !root.timeKnown ? "PWR" : root.charging ? `PWR · ${root.time} TO FULL` : `PWR · ${root.time} LEFT`
    }

    Row {
        spacing: 7

        Fig {
            id: figure
            objectName: "powerPercent"
            anchors.verticalCenter: parent.verticalCenter
            big: true
            onPlate: root.danger
            live: root.hovered
            text: battery.hasData ? Math.round(root.percent) : "--"
        }

        Glyph {
            id: bolt
            objectName: "powerBolt"
            visible: root.charging
            anchors.verticalCenter: parent.verticalCenter
            name: "bolt"
            fill: 1
            font.pixelSize: 15
            color: Neon.cy
        }

        Seg {
            id: seg
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - x)
            value: root.percent / 100
            tone: root.charging || root.full ? "cy" : "red"
            onPlate: root.danger
        }
    }

    HoverCard {
        target: root
        screen: root.screen
        wanted: root.hovered
        hot: root.danger
        kicker: battery.data?.on_ac ? "PWR · BAT · AC" : "PWR · BAT"
        title: "Battery"

        CardRow {
            objectName: "powerTimeRow"
            visible: root.timeKnown
            key: root.charging ? "Time to full" : "Time to empty"
            value: root.time
        }

        CardRow {
            objectName: "powerRateRow"
            visible: root.full || root.rate !== 0
            key: root.full ? "Status" : root.charging ? "Charging" : "Discharging"
            value: root.full ? "Fully charged" : `${root.rate.toFixed(1)} W`
            words: root.full
            tone: root.full ? "cy" : "ink"
        }

        CardNote {
            visible: root.stale
            text: Base.BarScripts.bar.ageLine(battery.ageMs, Axon.now)
        }
    }
}
