import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services
import QtQuick
import Quickshell
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects

MouseArea {
    id: root

    required property var item
    property bool onBar: true
    property bool targetMenuOpen: false
    hoverEnabled: true

    acceptedButtons: Qt.LeftButton | Qt.RightButton
    implicitWidth: 20
    implicitHeight: 20
    onClicked: (event) => {
        switch (event.button) {
        case Qt.LeftButton:
            Tray.activate(root.item.id);
            break;
        case Qt.RightButton:
            if (item.hasMenu) menu.open();
            break;
        }
        event.accepted = true;
    }
    onEntered: {
        tooltip.content = item.tooltipTitle.length > 0 ? item.tooltipTitle
                : (item.title.length > 0 ? item.title : item.sniId);
        if (item.tooltipDescription.length > 0) tooltip.content += " • " + item.tooltipDescription;
        if (Config.options.bar.tray.showItemId) tooltip.content += "\n[" + item.sniId + "]";
    }

    TrayMenu {
        id: menu
        objectName: "trayMenu"

        trayItem: root.item
        againstBar: root.onBar
        anchorItem: root
        anchor.edges: Config.options.bar.bottom ? (Edges.Top | Edges.Left) : (Edges.Bottom | Edges.Right)
        anchor.gravity: Config.options.bar.vertical ? (Edges.Bottom | (Config.options.bar.bottom ? Edges.Left : Edges.Right)) : ((Config.options.bar.bottom ? Edges.Top : Edges.Bottom) | Edges.Right)
    }

    Item {
        id: iconStack
        objectName: "iconStack"
        visible: !Config.options.bar.tray.monochromeIcons
        anchors.centerIn: parent
        width: parent.width
        height: parent.height

        IconImage {
            id: trayIcon
            objectName: "trayIcon"
            source: root.item.icon
            anchors.fill: parent
        }

        IconImage {
            id: overlayIcon
            objectName: "overlayIcon"
            visible: root.item.overlayIcon !== "" && root.item.status !== "needs_attention"
            source: root.item.overlayIcon
            anchors.fill: parent
        }
    }

    Loader {
        active: Config.options.bar.tray.monochromeIcons
        anchors.fill: iconStack
        sourceComponent: Item {
            Desaturate {
                id: desaturatedIcon
                objectName: "monochromeEffect"
                visible: false // There's already color overlay
                anchors.fill: parent
                source: iconStack
                desaturation: 0.8 // 1.0 means fully grayscale
            }
            ColorOverlay {
                anchors.fill: desaturatedIcon
                source: desaturatedIcon
                color: ColorUtils.transparentize(Appearance.colors.colOnLayer0, 0.9)
            }
        }
    }

    StyledToolTip {
        id: tooltip
        objectName: "trayTooltip"
        textFormat: Text.PlainText
        extraVisibleCondition: root.containsMouse
        alternativeVisibleCondition: extraVisibleCondition
    }

}
