# The rail, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>, on the
# fixtures with the nested monitor's name: the rail's layer is up, the override was loaded (no report of
# a failed bar override in the log), the shell logged no warning tools/qs-warnings.allow does not list
# before the replay restarts (the restart's own socket warning is expected) and none from this theme's
# files after it, then a crop of the rail and one with the battery's hover card, both copied to the folder the first
# argument names.
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
pointer() { python3 -I "$repo/tools/harness/pointer.py" "$@" 1920 1200 >> "$logs/session.log" 2>&1; }
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
until_true 60 "the rail's layer" layer_up iris:bar || failed "no iris:bar layer"
"$repo/tools/qs-warnings.sh" "$logs/qs.log" || failed "the shell logged the warnings above"
fixtures=$dev/fixtures
fixtures_for_monitor "$fixtures"
replay_serve "$fixtures"
sleep 3
theme_warnings() { ! grep -n "themes/cyberpunk" "$logs/qs.log"; }
theme_warnings || failed "the theme's files logged the lines above"
shot rail 1920x40+0+0
shot rail-strip 1920x120+0+0
python3 -I "$repo/tools/harness/pointer.py" hold 960 600 1920 1200 >> "$logs/session.log" 2>&1 &
held=$!
if until_true 5 "a held virtual pointer" grep -q 'holding a pointer' "$logs/session.log"; then
    pointer move "${RAIL_HOVER_X:-120}" 20
    until_true 3 "a hover card" layer_up iris:tooltip || failed "no hover card at x ${RAIL_HOVER_X:-120}"
    sleep 1
    shot rail-hover 1920x400+0+0
    kill "$held"
fi
theme_warnings || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
