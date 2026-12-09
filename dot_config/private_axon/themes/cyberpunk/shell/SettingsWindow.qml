// The cyberpunk override of the settings_window slot (Settings board): iris's own window, its pages, the
// page shown and every action, with this theme's pieces of the frame (iris SettingsWindow.qml says what
// each piece is made with). The window lies translucent over the wallpaper, its red border Hyprland's: a
// 44 px title bar with SETTINGS in Orbitron red and the close key over a quiet rule, a wider rail of
// upper-case tabs under the red Config file action, the current tab on a red plate cut at its top right
// that slides to a tab picked over 0.45 s, Quartic EaseInOut [motion 14], Esc as the rail's foot, and the
// pane a quiet frame whose page heading says where the page sits among the five.
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.theme
import qs.lib.ui
import qs.surfaces.settings_window as Base
import qs.themes.cyberpunk.shell.kit

Base.SettingsWindow {
    ground: Neon.win
    railWidth: 172
    columnWidth: 760

    titleBar: Component {
        Item {
            id: bar

            required property Base.SettingsWindow.Frame control

            anchors.fill: parent
            implicitHeight: 44

            Line {
                anchors.centerIn: parent
                text: "Settings"
                font.family: Type.deco
                font.weight: Font.Bold
                font.pixelSize: 14
                font.letterSpacing: Type.tracking(0.24, 14)
                font.capitalization: Font.AllUppercase
                color: Neon.red
            }

            GlyphButton {
                objectName: "closeButton"
                x: parent.width - width - 8
                y: 6
                symbol: "close"
                symbolSize: 18
                Accessible.name: "Close"
                onClicked: bar.control.close()
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Neon.line2
            }
        }
    }

    configFile: Component {
        TextButton {
            id: configFile

            required property Base.SettingsWindow.Frame control

            objectName: "configFile"
            anchors.fill: parent
            implicitHeight: control.wide ? 40 : 44
            focusable: true
            variant: "primary"
            symbol: "edit"
            text: control.wide ? "Config file" : ""
            Accessible.name: "Config file"
            Accessible.description: "Opens ~/.config/iris/config.json in nvim"
            onClicked: control.openConfigFile()

            Tooltip {
                target: configFile
                wanted: configFile.hovered
                text: "Opens ~/.config/iris/config.json in nvim"
            }
        }
    }

    railMarker: Component {
        CutFrame {
            id: marker

            required property Base.SettingsWindow.Frame control
            readonly property Item current: control.currentEntry

            objectName: "pill"
            y: current?.y ?? 0
            width: parent.width
            height: current?.height ?? 0
            cut: 9
            borderWidth: 0
            fill: Neon.redFill

            Behavior on y {
                enabled: marker.control.picked && !marker.control.reducedMotion
                NumberAnimation {
                    duration: Motion.underline
                    easing.type: Motion.underlineEasing
                }
            }
        }
    }

    railEntry: Component {
        Button {
            id: entry

            required property Base.SettingsWindow.Entry control
            readonly property bool wide: control.frame.wide
            readonly property bool current: control.current

            objectName: `page:${control.modelData.title}`
            anchors.fill: parent
            implicitWidth: control.frame.railWidth
            implicitHeight: wide ? 42 : 56
            focusable: true
            // The marker behind draws the current page.
            hoverColour: current ? "transparent" : Neon.void2
            pressColour: current ? "transparent" : Neon.redFill
            Accessible.name: control.modelData.title
            onClicked: control.frame.pick(control.index)

            Icon {
                x: entry.wide ? 12 : (parent.width - width) / 2
                y: entry.wide ? (parent.height - height) / 2 : 9
                name: entry.control.modelData.icon
                rotation: entry.control.modelData.turned ? 180 : 0
                font.pixelSize: 19
                color: entry.current ? Neon.redHi : Neon.ink3
            }

            Line {
                x: entry.wide ? 43 : (parent.width - width) / 2
                y: entry.wide ? (parent.height - height) / 2 : 35
                width: Math.min(implicitWidth, entry.wide ? parent.width - 51 : parent.width - 4)
                elide: Text.ElideRight
                text: entry.control.modelData.title
                font.family: Type.ui
                font.weight: Font.DemiBold
                font.pixelSize: entry.wide ? 15 : 11
                font.letterSpacing: Type.tracking(0.1, entry.wide ? 15 : 11)
                font.capitalization: Font.AllUppercase
                color: entry.current ? Neon.redHi : entry.hovered ? Neon.ink : Neon.ink2
            }
        }
    }

    railFoot: Component {
        Item {
            required property Base.SettingsWindow.Frame control

            anchors.fill: parent
            implicitHeight: foot.implicitHeight

            Column {
                id: foot
                x: parent.width >= 100 ? 8 : (parent.width - width) / 2
                spacing: 6

                Lbl {
                    text: "Close"
                    tone: "ink"
                }
                KeyCap {
                    text: "Esc"
                }
            }
        }
    }

    pageHeading: Component {
        RowLayout {
            id: heading

            required property Base.SettingsWindow.Frame control

            width: parent.width
            spacing: 12

            Heading {
                objectName: "pageTitle"
                level: "page"
                text: heading.control.pages[heading.control.page].title
            }
            Lbl {
                text: `Page ${heading.control.page + 1} / ${heading.control.pages.length}`
                tone: "ink"
            }
        }
    }

    pane: Component {
        Rectangle {
            required property Base.SettingsWindow.Frame control

            anchors.fill: parent
            color: Theme.faded(Neon.void1, 0.72)
            border.width: 1
            border.color: Neon.line2
        }
    }
}
