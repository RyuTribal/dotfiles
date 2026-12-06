import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// The overlays' Button (06 specs "Button"): `variant` secondary, primary, danger or link, an optional
// leading icon, and `busy`, which shows the progress glyph before `busyText`. A button with a busy text
// is as wide as the wider of its two faces, so going busy moves nothing beside it. Enter activates it as
// Space does.
RippleButton {
    id: root

    property string variant: "secondary"
    property string symbol: ""
    property bool busy: false
    property string busyText: ""

    readonly property color ink: busy ? Appearance.colors.colSubtext : variant === "primary" ? Appearance.colors.colOnPrimary : variant === "danger" ? Appearance.colors.colError : variant === "link" ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer2

    implicitWidth: leftPadding + rightPadding + (busyText === "" ? implicitContentWidth : Math.ceil(Math.max(idleLabel.width + (symbol === "" ? 0 : glyph.iconSize + content.spacing), busyLabel.width + glyph.iconSize + content.spacing)))
    implicitHeight: variant === "link" ? 24 : 36
    horizontalPadding: variant === "link" ? 4 : 16
    buttonRadius: Appearance.rounding.small
    rippleEnabled: !busy
    colBackground: busy ? Appearance.colors.colLayer2 : variant === "primary" ? Appearance.colors.colPrimary : variant === "link" ? "transparent" : Appearance.colors.colLayer2
    colBackgroundHover: busy ? Appearance.colors.colLayer2 : variant === "primary" ? Appearance.colors.colPrimaryHover : Appearance.colors.colLayer2Hover
    colRipple: variant === "primary" ? Appearance.colors.colPrimaryActive : Appearance.colors.colLayer2Active
    Accessible.role: Accessible.Button
    Accessible.name: busy ? busyText : buttonText

    Keys.onReturnPressed: root.click()
    Keys.onEnterPressed: root.click()

    contentItem: RowLayout {
        id: content
        spacing: 6

        MaterialSymbol {
            id: glyph
            visible: root.busy || root.symbol !== ""
            text: root.busy ? "progress_activity" : root.symbol
            iconSize: 19
            color: root.ink
            Accessible.ignored: true
        }
        StyledText {
            id: label
            Layout.fillWidth: true
            text: root.busy ? root.busyText : root.buttonText
            color: root.ink
            font.underline: root.variant === "link"
            Accessible.ignored: true
        }
    }

    TextMetrics {
        id: idleLabel
        font: label.font
        text: root.buttonText
    }
    TextMetrics {
        id: busyLabel
        font: label.font
        text: root.busyText
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -3
        visible: root.visualFocus
        radius: root.buttonRadius + 3
        color: "transparent"
        border.width: 2
        border.color: Appearance.colors.colPrimary
    }
}
