# Scan mode, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>. Seven real
# kitty windows run in the nested Hyprland and the replayed hypr topic names them, at the board's places on
# workspaces 1, 2, 3, 5 and 7, so the scan's pictures are live screencopies. Then: the override loaded
# (its layer spans the whole screen, the rail's zone included, and the log names no failed theme surface),
# crops of the scan, of a hovered window, of typed searches and prefix modes and of the axon-down and
# stale states, and the checks: five opens by the shortcut that each stay open, one Esc with text closes,
# a click on the field keeps it open and a click on the scrim closes it, no open without a focus grab, and
# no warning from this theme's files. Every crop is copied to the folder the first argument names.
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
layer=iris:overview
screen=1920x1200+0+0
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
global() { hyprctl dispatch "hl.dsp.global(\"iris:$1\")" > /dev/null; }
pointer() { python3 -I "$repo/tools/harness/pointer.py" "$@" 1920 1200 >> "$logs/session.log" 2>&1; }
theme_warnings() { ! grep -n "themes/cyberpunk\|A theme surface failed" "$logs/qs.log"; }
open_ipc() {
    qs_ipc call overview open
    until_true 5 "the overview open" layer_up "$layer" || failed "the overview did not open by IPC"
    sleep 0.8
}
close_ipc() {
    qs_ipc call overview close
    until_true 5 "the overview closed" layer_gone "$layer" || failed "the overview did not close by IPC"
}
typed() { # <text> <shot> <geometry>: the overview open, the text typed, a crop once the rows settle
    open_ipc
    wtype "$1"
    sleep 1.2
    shot "$2" "$3"
    close_ipc
}

until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"

# Seven terminals, each showing something of its own, tiled by Hyprland on its first workspace.
titles=("nvim · shell/overview/Scan.qml" "~/.local/share/chezmoi" "claude · engrain" "git log · iris" "btop" "~/projects/umoja" "df -h")
commands=("cat -n $tree/themes/cyberpunk/shell/overview/Scan.qml" "ls -la --color=always /usr/lib" "printf '> what changed in the scan?\n\n  The tiles now caption their targets.\n'" "git -C $repo log --oneline --color=always -60" "top -b -n 1 -w 200" "ls -la --color=always $repo" "df -h")
for i in "${!titles[@]}"; do
    kitty -o font_size=9 -o background=#0b0e18 -o foreground=#cab5b0 -o confirm_os_window_close=0 --title "${titles[$i]}" \
        sh -c "${commands[$i]}; exec sleep 100000" >> "$logs/kitty.log" 2>&1 &
done
until_true 30 "seven kitty windows" bash -c '[ "$(hyprctl -j clients | jq "[.[] | select(.class == \"kitty\")] | length")" = 7 ]' || failed "the terminals did not map"
hyprctl -j clients > "$dev/clients.json"

fixtures=$dev/fixtures
fixtures_for_monitor "$fixtures"
python3 -I - "$fixtures" "$dev/clients.json" "$monitor" "${titles[@]}" <<'PY'
import json, pathlib, sys, time
fixtures, clients, monitor, titles = pathlib.Path(sys.argv[1]), json.loads(pathlib.Path(sys.argv[2]).read_text()), sys.argv[3], sys.argv[4:]
rev = int(time.time() * 1000)
hypr = json.loads((fixtures / "hypr.json").read_text())
screen = next(row for row in hypr["monitors"] if row["id"] == monitor)
screen.update(x=0, y=0, width=1920, height=1200, scale=1.0, transform=0, reserved=[0, 40, 0, 0], active_workspace=1, rev=rev)
full = ([6, 46], [1908, 1148])
places = [(1, [6, 46], [950, 1148]), (1, [962, 46], [952, 570]), (1, [962, 622], [952, 572]), (2, *full), (3, *full), (5, *full), (7, *full)]
by_title = {client["title"]: client for client in clients}
windows = []
for n, (title, (workspace, at, size)) in enumerate(zip(titles, places)):
    client = by_title[title]
    windows.append({"id": f"stableid:{n + 1}", "rev": rev + n, "address": client["address"], "class": "kitty", "title": title,
                    "initial_class": "kitty", "pid": client["pid"], "workspace": workspace, "workspace_name": str(workspace),
                    "monitor": monitor, "floating": False, "fullscreen": 0, "pinned": False, "xwayland": False,
                    "focus_history": n, "at": at, "size": size})
