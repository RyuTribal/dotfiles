# The screenshot entry point, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme
# folder>. It runs qs -p screenshot.qml as SUPER+SHIFT+S does and checks that the theme's override is the
# slot it loads (its hint, not the base's chip, is on the frozen screen at the top centre): the screen
# targeting the fixtures' kitty window under the pointer, then mid-drag with the button held (the
# release is held back), and Esc ending it with exit 0. The crops go to the folder the first argument
# names.
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
wallpaper_drawn() { grim -o "$monitor" - | magick - -crop 1920x1000+0+100 -format '%[fx:mean > 0.1]' info: | grep -qx 1; }
until_true 40 "the wallpaper drawn" wallpaper_drawn || failed "the wallpaper never showed"
python3 -I "$repo/tools/harness/pointer.py" hold 700 500 1920 1200 >> "$logs/session.log" 2>&1 &
held=$!
until_true 5 "a held virtual pointer" grep -q 'holding a pointer' "$logs/session.log" || failed "no virtual pointer"
qs -p "$tree/screenshot.qml" > "$logs/screenshot.log" 2>&1 &
shot_pid=$!
until_true 15 "the screenshot layer" layer_up iris:screenshot || failed "the screenshot did not come up"
sleep 1.5
kill "$held"
python3 -I "$repo/tools/harness/pointer.py" move 720 520 1920 1200 >> "$logs/session.log" 2>&1
sleep 0.5
shot snip-targeting 1920x1200+0+0
shot snip-hint 760x60+580+0
# The slot is the theme's: its crosshair's 3 px dot in the hot red sits under the pointer, where the
# base draws nothing (it leaves the pointer to the cursor, which grim does not capture).
dot=$(magick "$out/snip-targeting.png" -format '%[fx:int(255*p{720,520}.r)] %[fx:int(255*p{720,520}.g)] %[fx:int(255*p{720,520}.b)]' info:)
note "the pixel under the pointer: $dot"
read -r red green blue <<< "$dot"
[ "$red" -gt 230 ] && [ "$green" -gt 110 ] && [ "$green" -lt 160 ] && [ "$blue" -gt 95 ] && [ "$blue" -lt 150 ] ||
    failed "no hot red crosshair under the pointer: the screenshot slot is not the theme's"
check snip-override passed "qs -p screenshot.qml loaded the theme's screenshot slot"
# A drag that holds its button: the release message is swallowed and the pointer stays pressed.
python3 -I - "$repo/tools/harness" 420 180 1300 700 >> "$logs/session.log" 2>&1 <<'PY' &
import signal, struct, sys
sys.path.insert(0, sys.argv[1])
import pointer
real = pointer.Connection.send
def send(self, data):
    if len(data) >= 20:
        sender, word = struct.unpack_from("<II", data)
        if sender == pointer.POINTER and word & 0xFFFF == 2 and struct.unpack_from("<I", data, 16)[0] == 0:
            print("pointer: holding the drag", flush=True)
            signal.pause()
    real(self, data)
pointer.Connection.send = send
x, y, to_x, to_y = sys.argv[2:6]
pointer.main("drag", x, y, 1920, 1200, (to_x, to_y), pointer.BTN_LEFT)
PY
dragger=$!
until_true 5 "the drag held" grep -q 'holding the drag' "$logs/session.log" || failed "the drag was not held"
sleep 0.4
shot snip-selection 1920x1200+0+0
shot snip-selection-corner 560x200+900+560
kill "$dragger"
sleep 0.5
if kill -0 "$shot_pid" 2> /dev/null; then
    wtype -k Escape
fi
until_true 10 "the screenshot exits" bash -c '! kill -0 "$0" 2> /dev/null' "$shot_pid" || failed "the screenshot is still running"
wait "$shot_pid" && code=0 || code=$?
note "the screenshot exited $code"
[ "$code" = 0 ] || failed "the screenshot exited $code"
! grep -n "themes/cyberpunk" "$logs/screenshot.log" "$logs/qs.log" || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
