pragma ComponentBehavior: Bound

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import Quickshell
import Quickshell.Widgets

PopupWindow {
    id: root

    required property var trayItem
    required property Item anchorItem
    readonly property bool isOpen: _open
    property bool againstBar: false

    grabFocus: true
    color: "transparent"
    implicitWidth: menuBackground.implicitWidth
    implicitHeight: menuBackground.implicitHeight

    property bool _open: false
    property int _session: 0
    property bool _shown: false
    property string _itemId: ""
    property var _tree: null
    property int _rev: 0
    property bool _fetching: false
    property bool _fetchAgain: false
    property var _path: []
    property var _opened: []
    readonly property var _level: _entriesAt(_tree, _path) ?? []
    on_PathChanged: menuFlick.contentY = 0
    property real _maxHeight: Number.POSITIVE_INFINITY
    readonly property real _minHeight: 4 * 32 + 2 * 6

    function open() {
        if (_open || !trayItem?.hasMenu)
            return;
        anchor.item = anchorItem;
        if (anchor.window === null) {
            console.warn(`TrayMenu: menu of ${trayItem.id} not opened: no window to show in`);
            return;
        }
        _session++;
        _open = true;
        _itemId = trayItem.id;
        _fetch();
    }

    function close() {
        _closeThenClick("");
    }

    function _closeThenClick(entry) {
        if (!_open)
            return;
        if (_row() === null) {
            _abandon("its item left");
            return;
        }
        for (const opened of _opened.slice().reverse())
            _send(opened, "closed");
        if (entry !== "")
            _send(entry, "clicked");
        _reset();
    }

    function _abandon(why) {
        console.warn(`TrayMenu: menu of ${_itemId} closed: ${why}`);
        _reset();
    }

    function _reset() {
        _open = false;
        _session++;
        _shown = false;
        _fetching = false;
        _fetchAgain = false;
        _tree = null;
        _rev = 0;
        _path = [];
        _opened = [];
        _itemId = "";
        _maxHeight = Number.POSITIVE_INFINITY;
        visible = false;
    }

    function _replyFor(handler) {
        const session = _session;
        return reply => {
            if (root._open && root._session === session)
                handler(reply);
        };
    }

    function _fetch() {
        if (_fetching) {
            _fetchAgain = true;
            return;
        }
        _fetching = true;
        Tray.fetchMenu(_itemId, _replyFor(reply => root._onMenu(reply)));
    }

    function _onMenu(reply) {
        _fetching = false;
        if (!reply.ok) {
            _abandon(`tray.menu answered ${reply.error?.code}`);
            return;
        }
        const tree = reply.result.items;
        if (tree.length === 0) {
            if (_shown)
                close();
            else
                _abandon("its menu is empty");
            return;
        }
        _tree = tree;
        _rev = reply.result.rev;
        if (_entriesAt(tree, _path) === null) {
            for (const entry of _opened.slice(1).reverse()) {
                if (_find(tree, entry) !== null)
                    _send(entry, "closed");
            }
            _opened = _opened.slice(0, 1);
            _path = [];
        }
        if (!_shown) {
            if (!(anchor.window?.visible ?? false)) {
                _abandon("no window to show in");
                return;
            }
            _place();
            visible = true;
            if (!visible) {
                _abandon("no window to show in");
                return;
            }
            _shown = true;
            _opened = ["0"];
            menuBackground.forceActiveFocus();
            _send("0", "opened", _replyFor(answer => {
                if (!answer.ok)
                    root._abandon(`tray.menu_event answered ${answer.error?.code}`);
            }));
            if (!_open)
                return;
        }
        if (_fetchAgain) {
            _fetchAgain = false;
            _fetch();
        } else {
            _refetchIfOutdated();
        }
    }

    function _place() {
        const item = anchorItem;
        const window = anchor.window;
        if (item === null || window === null) {
            _maxHeight = _minHeight;
            return;
        }
        const at = item.mapToItem(window.contentItem, 0, 0);
        if (!againstBar) {
            _setRect({
                x: 0,
                y: 0,
                w: item.width,
                h: item.height
            });
            _maxHeight = Math.max(_spaceToScreenEdge(Math.round(at.y), item.height), _minHeight);
            return;
        }
        const vertical = Config.options.bar.vertical;
        const far = Config.options.bar.bottom;
        const thickness = vertical ? Appearance.sizes.verticalBarWidth : Appearance.sizes.barHeight;
        const box = vertical ? {
            x: Math.round(far ? window.width - thickness : 0),
            y: Math.round(at.y),
            w: thickness,
            h: Math.round(item.height)
        } : {
            x: Math.round(at.x),
            y: Math.round(far ? window.height - thickness : 0),
            w: Math.round(item.width),
            h: thickness
        };
        anchor.item = null;
        anchor.window = window;
        _setRect(box);
        _maxHeight = Math.max(_spaceToScreenEdge(box.y, box.h), _minHeight);
    }

    function _setRect(box) {
        anchor.rect.h = box.h + 1;
        anchor.rect.x = box.x;
        anchor.rect.y = box.y;
        anchor.rect.w = box.w;
        anchor.rect.h = box.h;
    }

    function _spaceToScreenEdge(top, height) {
        const window = anchor.window;
        const screenHeight = window?.screen?.height ?? 0;
        if (screenHeight <= 0)
            return Number.POSITIVE_INFINITY;
        let windowTop = null;
        if (window.anchors?.top)
            windowTop = window.margins?.top ?? 0;
        else if (window.anchors?.bottom)
            windowTop = screenHeight - window.height - (window.margins?.bottom ?? 0);
        if (windowTop === null)
            return screenHeight;
        const opensAt = windowTop + top + ((anchor.edges & Edges.Bottom) !== 0 ? height : 0);
        return (anchor.gravity & Edges.Top) !== 0 ? opensAt : screenHeight - opensAt;
    }

    function _row() {
        return Tray.items.find(row => row.id === _itemId) ?? null;
    }

    function _refetchIfOutdated() {
        const row = _row();
        if (_open && _tree !== null && !_fetching && row !== null && row.menuRev !== _rev)
            _fetch();
    }

    readonly property Connections _itemsWatch: Connections {
        target: Tray
        function onItemsChanged() {
            if (!root._open)
                return;
            const row = root._row();
            if (row === null)
                root._abandon("its item left");
            else if (!row.hasMenu)
                root._abandon("its item has no menu now");
            else
                root._refetchIfOutdated();
        }
    }

    onTrayItemChanged: {
        if (_open && trayItem?.id !== _itemId)
            _abandon(`its anchor now shows ${trayItem?.id}`);
    }

    onVisibleChanged: {
        if (_open && _shown && !visible)
            close();
    }

    Component.onDestruction: close()

    function _entriesAt(tree, path) {
        if (tree === null)
            return null;
        let level = tree;
        for (const id of path) {
            const entry = level.find(candidate => candidate.id === id && candidate.type === "item" && candidate.submenu);
            if (entry === undefined)
                return null;
            level = entry.children;
        }
        return level;
    }

    function _find(level, id) {
        for (const entry of level) {
            if (entry.id === id)
                return entry;
            if (entry.type === "item") {
                const found = _find(entry.children, id);
                if (found !== null)
                    return found;
            }
        }
        return null;
    }

    function _send(entry, event, done) {
        if (!_open || _row() === null || (entry !== "0" && (_tree === null || _find(_tree, entry) === null))) {
            console.warn(`TrayMenu: ${event} for entry ${entry} of ${_itemId} not sent: the menu does not show it`);
            return;
        }
        Tray.menuEvent(_itemId, entry, event, done);
    }

    function _activate(entry) {
        if (!_open || !visible || !entry.enabled || !_level.some(shown => shown.id === entry.id))
            return;
        if (entry.submenu) {
            _path = _path.concat([entry.id]);
            _opened = _opened.concat([entry.id]);
            _send(entry.id, "opened", _replyFor(reply => {
                if (!reply.ok)
                    root._abandon(`tray.menu_event answered ${reply.error?.code}`);
                else
                    root._fetch();
            }));
            return;
        }
        _closeThenClick(entry.id);
    }

    function _back() {
        if (!_open || !visible || _path.length === 0)
            return;
        const left = _path[_path.length - 1];
        _send(left, "closed");
        _path = _path.slice(0, -1);
        _opened = _opened.filter(id => id !== left);
    }

    Rectangle {
        id: menuBackground
        objectName: "trayMenuBackground"
        anchors.fill: parent
        implicitWidth: menuLayout.width + 2 * menuLayout.x
        implicitHeight: Math.min(backRow.shownHeight + menuColumn.implicitHeight + 2 * menuLayout.y, root._maxHeight)
        color: Appearance.colors.colSurfaceContainer
        radius: Appearance.rounding.small
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        focus: true
        Keys.onEscapePressed: root.close()

        Column {
            id: menuLayout
            objectName: "trayMenuLayout"
            x: 6
            y: 6
            width: 240

            MenuRow {
                id: backRow
                readonly property real shownHeight: visible ? height : 0
                objectName: "trayMenuBack"
                width: menuLayout.width
                visible: root._path.length > 0
                symbol: "chevron_left"
                label: Translation.tr("Back")
                onActivated: root._back()
            }

            Flickable {
                id: menuFlick
                objectName: "trayMenuFlick"
                width: menuLayout.width
                height: menuBackground.height - 2 * menuLayout.y - backRow.shownHeight
                contentHeight: menuColumn.implicitHeight
                clip: true
                interactive: contentHeight > height
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: menuColumn
                    objectName: "trayMenuColumn"
                    width: 240

                    Repeater {
                        objectName: "trayMenuEntries"
                        model: root._level

                        delegate: Item {
                            id: entryDelegate
                            required property var modelData
                            readonly property bool isSeparator: modelData.type === "separator"
                            width: menuColumn.width
                            implicitHeight: isSeparator ? separator.height + 8 : entryRow.implicitHeight

                            Rectangle {
                                id: separator
                                objectName: "trayMenuSeparator"
                                visible: entryDelegate.isSeparator
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 1
                                color: Appearance.colors.colLayer0Border
                            }

                            MenuRow {
                                id: entryRow
                                objectName: "trayMenuEntry"
                                width: parent.width
                                visible: !entryDelegate.isSeparator
                                entry: entryDelegate.isSeparator ? null : entryDelegate.modelData
                                label: entry?.label ?? ""
                                enabled: entry?.enabled ?? false
                                symbol: entry?.toggle === "checkmark" ? (entry.checked ? "check_box" : "check_box_outline_blank") : entry?.toggle === "radio" ? (entry.checked ? "radio_button_checked" : "radio_button_unchecked") : ""
                                iconSource: Tray.menuIcon(entry?.icon ?? null)
                                submenu: entry?.submenu ?? false
                                onActivated: root._activate(entryDelegate.modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    component MenuRow: MouseArea {
        id: row
        property var entry: null
        property string label
        property string symbol
        property string iconSource
        property bool submenu: false
        signal activated

        implicitHeight: 32
        hoverEnabled: true
        opacity: enabled ? 1 : 0.4
        onClicked: row.activated()

        Rectangle {
            anchors.fill: parent
            radius: Appearance.rounding.small
            color: row.containsMouse && row.enabled ? Appearance.colors.colLayer1Hover : "transparent"
        }

        MaterialSymbol {
            id: rowSymbol
            objectName: "trayMenuMark"
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: row.symbol !== ""
            text: row.symbol
            iconSize: Appearance.font.pixelSize.larger
            color: Appearance.colors.colOnLayer0
        }

        IconImage {
            id: rowIcon
            objectName: "trayMenuIcon"
            anchors.left: rowSymbol.visible ? rowSymbol.right : parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: row.iconSource !== ""
            source: row.iconSource
            implicitSize: 16
        }

        StyledText {
            objectName: "trayMenuLabel"
            anchors.left: rowIcon.visible ? rowIcon.right : rowSymbol.visible ? rowSymbol.right : parent.left
            anchors.leftMargin: 8
            anchors.right: chevron.visible ? chevron.left : parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: row.label
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Appearance.colors.colOnLayer0
        }

        MaterialSymbol {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            visible: row.submenu
            text: "chevron_right"
            iconSize: Appearance.font.pixelSize.larger
            color: Appearance.colors.colOnLayer0
        }
    }
}
