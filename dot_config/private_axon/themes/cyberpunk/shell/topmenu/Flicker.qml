import QtQuick
import qs.themes.cyberpunk.shell.kit

// A changed value flickering in: hard opacity steps, off for one flicker and on [motion 17], instead of
// the base shell's fade. `play()` runs it unless `reduced`.
SequentialAnimation {
    id: root

    required property Item target
    property bool reduced: false

    function play() {
        if (!reduced)
            restart();
    }

    PropertyAction {
        target: root.target
        property: "opacity"
        value: 0
    }
    PauseAnimation {
        duration: Motion.flicker
    }
    PropertyAction {
        target: root.target
        property: "opacity"
        value: 1
    }
}
