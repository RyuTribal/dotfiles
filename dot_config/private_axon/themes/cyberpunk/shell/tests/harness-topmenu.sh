# The cyberpunk top menu, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>,
# on the replay socket's goldens (media.spectrum has none, so the spectrum rests):
#  1. The override loaded and logged nothing: no failed top_menu override, no warning from this theme.
#  2. iris:topMenuToggle opens and closes it; iris:topMenuMedia opens it on Media.
#  3. Crops of each tab, opened by IPC openTab, and the whole screen on Calendar.
#  4. A day's card: a hover, then a click on Mon 26/10 of the Calendar tab's month (DAY_X, DAY_Y).
#  5. axon stopped: the Weather tab's offline state.
# Every crop is copied to the folder the first argument names.
shots=${1:?the folder for the crops}
menu_layer=iris:top_menu
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
geometry() { hyprctl -j layers | jq -r --arg namespace "$1" '[.. | objects | select(.namespace? == $namespace)][0] | "\(.w)x\(.h)+\(.x)+\(.y)"'; }
global() { hyprctl dispatch "hl.dsp.global(\"iris:$1\")" > /dev/null; }
menu_shot() { shot "$1" "$(geometry "$menu_layer")"; }
pointer() { python3 -I "$repo/tools/harness/pointer.py" "$@" 1920 1200 >> "$logs/session.log" 2>&1; }
theme_warnings() { ! grep -n "themes/cyberpunk" "$logs/qs.log"; }

until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
"$repo/tools/qs-warnings.sh" "$logs/qs.log" || failed "the shell logged the warnings above"
! grep -n "top_menu.*failed\|A theme surface failed" "$logs/qs.log" || failed "the top_menu override did not load"

global topMenuToggle
until_true 5 "open by iris:topMenuToggle" layer_up "$menu_layer" || failed "iris:topMenuToggle did not open the menu"
global topMenuToggle
until_true 5 "closed by iris:topMenuToggle" layer_gone "$menu_layer" || failed "iris:topMenuToggle did not close the menu"
global topMenuMedia
until_true 5 "open by iris:topMenuMedia" layer_up "$menu_layer" || failed "iris:topMenuMedia did not open the menu"
global topMenuMedia
until_true 5 "closed by iris:topMenuMedia" layer_gone "$menu_layer" || failed "iris:topMenuMedia again did not close the menu"
note "the shortcuts open and close the menu; layer at $(geometry "$menu_layer")"

for tab in media calendar weather stats; do
    qs_ipc call topMenu openTab "$tab"
    until_true 5 "open on $tab" layer_up "$menu_layer" || failed "openTab $tab did not open the menu"
    sleep 1.2
    menu_shot "tab-$tab"
done
qs_ipc call topMenu openTab calendar
sleep 1.2
shot screen-calendar 1920x1200+0+0
note "menu at $(geometry "$menu_layer")"

python3 -I "$repo/tools/harness/pointer.py" hold 960 600 1920 1200 >> "$logs/session.log" 2>&1 &
held=$!
if until_true 5 "a held virtual pointer" grep -q 'holding a pointer' "$logs/session.log"; then
    pointer move "${DAY_X:-602}" "${DAY_Y:-383}"
    sleep 0.6
    menu_shot calendar-hover
    pointer click "${DAY_X:-602}" "${DAY_Y:-383}"
    sleep 1
    menu_shot calendar-day
    kill "$held"
fi
theme_warnings || failed "the theme's files logged the lines above"
qs_ipc call topMenu close
until_true 5 "closed by IPC" layer_gone "$menu_layer"

qs_ipc call topMenu openTab weather
until_true 5 "open on weather" layer_up "$menu_layer"
replay=$(ps -eo pid=,args= | awk '/[r]eplay\.py/ { print $1; exit }')
[ -n "$replay" ] || failed "no replay process"
kill "$replay"
until_true 5 "the replay process gone" bash -c '! kill -0 "$0" 2> /dev/null' "$replay"
rm -f "$socket"
sleep 4
menu_shot weather-axon-down
qs_ipc call topMenu openTab calendar
sleep 1.2
menu_shot calendar-axon-down
qs_ipc call topMenu close
theme_warnings || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
