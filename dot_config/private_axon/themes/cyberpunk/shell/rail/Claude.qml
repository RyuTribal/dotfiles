import QtQuick
import qs.lib.axon
import qs.lib.shell
import qs.themes.cyberpunk.shell.kit
import qs.lib.domain
import "rail.js" as Rail

// Claude Code's 5-hour plan window (Main board CLAUDE): the share used as a figure and a meter, the time
// to its reset in the label. Not live it says STALE and is dimmed; from 90 % it turns into a danger plate.
// Hovering shows both windows, the status and the age, and asks axon for a probe when the newest reading
// is over a minute old; a click opens the top menu's Stats tab.
Readout {
    id: root

    property var screen: null
    readonly property var fiveHour: DomainScripts.claude.windowView(claude.data?.windows.five_hour ?? null, Axon.now)
    readonly property var weekly: DomainScripts.claude.windowView(claude.data?.windows.seven_day ?? null, Axon.now)
    readonly property bool valid: fiveHour.pct >= 0 && !fiveHour.unknown
    readonly property real used: valid ? Math.max(0, Math.min(100, fiveHour.pct)) : 0
    readonly property string percent: valid ? `${Math.round(used)}%` : "--"
    readonly property string statusLine: DomainScripts.claude.statusLine(claude.status, claude.errorCode, claude.errorMessage, claude.hasData, claude.hasData ? claude.knownAt : null, DomainScripts.claude.zoneTime)
    readonly property bool resetKnown: valid && fiveHour.resetsAt > Axon.now

    stale: claude.hasData && !claude.live
    danger: valid && used >= Rail.hotClaude && !stale
    onClicked: Popups.open("top_menu", {
        tab: "stats"
    })

    AxonTopic {
        id: claude
        name: "claude"
    }

    // The width with the meter whole, and the least it narrows to: the label's, or the figure and a
    // 40 px meter.
    readonly property real naturalWidth: Math.max(label.implicitWidth, figure.implicitWidth + 7 + 96)
    readonly property real leastWidth: Math.max(label.implicitWidth, figure.implicitWidth + 7 + 40)

    Lbl {
        id: label
        objectName: "claudeLabel"
        onPlate: root.danger
        text: root.stale ? "CLAUDE · 5H · STALE" : root.resetKnown ? `CLAUDE · 5H · RST ${Rail.span(root.fiveHour.resetsAt - Axon.now)}` : "CLAUDE · 5H"
    }

    Row {
        spacing: 7

        Fig {
            id: figure
            objectName: "claudeValue"
            anchors.verticalCenter: parent.verticalCenter
            onPlate: root.danger
            live: root.hovered && !root.danger
            text: root.percent
        }

        Meter {
            objectName: "claudeMeter"
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(96, root.width - x)
            value: root.used / 100
            onPlate: root.danger
        }
    }

    HoverCard {
        target: root
        screen: root.screen
        wanted: root.hovered
        hot: root.danger
        kicker: "LINK · CLAUDE CODE"
        title: "Claude"
        hint: "Open stats"
        onOpenChanged: {
            if (open)
                Axon.call("claude.refresh", {
                    if_older_than_ms: 60000
                });
        }

        CardNote {
            objectName: "claudeStatus"
            visible: text !== ""
            text: root.statusLine
        }

        CardRow {
            visible: claude.hasData
            key: "5h window"
            value: root.percent
            tone: root.danger ? "hi" : "ink"
        }

        CardRow {
            visible: claude.hasData && root.fiveHour.resetsAt >= 0
            key: root.fiveHour.unknown ? "Reset at" : "Resets in"
            value: root.fiveHour.unknown ? DomainScripts.claude.zoneTime(root.fiveHour.resetsAt) : Rail.span(root.fiveHour.resetsAt - Axon.now)
        }

        CardRow {
            visible: claude.hasData && (root.weekly.pct >= 0 || root.weekly.unknown)
            key: "Weekly"
            value: root.weekly.unknown ? "--" : `${Math.round(root.weekly.pct)}%`
        }

        CardNote {
            objectName: "claudeAge"
            visible: text !== ""
            text: DomainScripts.claude.ageLine(claude.ageMs, Axon.now)
        }
    }
}
