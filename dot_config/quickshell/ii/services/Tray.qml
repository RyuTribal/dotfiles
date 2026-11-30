pragma Singleton
pragma ComponentBehavior: Bound

import "backend.js" as B
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property BackendTopic topic: BackendTopic {
        name: "tray"
        onSnapshot: data => root._apply(data)
    }

    readonly property var items: _serving ? _rows : []
    readonly property bool watcherOwned: _serving && (_data?.watcher?.owned ?? false)

    property var _data: null
    property var _rows: []
    property var _index: ({})
    readonly property bool _serving: topic.status === "ok" || (topic.status === "error" && topic.errorCode === "corrupt_file")

    function activate(id) {
        if (_hasRow(id, "activate"))
            Backend.call("tray.activate", {
                item: id
            });
    }

    function fetchMenu(id, callback) {
        if (!_hasRow(id, "menu")) {
            callback({
                ok: false,
                error: {
                    code: "not_found",
                    message: "no tray row " + id
                }
            });
            return;
        }
        Backend.call("tray.menu", {
            item: id
        }, callback);
    }

    function menuEvent(id, entry, event, done) {
        if (!_hasRow(id, "menu_event " + event)) {
            if (done)
                done({
                    ok: false,
                    error: {
                        code: "not_found",
                        message: "no tray row " + id
                    }
                });
            return;
        }
        Backend.call("tray.menu_event", {
            item: id,
            entry: entry,
            event: event
        }, done);
    }

    function menuIcon(icon) {
        return _iconUrl(icon, "a menu entry");
    }

    function _hasRow(id, what) {
        if (items.some(row => row.id === id))
            return true;
        console.warn(`Tray: ${what} for ${id} not sent: no tray row has that id`);
        return false;
    }

    function _iconUrl(icon, owner) {
        if (icon === null || icon === undefined)
            return "";
        if (typeof icon.path === "string")
            return "file://" + icon.path;
        if (typeof icon.name === "string") {
            if (/[\/?]/.test(icon.name)) {
                console.warn(`Tray: ${owner} has an icon name that is not a theme name`);
                return "";
            }
            return Quickshell.iconPath(icon.name, true);
        }
        console.warn(`Tray: ${owner} has an icon with neither path nor name`);
        return "";
    }

    function _row(item) {
        const attention = item.status === "needs_attention" && item.attention_icon !== null;
        return {
            id: item.id,
            rev: item.rev,
            sniId: item.sni_id,
            title: item.title,
            status: item.status,
            category: item.category,
            tooltipTitle: item.tooltip.title,
            tooltipDescription: item.tooltip.description,
            icon: _iconUrl(attention ? item.attention_icon : item.icon, item.id),
            overlayIcon: _iconUrl(item.overlay_icon, item.id),
            hasMenu: item.menu !== null,
            menuRev: item.menu?.rev ?? 0
        };
    }

    function _apply(data) {
        const rows = B.reuseRows(_index, data.items.map(_row));
        _index = rows.index;
        _rows = rows.rows;
        _data = data;
    }
}
