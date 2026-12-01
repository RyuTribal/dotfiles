pragma Singleton

import QtQuick

// Stands in for modules/common/Config.qml in tst_weather_service.qml and tst_weather_views.qml: the
// shell's time format, which the weather times follow, and the bar keys BarConfig.qml and BarGroup
// bind. It has no `bar.weather`: the weather switch is axon's.
QtObject {
    property var options: defaults()

    function defaults() {
        return {
            time: {
                format: "hh:mm"
            },
            bar: {
                bottom: false,
                vertical: false,
                borderless: false,
                cornerStyle: 0,
                autoHide: {
                    enable: false,
                    showWhenPressingSuper: {
                        delay: 0
                    }
                },
                workspaces: {
                    alwaysShowNumbers: false,
                    showAppIcons: true,
                    monochromeIcons: true,
                    shown: 10
                },
                utilButtons: {
                    showScreenSnip: false,
                    showColorPicker: false,
                    showMicToggle: false,
                    showDarkModeToggle: false
                },
                tray: {
                    invertPinnedItems: true,
                    monochromeIcons: true
                }
            }
        };
    }
}
