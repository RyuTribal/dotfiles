import "../../services/calendar.js" as CalendarText
import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// Hyprland gives a layer surface keyboard focus only through the focus grab, so the grab is activated
// as the window opens: its keys then work after a clock or IPC open, without the pointer over it.
Scope {
    id: root

    readonly property var window: loader.item
    readonly property Item body: loader.item?.body ?? null

    Loader {
        id: loader
        active: true

        sourceComponent: PanelWindow {
            id: window

            readonly property alias body: body
            readonly property alias grab: grab

            visible: GlobalStates.calendarOpen
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:calendar"
            color: "transparent"
            implicitWidth: Math.min(1560, (screen?.width ?? 1280) - 80)
            implicitHeight: Math.max(640, Math.min(820, (screen?.height ?? 900) - Appearance.sizes.barHeight - 80))

            onVisibleChanged: {
                grab.active = visible;
                if (visible)
                    body.arrive();
            }

            HyprlandFocusGrab {
                id: grab
                windows: [window]
                onCleared: GlobalStates.calendarOpen = false
            }

            CalendarBody {
                id: body
                anchors.fill: parent
                shown: window.visible
            }
        }
    }

    IpcHandler {
        target: "calendar"

        function open(): void {
            GlobalStates.topMenuOpen = false;
            GlobalStates.calendarOpen = true;
        }

        function toggle(): void {
            const opening = !GlobalStates.calendarOpen;
            if (opening)
                GlobalStates.topMenuOpen = false;
            GlobalStates.calendarOpen = opening;
        }

        function close(): void {
            GlobalStates.calendarOpen = false;
        }

        function openAt(day: string, hour: string): void {
            const parts = /^(\d{4})-(\d{2})-(\d{2})$/.exec(day);
            const checked = parts === null ? null : CalendarText.checkDateText(parts[3] + "/" + parts[2] + "/" + parts[1]);
            const hourNumber = /^\d{1,2}$/.test(hour) ? Number(hour) : -1;
            Calendar.openAt(checked?.ok ? checked.date : "", hourNumber <= 23 ? hourNumber : -1);
        }
    }
}
