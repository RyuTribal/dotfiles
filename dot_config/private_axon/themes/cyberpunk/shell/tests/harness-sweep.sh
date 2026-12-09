# The sweep panel, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>. The
# replay serves the fixtures' sweep topic (two items staged) and answers sweep.list with a listing of
# four entries, two of them staged, as on the Sweep board. Opened by IPC as a floating window; crops of
# the panel, a hovered row, the delete confirmation, and the danger plate once the replay stops. The
# crops go to the folder the first argument names.
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
client() { hyprctl -j clients | jq -c --arg title "$1" '[.[] | select(.title == $title)][0] // empty'; }
client_up() { [ -n "$(client "$1")" ]; }
client_geometry() { client "$1" | jq -r '"\(.size[0])x\(.size[1])+\(.at[0])+\(.at[1])"'; }
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
fixtures=$dev/fixtures
fixtures_for_monitor "$fixtures"
python3 -I - "$fixtures/sweep.list.json" <<'PY'
import json, sys
gib = 1024 ** 3
rows = [("engrain-accept", 23.8, False), ("uv", 7.3, True), ("engrain-native", 4.6, False), ("BraveSoftware", 2.3, True), ("pip", 1.1, False), ("fontconfig", 0.2, False)]
items = [{"id": f"3:{i + 1}", "rev": 10 + i, "name": name, "size": int(size * gib), "disk": 1, "dir": True, "marked": marked} for i, (name, size, marked) in enumerate(rows)]
node = {"id": "3:0", "name": ".cache", "path": "/home/user/.cache", "parent": "3:9", "size": int(63.7 * gib), "disk": 1, "dir": True}
json.dump({"rev": 9, "total": len(items), "offset": 0, "next": None, "node": node, "items": items}, open(sys.argv[1], "w"))
PY
replay_serve "$fixtures"
sleep 1
hyprctl eval 'hl.window_rule({ match = { title = "^(sweep)$" }, float = true, center = true })' > /dev/null
qs_ipc call sweep toggle
until_true 10 "the sweep window" client_up sweep || failed "IPC sweep toggle opened no window titled sweep"
sleep 1.5
geometry=$(client_geometry sweep)
read -r x y < <(client sweep | jq -r '"\(.at[0]) \(.at[1])"')
shot sweep "$geometry"
python3 -I "$repo/tools/harness/pointer.py" hold $((x + 300)) $((y + 164)) 1920 1200 >> "$logs/session.log" 2>&1 &
held=$!
until_true 5 "a held virtual pointer" grep -q 'holding a pointer' "$logs/session.log" || failed "no virtual pointer"
sleep 0.6
shot sweep-hover "$geometry"
kill "$held"
python3 -I "$repo/tools/harness/pointer.py" click $((x + 640)) $((y + 66)) 1920 1200 >> "$logs/session.log" 2>&1 || failed "the delete click"
sleep 0.5
shot sweep-confirm "$geometry"
wtype -k Escape
sleep 0.3
replay_stop
sleep 4
shot sweep-down "$geometry"
! grep -n "themes/cyberpunk" "$logs/qs.log" || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
