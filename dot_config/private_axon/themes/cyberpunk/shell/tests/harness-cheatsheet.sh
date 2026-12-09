# The cheat sheet, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>, on the
# fixtures' hypr.keybinds: opened by IPC, cropped whole and as its card, then with "vol" typed into the
# filter, and once more after the replay stops (LINK DOWN over the last rows). The crops go to the
# folder the first argument names.
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
geometry() { hyprctl -j layers | jq -r --arg namespace "$1" '[.. | objects | select(.namespace? == $namespace)][0] | "\(.w)x\(.h)+\(.x)+\(.y)"'; }
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
qs_ipc call cheatsheet open
until_true 5 "open by IPC" layer_up iris:cheatsheet || failed "no iris:cheatsheet layer"
sleep 1
shot cheatsheet 1920x1200+0+0
shot cheatsheet-card "$(geometry iris:cheatsheet)"
wtype vol
sleep 0.4
shot cheatsheet-filtered "$(geometry iris:cheatsheet)"
wtype -k Escape
sleep 0.3
replay_stop
sleep 4
shot cheatsheet-down "$(geometry iris:cheatsheet)"
! grep -n "themes/cyberpunk" "$logs/qs.log" || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
