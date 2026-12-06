import QtQuick
import QtQuick.Layouts

import qs.modules.common
import qs.modules.common.widgets

Rectangle {
    id: root
    radius: Appearance.rounding.small
    color: Appearance.colors.colSurfaceContainerHigh
    implicitWidth: columnLayout.implicitWidth + 14 * 2
    implicitHeight: columnLayout.implicitHeight + 14 * 2
    Layout.fillWidth: parent

    property alias title: title.text
    property alias value: value.text
    readonly property alias valueItem: value
    property alias symbol: symbol.text
    // The Weather tab's tile: label over a larger value, both from the start edge.
    property bool large: false

    ColumnLayout {
        id: columnLayout
        anchors.fill: parent
        anchors.margins: root.large ? 14 : 0
        spacing: root.large ? 2 : -10
        RowLayout {
            Layout.alignment: root.large ? Qt.AlignLeft : Qt.AlignHCenter
            MaterialSymbol {
                id: symbol
                fill: 0
                iconSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colOnSurfaceVariant
            }
            StyledText {
                id: title
                font.pixelSize: Appearance.font.pixelSize.smaller
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        StyledText {
            id: value
            Layout.alignment: root.large ? Qt.AlignLeft : Qt.AlignHCenter
            font.pixelSize: root.large ? Appearance.font.pixelSize.huge : Appearance.font.pixelSize.small
            font.weight: root.large ? Font.Medium : Font.Normal
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
}