hypr["windows"] = windows
hypr["active_window"] = "stableid:1"
occupied = sorted({row["workspace"] for row in windows})
hypr["workspaces"] = [{"id": str(ws), "rev": rev + ws, "ws_id": ws, "name": str(ws), "monitor": monitor,
                       "windows": sum(row["workspace"] == ws for row in windows), "has_fullscreen": False,
                       "icon_window": next(row["id"] for row in windows if row["workspace"] == ws)} for ws in occupied]
(fixtures / "hypr.json").write_text(json.dumps(hypr))
now = rev
texts = ["see https://github.com/ryuu/iris for the shell", "cargo clippy --all-targets -- -D warnings", "Invented note: buy milk"]
clipboard = [{"id": str(40 - n), "rev": 40 - n, "kind": "text", "preview": text, "mime": "text/plain;charset=utf-8", "bytes": len(text), "created_at": now - n * 60000} for n, text in enumerate(texts)]
(fixtures / "clipboard.list.json").write_text(json.dumps({"rev": 7, "total": len(clipboard), "offset": 0, "next": None, "items": clipboard}))
PY
replay_serve "$fixtures"
sleep 2

read -r lw lh < <(hyprctl -j layers | jq -r '[.. | objects | select(.namespace? == "iris:bar")][0] | "\(.w) \(.h)"')
note "the rail's layer is ${lw}x$lh"
open_ipc
read -r ow oh ox oy < <(hyprctl -j layers | jq -r --arg n "$layer" '[.. | objects | select(.namespace? == $n)][0] | "\(.w) \(.h) \(.x) \(.y)"')
[ "$ow $oh $ox $oy" = "1920 1200 0 0" ] || failed "the overview's layer is ${ow}x$oh at $ox,$oy, not the whole screen"
note "the overview's layer spans the screen over the rail's zone"
sleep 1
shot overview-scan "$screen"
shot overview-scan-ws1 760x260+40+204

# The pointer on workspace 2's window: red brackets and a hot tag.
pointer hold 595 344 &
held=$!
until_true 5 "a held virtual pointer" grep -q 'holding a pointer' "$logs/session.log" || failed "no virtual pointer"
sleep 1
shot overview-hover 760x260+40+204
kill "$held"
close_ipc

typed "pi" overview-results-pi 800x420+560+34
typed "/" overview-results-actions 800x420+560+34
typed "=6*7" overview-math 800x260+560+34
typed ":fox" overview-emoji 800x420+560+34
qs_ipc call overview clipboardToggle
until_true 5 "the clipboard mode open" layer_up "$layer" || failed "clipboardToggle did not open the overview"
sleep 1.5
shot overview-clipboard 800x420+560+34
qs_ipc call overview clipboardToggle
until_true 5 "the clipboard mode closed" layer_gone "$layer" || failed "clipboardToggle did not close the overview"

for round in $(seq 5); do
    global overviewToggle
    until_true 5 "open by the shortcut, round $round" layer_up "$layer" || failed "round $round did not open"
    for _ in $(seq 10); do
        layer_up "$layer" || failed "round $round closed by itself"
        sleep 0.1
    done
    global overviewToggle
    until_true 5 "closed by the shortcut, round $round" layer_gone "$layer" || failed "round $round did not close"
done
note "five opens by iris:overviewToggle, none closed by itself"

open_ipc
wtype abc
sleep 0.3
wtype -k Escape
until_true 3 "closed by one Esc with text" layer_gone "$layer" || failed "Esc with text did not close the overview"
note "one Esc with text typed closed the overview"

open_ipc
pointer click 960 91
for _ in $(seq 10); do
    layer_up "$layer" || failed "a click on the field closed the overview"
    sleep 0.1
done
pointer click 40 1100
until_true 3 "closed by the click on the scrim" layer_gone "$layer" || failed "a click on the scrim did not close the overview"
note "a click on the field kept the overview; a click on the scrim closed it"
grep -q 'without a focus grab' "$logs/qs.log" && failed "the log says the overview was open without a focus grab"

# Stale: axon stops while the scan shows; the grid dims under LINK DOWN. Down: opened with no axon, the
# new scan has nothing and says NO SIGNAL.
open_ipc
replay_stop
sleep 2
shot overview-stale "$screen"
close_ipc
open_ipc
sleep 1
shot overview-down "$screen"
typed ";" overview-clipboard-down 800x260+560+34
replay_start "$fixtures"
sleep 6

theme_warnings || failed "the theme's files logged the lines above"
note "no warning from the theme's files"
cp "$out"/*.png "$shots/"
