pragma Singleton

import QtQuick
import Quickshell
import qs.lib.theme

// The cyberpunk families (cyber.css :52-56), through the theme's font roles: Rajdhani for the UI (main),
// Orbitron for display labels (title), the Nerd Fonts build of Share Tech Mono for figures (monospace,
// one cell per glyph, so figures stay tabular), Material Symbols Sharp for icons. Letter spacing in
// cyber.css is in em; tracking() turns it into the pixels Qt takes.
Singleton {
    readonly property string ui: Theme.fonts.main
    readonly property string deco: Theme.fonts.title
    readonly property string mono: Theme.fonts.monospace
    readonly property string icon: Theme.fonts.icon_material

    function tracking(em, pixelSize) {
        return em * pixelSize;
    }
}
