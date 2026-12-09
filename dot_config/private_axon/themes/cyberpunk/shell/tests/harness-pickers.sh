# The wallpaper selector and the theme menu, a driver for iris's tools/harness/run.sh --theme cyberpunk
# <this theme folder>, on the fixtures with the nested monitor's name and a theme topic of two themes,
# Cozy and Cyberpunk (active), whose wallpapers are thumbnails made here from ~/Pictures/Wallpapers (read
# only). The shell must log no warning tools/qs-warnings.allow does not list, and none from this theme's
# files. Crops, copied to the folder the first argument names:
#   wallpaper-picker            the selector by its shortcut, the active wallpaper and the selection
#   wallpaper-picker-search     with "wall" typed
#   wallpaper-picker-empty      a theme folder with no images
#   theme-menu                  the menu by its shortcut, the selection moved to Cozy
#   theme-menu-applying         Enter on Cozy: theme.set, then targets running
#   theme-menu-partial          kitty failed: the plate and RETRY; Enter calls theme.reapply
#   theme-menu-done             the retry done
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
theme_warnings() { ! grep -n "themes/cyberpunk" "$logs/qs.log"; }
geometry() { hyprctl -j layers | jq -r --arg namespace "$1" '[.. | objects | select(.namespace? == $namespace)][0] | "\(.w)x\(.h)+\(.x)+\(.y)"'; }
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
"$repo/tools/qs-warnings.sh" "$logs/qs.log" || failed "the shell logged the warnings above"

