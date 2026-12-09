// The cyberpunk override of the overview slot: scan mode (Overview board). The base overview's Scope stays
// whole, with its search, its actions, its one focus grab over every screen and its open and close rules;
// only each screen's window is this theme's, a scrim over the desktop with the query and the workspace scan.
pragma ComponentBehavior: Bound

import qs.surfaces.overview as Base
import qs.themes.cyberpunk.shell.overview

Base.Overview {
    id: root

    screenWindow: ScanWindow {
        overview: root
    }
}
