import QtQuick

QtObject {
    id: root

    default property list<QtObject> data
    readonly property PopupAnchor anchor: PopupAnchor {}
    property bool visible: false
    property bool grabFocus: false
    property color color: "white"
    property real implicitWidth: 0
    property real implicitHeight: 0
    property real width: implicitWidth
    property real height: implicitHeight
    readonly property Item contentItem: Item {
        width: root.width
        height: root.height
        z: 1000
    }

    property bool _wants: false
    property bool _syncing: false

    onVisibleChanged: {
        if (_syncing)
            return;
        _wants = visible;
        _sync();
    }

    function dismiss() {
        _wants = false;
        _sync();
    }

    function _sync() {
        anchor._refresh();
        const window = anchor.window;
        const shows = _wants && window !== null && window.visible;
        contentItem.parent = shows ? window.contentItem : null;
        if (visible !== shows) {
            _syncing = true;
            visible = shows;
            _syncing = false;
        }
    }

    readonly property Connections _windowWatch: Connections {
        target: root.anchor.window
        ignoreUnknownSignals: true
        function onVisibleChanged() {
            root._sync();
        }
    }

    readonly property Connections _anchorWatch: Connections {
        target: root.anchor
        function onWindowChanged() {
            root._sync();
        }
    }

    Component.onCompleted: {
        for (const child of data) {
            if (child instanceof Item)
                child.parent = contentItem;
        }
    }
}