fixtures=$dev/fixtures
fixtures_for_monitor "$fixtures"
thumbs=$dev/home/thumbs
mkdir -p "$thumbs"
for wall in "$HOME"/Pictures/Wallpapers/cyberpunk/*.jpg "$HOME"/Pictures/Wallpapers/cozy/Lofi-Cafe2.png; do
    magick "$wall[0]" -thumbnail 256x256 "$thumbs/$(basename "${wall%.*}").png"
done
rm -f "$thumbs/unsplash-rhRlzHJcv5w.png" # one wallpaper still waiting for its thumbnail
python3 -I - "$fixtures" "$thumbs" "$HOME/Pictures/Wallpapers/cyberpunk" "$dev/home" <<'PY'
import copy, json, pathlib, sys, time
fixtures, thumbs, walls, home = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3]), sys.argv[4]
now = int(time.time() * 1000)
theme = json.loads((fixtures / "theme.json").read_text())
base = theme["themes"][0]
cyber = copy.deepcopy(base)
cyber.update(id="cyberpunk", rev=now, name="Cyberpunk", palette="fixed", modes=["dark"], wallpaper="wallhaven-9mrl7w.jpg", wallpaper_dir=f"{home}/Pictures/Wallpapers/cyberpunk", preview=None)
cyber["wallpapers"] = {"rev": now, "count": len(list(walls.glob("*.jpg"))), "skipped": 0}
cozy = copy.deepcopy(base)
cozy.update(id="cozy", rev=now + 1, name="Cozy", palette="material", modes=["dark", "light"], wallpaper="Lofi-Cafe2.png", wallpaper_dir=f"{home}/Pictures/Wallpapers/cozy", preview=None)
cozy["wallpapers"] = {"rev": now + 1, "count": 17, "skipped": 0}
theme["themes"] = [cozy, cyber]
theme["active"] = "cyberpunk"
(fixtures / "theme.json").write_text(json.dumps(theme))
def row(wall):
    thumb = thumbs / (wall.stem + ".png")
    return {"id": wall.name, "rev": 1, "name": wall.name, "width": 1920, "height": 1080, "modified_at": now, "thumbnail": str(thumb) if thumb.exists() else None, "active": wall.name in ("wallhaven-9mrl7w.jpg", "Lofi-Cafe2.png")}
def page(rows):
    return json.dumps({"rev": 7, "total": len(rows), "offset": 0, "next": None, "items": rows})
cyber_rows = [row(wall) for wall in sorted(walls.glob("*.jpg"))]
(fixtures / "theme.list.json").write_text(page(cyber_rows))
# The replay answers every theme.list alike: the menu's cards each find their own wallpaper in this one.
(fixtures.parent / "theme.list.menu.json").write_text(page(cyber_rows + [row(pathlib.Path("Lofi-Cafe2.png"))]))
(fixtures / "theme.set.json").write_text(json.dumps({"op": {"id": "theme.set-7", "topic": "theme"}}))
(fixtures / "theme.reapply.json").write_text(json.dumps({"op": {"id": "theme.reapply-8", "topic": "theme"}}))
PY
replay_serve "$fixtures"
sleep 1

# The wallpaper selector.
hyprctl dispatch 'hl.dsp.global("iris:wallpaperSelectorToggle")' > /dev/null
until_true 5 "the selector by its shortcut" layer_up iris:wallpaper_selector || failed "the shortcut did not open the selector"
sleep 0.4
wtype -k Right
wtype -k Right
wtype -k Down
sleep 1
shot wallpaper-picker "$(geometry iris:wallpaper_selector)"
wtype wall
sleep 1
shot wallpaper-picker-search "$(geometry iris:wallpaper_selector)"
wtype -k Escape
until_true 3 "the selector closed by Esc" layer_gone iris:wallpaper_selector || failed "Esc did not close the selector"
echo '{"rev": 8, "total": 0, "offset": 0, "next": null, "items": []}' > "$fixtures/theme.list.json"
replay_serve "$fixtures"
sleep 1
qs_ipc call wallpaperSelector open
until_true 5 "the selector by IPC" layer_up iris:wallpaper_selector || failed "IPC did not open the selector"
sleep 1
shot wallpaper-picker-empty "$(geometry iris:wallpaper_selector)"
wtype -k Escape
until_true 3 "the selector closed" layer_gone iris:wallpaper_selector
theme_warnings || failed "the theme's files logged the lines above"

# The theme menu: the last apply set to <op> in <phase> and <result>, Cozy active, every target ok but
# those <statuses> names.
apply_state() { # <op> <phase> <result or None> <statuses as a Python dict>
    fixture_set "$fixtures" theme "
statuses = $4
data['active'] = 'cozy'
data['apply'] = {'op': '$1', 'reason': 'set', 'phase': '$2', 'result': $3, 'started_at': now, 'finished_at': None if '$2' != 'done' else now, 'targets': [dict({'id': id, 'rev': now + i, 'status': 'ok'}, **statuses.get(id, {})) for i, id in enumerate(['iris', 'hyprland', 'kitty', 'nvim', 'gtk', 'qt', 'cursor', 'hyprlock', 'fuzzel', 'wlogout', 'gtk4', 'sddm'])], 'error': None}
"
    replay_serve "$fixtures"
    sleep 1.5
}
cp "$dev/theme.list.menu.json" "$fixtures/theme.list.json"
replay_serve "$fixtures"
sleep 1
hyprctl dispatch 'hl.dsp.global("iris:themeMenuToggle")' > /dev/null
until_true 5 "the theme menu by its shortcut" layer_up iris:theme_menu || failed "the shortcut did not open the theme menu"
sleep 0.4
wtype -k Left
sleep 1
shot theme-menu "$(geometry iris:theme_menu)"
wtype -k Return
until_true 3 "theme.set in the call log" grep -q '"theme.set"' "$logs/calls.log" || failed "Enter called no theme.set"
grep '"theme.set"' "$logs/calls.log" | tail -1 | grep -q '"id": "cozy"' || failed "theme.set was not for cozy"
apply_state theme.set-7 notifying None "{'nvim': {'status': 'running'}, **{id: {'status': 'pending'} for id in ['gtk', 'qt', 'cursor', 'hyprlock', 'fuzzel', 'wlogout', 'gtk4', 'sddm']}}"
shot theme-menu-applying "$(geometry iris:theme_menu)"
apply_state theme.set-7 done "'partial'" "{'kitty': {'status': 'failed', 'detail': 'config written, no reload', 'error': {'code': 'failed', 'message': 'config written, no reload: open kitty windows kept the cyberpunk colours'}}}"
shot theme-menu-partial "$(geometry iris:theme_menu)"
wtype -k Return
until_true 3 "theme.reapply in the call log" grep -q '"theme.reapply"' "$logs/calls.log" || failed "Enter on the plate called no theme.reapply"
apply_state theme.reapply-8 done "'ok'" "{'sddm': {'status': 'ok', 'detail': 'SDDM theme written'}}"
shot theme-menu-done "$(geometry iris:theme_menu)"
wtype -k Escape
until_true 3 "the theme menu closed" layer_gone iris:theme_menu || failed "Esc did not close the theme menu"
theme_warnings || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
