// The cyberpunk override of the lock slot (Lock board): the base Lock itself, its session handling,
// PAM, the hyprctl check and the fallback to hyprlock untouched, with each screen's surface swapped for
// the base LockWindow carrying the access terminal and the clock instead of the pills. The surface goes
// through the base lock's own check, so one that cannot be made starts hyprlock as the base one does.
pragma ComponentBehavior: Bound

import QtQuick
import qs.surfaces.lock as Base
import qs.themes.cyberpunk.shell.kit
import qs.themes.cyberpunk.shell.locksession

Base.Lock {
    id: lock

    surface: Component {
        Base.LockWindow {
            id: window

            color: Neon.void0
            backdropClock: false

            LockFace {
                anchors.fill: parent
                context: lock
                minute: window.backdrop?.minute ?? new Date()
            }
        }
    }
}
