import QtQuick

QtObject {
    id: root

    property Item item: null
    property QtObject window: null
    readonly property AnchorBox rect: AnchorBox {}
    property int edges: 1 | 2
    property int gravity: 8 | 4
    property int adjustment: 3

    property bool _settingItem: false
    property bool _byItem: false
    property var _watched: []
    readonly property var _moved: () => root._refresh()

    onItemChanged: _refresh()
    Component.onDestruction: _unwatch()

    function _unwatch() {
        for (const watched of _watched) {
            if (watched)
                watched.parentChanged.disconnect(_moved);
        }
        _watched = [];
    }

    onWindowChanged: {
        if (_settingItem)
            return;
        _byItem = false;
        if (item !== null) {
            _settingItem = true;
            item = null;
            _settingItem = false;
        }
    }

    function windowRect() {
        if (window === null)
            return null;
        if (item === null)
            return {
                x: rect.x,
                y: rect.y,
                w: Math.max(rect.w, 1),
                h: Math.max(rect.h, 1)
            };
        const empty = rect.w === 0 && rect.h === 0;
        const box = empty ? {
            x: 0,
            y: 0,
            w: item.width,
            h: item.height
        } : rect;
        const at = item.mapToItem(window.contentItem, box.x, box.y);
        return {
            x: Math.round(at.x),
            y: Math.round(at.y),
            w: Math.max(Math.round(box.w), 1),
            h: Math.max(Math.round(box.h), 1)
        };
    }

    function _refresh() {
        _unwatch();
        const chain = [];
        for (let at = item; at; at = at.parent)
            chain.push(at);
        for (const watched of chain)
            watched.parentChanged.connect(_moved);
        _watched = chain;
        if (item === null && !_byItem)
            return;
        _settingItem = true;
        window = chain.find(at => at.qsProxy !== undefined)?.qsProxy ?? null;
        _byItem = item !== null;
        _settingItem = false;
    }
}
