.pragma library

// The rail's own pure helpers: the figures it writes the way the mockup writes them, the glyph a
// workspace shows for its window, and what the objective tracker tracks. Wire rows are axon's.

// The thresholds the mockup draws as danger and iris's config has no key for: a CPU temperature from
// 80 °C (Rail board "VITALS · TMP ≥ 80°") and a Claude 5-hour window from 90 % ("CLAUDE ≥ 90%").
var hotTemperature = 80;
var hotClaude = 90;
// An event starting within this long is the objective (Rail board "OBJ · 2 · NEXT MEETING", T−18M).
var soonMs = 60 * 60 * 1000;

function pad(number) {
    return number < 10 ? "0" + number : String(number);
}

// A span of time as h:mm ("3:12"), floored; negative is 0:00.
function span(ms) {
    const minutes = Math.floor(Math.max(0, ms) / 60000);
    return Math.floor(minutes / 60) + ":" + pad(minutes % 60);
}

// Bytes as the MEM label writes them: GiB with one decimal and a G ("6.1G").
function gib(bytes) {
    return (bytes / (1024 * 1024 * 1024)).toFixed(1) + "G";
}

// The Material Symbols glyph a workspace shows for a window class, as the mockup draws them: a
// terminal, a browser's globe, a chat's bubbles, a game pad; any other class a plain window.
var glyphs = [[/^(kitty|foot|alacritty|wezterm|ghostty|konsole|org\.wezfurlong\.wezterm|com\.mitchellh\.ghostty)$/i, "terminal"], [/(firefox|brave|chrom|zen|librewolf|vivaldi|qutebrowser|epiphany)/i, "public"], [/(discord|vesktop|webcord|telegram|signal|element|slack|teams|thunderbird)/i, "forum"], [/(steam|lutris|heroic|gamescope|minecraft|prismlauncher|retroarch)/i, "sports_esports"], [/(code|codium|cursor|zed|jetbrains|idea)/i, "code"], [/(spotify|tidal|rhythmbox|amberol|strawberry)/i, "music_note"], [/(mpv|vlc|celluloid|totem)/i, "movie"], [/(thunar|dolphin|nautilus|nemo|pcmanfm|yazi)/i, "folder"], [/(obsidian|logseq|joplin|notes)/i, "edit_note"], [/(gimp|krita|inkscape|blender|darktable)/i, "brush"]];

function classGlyph(windowClass) {
    if (!windowClass)
        return "";
    for (const [pattern, glyph] of glyphs) {
        if (pattern.test(windowClass))
            return glyph;
    }
    return "select_window";
}

// The power mode's glyph: the mockup's balance for balanced, a bolt for max, a laptop for lap.
function modeGlyph(mode) {
    return ({
            lap: "laptop_chromebook",
            max: "bolt"
        })[mode] ?? "balance";
}

// What the objective tracker shows, from the calendar topic's data at `now`: the next event of today
// starting within soonMs (or one under way), else the first open undated item, else null. An event is
// { kind: "event", label, title, value: "T−18M" or "NOW", row }; an item { kind: "todo", label, title,
// value: "", row }.
function objective(data, now) {
    if (data === null || data === undefined)
        return null;
    const timed = (data.today ?? []).filter(row => row.done_at === null && !row.all_day && row.start_at !== null);
    const current = timed.filter(row => row.start_at <= now && row.end_at !== null && row.end_at > now);
    const soon = timed.filter(row => row.start_at > now && row.start_at - now <= soonMs).sort((a, b) => a.start_at - b.start_at);
    if (soon.length > 0)
        return {
            kind: "event",
            label: "OBJ · EVENT",
            title: soon[0].title,
            value: "T−" + Math.ceil((soon[0].start_at - now) / 60000) + "M",
            row: soon[0]
        };
    if (current.length > 0)
        return {
            kind: "event",
            label: "OBJ · EVENT",
            title: current[0].title,
            value: "NOW",
            row: current[0]
        };
    const first = data.undated_head?.first ?? [];
    if (first.length > 0)
        return {
            kind: "todo",
            label: "OBJ · TODO · 1/" + (data.undated_head.open ?? first.length),
            title: first[0].title,
            value: "",
            row: first[0]
        };
    return null;
}
