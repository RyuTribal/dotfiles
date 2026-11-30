pragma Singleton

import QtQuick

QtObject {
    property var themeIcons: ["fcitx-input-method", "steam", "configure", "emblem-important"]

    function iconPath(icon, checkOrFallback) {
        if (typeof checkOrFallback === "string")
            return "image://icon/" + icon + (checkOrFallback !== "" ? "?fallback=" + checkOrFallback : "");
        if (checkOrFallback === true && themeIcons.indexOf(icon) < 0 && !icon.startsWith("/"))
            return "";
        return "image://icon/" + icon;
    }
}
