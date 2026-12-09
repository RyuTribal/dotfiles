pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.theme
import qs.surfaces.top_menu as Base
import qs.themes.cyberpunk.shell.kit

// The Stats tab's left half (Stats board CLAUDE CODE), drawn on the base ClaudePanelState: LIVE while the claude topic is, the topic's
// status and the numbers' age, then Claude Code's 5-hour and weekly windows as segmented meters with
// their reset times, dimmed while the topic is not live (the board's STALE state); under a rule, today's
// tokens and cost and the last session, the 30-day trend with today in the hot red, and the top projects,
// from claude.stats, which is subscribed only while the tab shows. Showing the tab asks the engine for a
// fresh probe unless its newest reading is under a minute old. The pane has a fixed size and clips: the
// project list shows the whole rows that fit.
Base.ClaudePanelState {
    id: root

    spacing: 0
    clip: true

    RowLayout {
        Layout.fillWidth: true
        Layout.bottomMargin: 12

        Lbl {
            Layout.fillWidth: true
            text: "Claude code"
        }
        Lbl {
            objectName: "liveWord"
            text: root.live ? "Live" : root.usageKnown ? "Stale" : "No data"
            tone: root.live ? "cy" : "ink"
        }
    }

    // The topic's status, then how old the numbers are, two lines at most.
    Text {
        objectName: "claudeStatus"
        Layout.fillWidth: true
        Layout.bottomMargin: 10
        visible: text !== ""
        text: [root.statusText, root.age].filter(part => part !== "").join(" · ")
        textFormat: Text.PlainText
        font.family: Type.ui
        font.weight: Font.DemiBold
        font.pixelSize: 12
        color: Neon.ink2
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 22
        uniformCellWidths: true

        Repeater {
            model: root.windows

            ColumnLayout {
                id: section
                required property var modelData

                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                visible: modelData.always || modelData.window !== null
                spacing: 8
                opacity: root.liveOpacity

                RowLayout {
                    Layout.fillWidth: true

                    Lbl {
                        Layout.fillWidth: true
                        text: section.modelData.name
                        tone: "ink"
                    }
                    Fig {
                        objectName: "windowPct"
                        size: 20
                        text: section.modelData.view.pct >= 0 ? `${Math.round(section.modelData.view.pct)}%` : "--"
                    }
                }
                // No meter while the percentage is not known, never an empty one.
                Sgm {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 10
                    visible: section.modelData.view.pct >= 0
                    value: section.modelData.view.pct / 100
                }
                Text {
                    objectName: "windowReset"
                    Layout.fillWidth: true
                    text: root.gaugeLabel(section.modelData.window)
                    textFormat: Text.PlainText
                    font.family: Type.mono
                    font.pixelSize: 12
                    font.letterSpacing: Type.tracking(0.04, 12)
                    font.capitalization: Font.AllUppercase
                    lineHeight: 1.15
                    color: Neon.ink2
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.topMargin: 12
        Layout.bottomMargin: 12
        implicitHeight: 1
        color: Neon.line2
    }

    StatusRow {
        objectName: "statsStatus"
        Layout.fillWidth: true
        Layout.bottomMargin: visible ? 10 : 0
        text: root.statsStatus
        kind: root.statsFailed ? "error" : "info"
    }

    GridLayout {
        id: statsBlock
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: 0
        Layout.minimumHeight: 0
        columns: 2
        columnSpacing: 22
        uniformCellWidths: true

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            visible: root.statsKnown || root.sessionLabel !== ""
            spacing: 0

            Lbl {
                text: "Today"
                tone: "ink"
            }
            RowLayout {
                Layout.topMargin: 10
                visible: root.statsKnown
                spacing: 7

                Fig {
                    objectName: "todayTokens"
                    size: 28
                    text: root.formatTokens(root.todayTokens)
                }
                Lbl {
                    Layout.alignment: Qt.AlignBottom
                    text: "Tokens"
                    tone: "ink"
                }
            }
            RowLayout {
                Layout.topMargin: 8
                visible: root.statsKnown
                spacing: 7

                Fig {
                    objectName: "todayCost"
                    color: Neon.ink2
                    text: root.todayCost
                }
                Lbl {
                    text: "API-equivalent"
                    tone: "ink"
                }
            }
            Line {
                objectName: "sessionLine"
                Layout.fillWidth: true
                Layout.topMargin: 9
                visible: root.sessionLabel !== ""
                opacity: root.liveOpacity
                text: root.sessionLine
                textFormat: Text.PlainText
                font.family: Type.mono
                font.pixelSize: 11
                color: Neon.ink2
                elide: Text.ElideRight
            }

            ColumnLayout {
                id: trendSection
                Layout.fillWidth: true
                Layout.topMargin: 18
                visible: root.statsKnown
                spacing: 0

                Lbl {
                    text: "30-day trend"
                    tone: "ink"
                }
                Item {
                    Layout.fillWidth: true
                    Layout.topMargin: 9
                    Layout.preferredHeight: 39

                    Row {
                        objectName: "trend"
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        spacing: 2

                        Repeater {
                            model: root.daily

                            Rectangle {
                                required property var modelData
                                required property int index
                                anchors.bottom: parent?.bottom
                                width: 4
                                height: Math.max(1, 38 * modelData.tokens / root.maxDailyTokens)
                                color: index === root.daily.length - 1 ? Neon.redHi : Neon.redMid
                            }
                        }
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Neon.line2
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 5

                    Lbl {
                        Layout.fillWidth: true
                        text: "−30d"
                        tone: "ink"
                    }
                    Lbl {
                        text: "Today"
                        tone: "ink"
                    }
                }
            }
        }

        ColumnLayout {
            id: topSection

            readonly property int rowsThatFit: Math.max(0, Math.floor((statsBlock.height - topHeading.implicitHeight - 5) / 20))

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignTop
            visible: root.statsKnown
            spacing: 0

            Lbl {
                id: topHeading
                Layout.bottomMargin: 5
                text: "Top projects"
                tone: "ink"
            }
            Repeater {
                model: root.topProjects

                Item {
                    id: project
                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    implicitHeight: 20
                    visible: index < topSection.rowsThatFit

                    RowLayout {
                        anchors.fill: parent
                        spacing: 8

                        Line {
                            Layout.fillWidth: true
                            text: project.modelData.name
                            textFormat: Text.PlainText
                            font.family: Type.ui
                            font.weight: Font.DemiBold
                            font.pixelSize: 14
                            color: Neon.ink
                            elide: Text.ElideRight
                        }
                        Line {
                            text: root.formatTokens(project.modelData.tokens)
                            font.family: Type.mono
                            font.pixelSize: 13
                            color: Neon.ink2
                        }
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Theme.faded(Neon.line2, 0.55)
                    }
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }
}
