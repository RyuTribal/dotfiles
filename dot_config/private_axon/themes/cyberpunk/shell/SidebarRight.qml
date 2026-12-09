// The cyberpunk override of the sidebar_right slot: the Sidebar board's panel at the screen's right edge
// under the rail, with the base sidebar's every control, tab and dialog. SUPER+N, the rail's inbox or
// right zone, or `qs -c iris ipc call sidebarRight toggle` opens it; Esc, a click outside or the shortcut
// again closes it. It stays loaded while closed (Ivan's ruling 4), so it opens at once; its tab and its
// dialog reset on close.
import QtQuick
import qs.lib.shell
import qs.themes.cyberpunk.shell.sidebar

PopupSurface {
    slot: "sidebar_right"
    resident: true
    anchors.top: true
    anchors.right: true
    anchors.bottom: true
    exclusiveZone: 0

    Content {
        objectName: "content"
    }
}
