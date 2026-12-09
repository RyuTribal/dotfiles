pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.lib.theme
import qs.themes.cyberpunk.shell.kit

// A system toast at the top centre (SystemDialogs board .toast): a glyph, a kicker over the headline and,
// when there is one, a detail in mono, in a panel cut at the bottom right. Quiet, it is the panel ground
// with a cyan glyph; `danger` inverts it onto the red plate with a glitched headline and two bands of
// the plate knocked sideways, one frozen frame of a compromised state [motion 19-21]. `remaining` (1 to
// 0) draws the countdown bar along the bottom; below 0 there is none.
Item {
    id: root

    property bool danger: false
    property string glyph
    property string kicker
    property string headline
    property string detail
    property real remaining: -1
    property real cardWidth: 300
    readonly property real padTop: 12
    readonly property real padRight: 16
    readonly property real padBottom: remaining >= 0 ? 17 : 14
    readonly property real padLeft: 14
    // The glitch bands, as cyber.css's .tw .slice clips them: top and bottom insets of the plate's
    // height and the shift sideways.
    readonly property var bands: [
        {
            top: 0.42,
            bottom: 0.53,
            shift: 9
        },
        {
            top: 0.85,
            bottom: 0.06,
            shift: -8
        }
    ]

    implicitWidth: cardWidth
    implicitHeight: plate.height

    CutFrame {
        id: plate
        objectName: "toastPlate"
        width: root.width
        height: row.implicitHeight + root.padTop + root.padBottom
        cut: 10
        cutTopRight: false
        cutBottomRight: true
        fill: root.danger ? Neon.redHi : Neon.panel
        border: Neon.line2
        borderWidth: root.danger ? 0 : 1

        RowLayout {
            id: row
            x: root.padLeft
            y: root.padTop
            width: root.width - root.padLeft - root.padRight
            spacing: 12

            Glyph {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 22
                Layout.topMargin: 1
                name: root.glyph
                font.pixelSize: 20
                color: root.danger ? Neon.void0 : Neon.cy
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Lbl {
                    objectName: "toastKicker"
                    Layout.fillWidth: true
                    text: root.kicker
                    tone: "cy"
                    onPlate: root.danger
                }

                Line {
                    objectName: "toastHeadline"
                    Layout.fillWidth: true
                    visible: !root.danger
                    text: root.headline
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    font.family: Type.ui
                    font.weight: Font.DemiBold
                    font.pixelSize: 16
                    font.letterSpacing: Type.tracking(0.02, 16)
                    color: Neon.ink
                }

                PlateHeading {
                    objectName: "toastGlitch"
                    visible: root.danger
                    text: root.headline
                    font.family: Type.deco
                    font.weight: Font.Bold
                    font.pixelSize: 15
                    font.letterSpacing: Type.tracking(0.14, 15)
                    font.capitalization: Font.AllUppercase
                }

                Text {
                    objectName: "toastDetail"
                    Layout.fillWidth: true
                    visible: root.detail !== ""
                    text: root.detail
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    lineHeight: 1.45
                    font.family: Type.mono
                    font.pixelSize: 12
                    color: root.danger ? Neon.void0 : Neon.ink2
                }
            }
        }

        Rectangle {
            objectName: "progressTrack"
            visible: root.remaining >= 0
            x: root.padLeft
            y: plate.height - 8 - height
            width: plate.width - root.padLeft - root.padRight
            height: 3
            color: root.danger ? Theme.faded(Neon.void0, 0.25) : Theme.faded(Neon.cyMid, 0.45)

            Rectangle {
                width: parent.width * Math.max(0, root.remaining)
                height: parent.height
                color: root.danger ? Neon.void0 : Neon.cy
            }
        }
    }

    Repeater {
        model: root.danger ? root.bands : []

        ShaderEffectSource {
            required property var modelData

            objectName: "glitchBand"
            sourceItem: plate
            x: modelData.shift
            y: Math.round(plate.height * modelData.top)
            width: plate.width
            height: Math.round(plate.height * (1 - modelData.top - modelData.bottom))
            sourceRect: Qt.rect(0, y, width, height)
        }
    }
}
