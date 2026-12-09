pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.lib.axon
import qs.lib.theme
import qs.lib.ui
import qs.surfaces.overview as Base
import qs.themes.cyberpunk.shell.kit

// One search result (Overview board .row): its icon in a small cut box, its type as a label over its
// text with the query's letters underlined in cyan, and while selected or hovered the click action with
// its key; then up to four buttons for its own actions. The selected row's red frame is the list's
// highlight, which moves between rows. A clipboard entry or a calendar match is content: its text is
// selectable and its links open; a click on it that is no drag and no link still runs the row. A link's
// host shows its favicon once axon has it, else a link glyph.
Item {
    id: root

    required property var row
    required property Base.Search search
    required property Base.Overview overview
    property bool selected: false
    readonly property bool content: row.content === true
    readonly property var item: row.clipboardItem ?? null
    readonly property var urls: Base.OverviewScripts.overview.urlsOf(row.name)
    readonly property bool usable: Base.OverviewScripts.overview.usable(row.run, Axon.up)
    readonly property bool hovered: area.containsMouse
    readonly property bool lit: selected || hovered

    signal activated

    implicitHeight: Math.max(38, layout.implicitHeight + 4)
    opacity: usable ? 1 : 0.4
    Component.onCompleted: search?.want(urls.map(Base.OverviewScripts.overview.hostOf))

    // The pointer's row, when it is not the selected one: the red frame's outline alone.
    CutFrame {
        objectName: "hover"
        anchors.fill: parent
        visible: root.hovered && !root.selected
        cut: 8
        cutTopRight: false
        cutBottomRight: true
        fill: area.pressed ? Theme.faded(Neon.redFill, 0.8) : "transparent"
        border: Neon.redLo
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }

    RowLayout {
        id: layout
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 10
        spacing: 14

        CutFrame {
            objectName: "iconBox"
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: (38 - 30) / 2
            implicitWidth: 30
            implicitHeight: 30
            cut: 8
            cutTopRight: false
            cutBottomRight: true
            fill: Neon.void2
            border: root.selected ? Neon.redMid : Neon.line2

            Glyph {
                anchors.centerIn: parent
                visible: (root.row.materialSymbol ?? "") !== ""
                name: root.row.materialSymbol ?? ""
                color: root.selected ? Neon.redHi : Neon.ink2
            }

            Line {
                anchors.centerIn: parent
                visible: (root.row.bigText ?? "") !== ""
                text: root.row.bigText ?? ""
                textFormat: Text.PlainText
                font.pixelSize: 19
                color: Neon.ink
            }

            IconImage {
                anchors.centerIn: parent
                visible: (root.row.materialSymbol ?? "") === "" && (root.row.bigText ?? "") === "" && (root.row.icon ?? "") !== ""
                source: visible ? Quickshell.iconPath(root.row.icon, "image-missing") : ""
                implicitSize: 20
            }
        }

        ColumnLayout {
            id: texts
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            Lbl {
                objectName: "type"
                Layout.fillWidth: true
                text: root.row.type ?? ""
                tone: "ink"
                color: root.selected ? Neon.redHi : Neon.ink3
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Lbl {
                    objectName: "current"
                    visible: root.item !== null && (root.search?.isCurrent(root.item.id) ?? false)
                    text: "▪ CURRENT"
                    tone: "cy"
                }

                Repeater {
                    model: root.row.name === root.search?.mode.query ? [] : root.urls

                    Item {
                        id: favicon
                        objectName: "favicon"
                        required property string modelData
                        readonly property string path: root.search?.iconPath(Base.OverviewScripts.overview.hostOf(modelData)) ?? ""
                        implicitWidth: 16
                        implicitHeight: 16

                        Image {
                            id: picture
                            anchors.fill: parent
                            visible: favicon.path !== "" && status !== Image.Error
                            source: favicon.path !== "" ? Theme.fileUrl(favicon.path) : ""
                            sourceSize.width: width
                            sourceSize.height: height
                            asynchronous: true
                        }

                        Glyph {
                            anchors.centerIn: parent
                            visible: !picture.visible
                            name: "link"
                            font.pixelSize: 16
                            color: Neon.cyMid
                        }
                    }
                }

                Line {
                    id: name
                    objectName: "name"
                    readonly property bool mono: root.row.fontType === "monospace"
                    Layout.fillWidth: true
                    visible: !root.content
                    textFormat: Text.StyledText
                    elide: Text.ElideRight
                    font.family: mono ? Type.mono : Type.ui
                    font.weight: mono ? Font.Normal : Font.DemiBold
                    font.pixelSize: mono ? 15 : 16
                    font.letterSpacing: Type.tracking(0.01, mono ? 15 : 16)
                    color: Neon.ink
                    text: Base.OverviewScripts.overview.highlight(root.row.name ?? "", root.search?.mode.query ?? "", mono, Neon.cy)
                }

                Item {
                    Layout.fillWidth: true
                    visible: root.content
                    implicitHeight: preview.implicitHeight
                    clip: true

                    ContentText {
                        id: preview
                        objectName: "content"
                        width: parent.width
                        content: root.row.name ?? ""
                        font.family: Type.ui
                        font.weight: Font.DemiBold
                        font.pixelSize: 15
                        color: Neon.ink
                        selectionColor: Neon.redLo
                    }

                    // Over the text, taking no press from it: a click that is no drag and no link runs the
                    // row, while a drag still selects and a link still opens.
                    Item {
                        anchors.fill: preview

                        TapHandler {
                            gesturePolicy: TapHandler.DragThreshold
                            onTapped: {
                                if (preview.hoveredLink === "" && preview.selectedText === "")
                                    root.activated();
                            }
                        }
                    }
                }
            }

            Image {
                objectName: "image"
                visible: root.item?.kind === "image"
                readonly property real fit: Math.min(texts.width / (root.item?.width || 1), 140 / (root.item?.height || 1), 1)
                Layout.preferredWidth: (root.item?.width ?? 0) * fit
                Layout.preferredHeight: (root.item?.height ?? 0) * fit
                source: visible && root.item.image_path ? Theme.fileUrl(root.item.image_path) : ""
                sourceSize.width: width
                sourceSize.height: height
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }
        }

        RowLayout {
            objectName: "action"
            Layout.alignment: Qt.AlignTop
            Layout.topMargin: (38 - 20) / 2
            visible: root.lit && (root.row.clickActionName ?? "") !== ""
            spacing: 8

            Lbl {
                size: 10
                text: root.row.clickActionName ?? ""
                color: Neon.ink
            }

            KeyCap {
                text: root.selected ? "ENTER" : "LMB"
            }
        }

        Repeater {
            model: (root.row.actions ?? []).slice(0, 4)

            // One of the row's own actions (a desktop action, copy, delete), its icon or the app's own.
            GlyphButton {
                id: action

                required property var modelData
                readonly property string materialIcon: modelData.materialIcon ?? ""
                readonly property string themeIcon: modelData.icon ?? ""

                objectName: "button"
                Layout.alignment: Qt.AlignTop
                Layout.topMargin: (38 - 30) / 2
                implicitHeight: 30
                look: ({
                        tone: "ghost"
                    })
                symbol: materialIcon !== "" || themeIcon === "" ? materialIcon || "video_settings" : ""
                symbolSize: 18
                focusable: false
                needsAxon: Base.OverviewScripts.overview.needsAxon(modelData.run)
                enabled: modelData.run?.held !== true
                Accessible.name: modelData.name
                onClicked: root.overview.run(modelData.run)

                IconImage {
                    anchors.centerIn: parent
                    visible: action.symbol === ""
                    source: visible ? Quickshell.iconPath(action.themeIcon) : ""
                    implicitSize: 18
                }
            }
        }
    }
}
