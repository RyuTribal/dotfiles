.pragma library

// The parts of iris.json a cyberpunk generation writes that the shell kit reads: the theme, its fonts
// (theme.toml [fonts]) and its extra colours (palette.toml [dark.extra], the spec's 40.18 table). The
// suites lay them over Theme.fallback and hand the result to Theme's file view.
var file = {
    schema: 1,
    generation: "1@2026-12-08T20:00:00Z",
    theme: {
        id: "cyberpunk",
        name: "Cyberpunk"
    },
    mode: "dark",
    fonts: {
        main: "Rajdhani",
        title: "Orbitron",
        expressive: "Orbitron",
        reading: "Rajdhani",
        monospace: "ShureTechMono Nerd Font Mono",
        icon_material: "Material Symbols Sharp",
        icon_nerd: "ShureTechMono Nerd Font Mono"
    },
    extra: {
        "void": "#070914",
        "void-1": "#0c101d",
        "void-2": "#131727",
        "void-3": "#1e2336",
        "panel": "#070914e6",
        "rail": "#050710cc",
        "win": "#070914cc",
        "scrim": "#020309b8",
        "red": "#fb615a",
        "red-hi": "#ff8879",
        "red-mid": "#ca564f",
        "red-lo": "#782a28",
        "red-fill": "#401314",
        "red-glow": "#fb615a66",
        "cy": "#56f4fd",
        "cy-mid": "#41b0bc",
        "cy-lo": "#155761",
        "cy-fill": "#56f4fd1a",
        "yel": "#ffd747",
        "yel-mid": "#be9a2a",
        "yel-fill": "#ffd7471a",
        "ink": "#f3e4de",
        "ink-2": "#cab5b0",
        "ink-3": "#808599",
        "line": "#782a28bf",
        "line-2": "#31374d"
    },
    surfaces: {
        bar: "themes/cyberpunk/shell/Bar.qml",
        skin: "themes/cyberpunk/shell/Skin.qml"
    }
};

// Theme's file view, loaded with the cyberpunk file; `view` is FileViewProbe.find's result and
// `fallback` Theme.fallback.
function load(view, fallback) {
    view.content = JSON.stringify(Object.assign({}, fallback, file));
    view.loaded();
}
