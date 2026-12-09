import QtQuick
import qs.themes.cyberpunk.shell.kit
import "../rail/rail.js" as Rail

// The battery in the access terminal's head (Lock board PWR cell): the base lock's glyph (a bolt while
// charging), a label with the time left or to full, and the level as a figure and a 14-cell meter, cyan
// while it charges. Low and not charging, as the base lock's error colour, the figure turns into a
// danger plate.
Row {
    id: root

    required property var look // lock.js battery(): text, icon, low
    required property var snapshot // the power.battery snapshot
    readonly property bool charging: snapshot?.state === "charging"
    readonly property real timeLeft: (charging ? snapshot?.time_to_full_s : snapshot?.time_to_empty_s) ?? 0
    readonly property bool timeKnown: snapshot?.state !== "fully_charged" && timeLeft > 0

    spacing: 10

    Glyph {
        objectName: "batteryGlyph"
        anchors.verticalCenter: parent.verticalCenter
        name: root.look?.icon ?? ""
        font.pixelSize: 20
        color: root.charging ? Neon.cy : Neon.ink2
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Lbl {
            objectName: "batteryLabel"
            tone: root.charging ? "cy" : "red"
            text: !root.timeKnown ? "PWR" : root.charging ? `PWR · ${Rail.span(root.timeLeft * 1000)} TO FULL` : `PWR · ${Rail.span(root.timeLeft * 1000)} LEFT`
        }

        Row {
            spacing: 8

            Fig {
                objectName: "batteryPercent"
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                hot: root.look?.low ?? false
                text: root.look?.text ?? ""
            }

            Seg {
                anchors.verticalCenter: parent.verticalCenter
                value: (root.snapshot?.percent ?? 0) / 100
                tone: root.charging ? "cy" : "red"
            }
        }
    }
}
