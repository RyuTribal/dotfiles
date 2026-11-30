pragma Singleton

import QtQuick

QtObject {
    property var options: defaults()

    function defaults() {
        return {
            bar: {
                bottom: false,
                vertical: false,
                tray: {
                    pinnedItems: [],
                    invertPinnedItems: true,
                    monochromeIcons: true,
                    showItemId: false
                }
            }
        };
    }
}
