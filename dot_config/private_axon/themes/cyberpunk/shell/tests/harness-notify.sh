# The popup stack, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>: the
# Notifications board's live stack as invented `notify` frames (no golden; rows shaped as
# engines/notify/src/topic.rs's ItemRow), cropped as the board crops it (screen x 0-500, y 430-1200):
# the stack, the stack with the oldest group unfolded by a click on its count, and the newest popup's
# brackets mid-strobe. The override must load (no warning from this theme's files) and the window must go
# when the popups end. The crops are copied to the folder the first argument names.
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
theme_warnings() { ! grep -n "themes/cyberpunk" "$logs/qs.log"; }
fixtures=$dev/fixtures
crop=500x770+0+430
layer=iris:notification_popup
art=$(find "$dev/home" -name '*.jpg' -o -name '*.png' | head -1)

# <python list of (id, app, summary, body, urgency, image, actions, age s)>, oldest first.
popups() {
    fixtures_for_monitor "$fixtures"
    python3 -I - "$fixtures/notify.json" "$1" "$art" <<'PY'
import json, sys, time
now = int(time.time() * 1000)
art = sys.argv[3]
rows = []
for index, (id, app, summary, body, urgency, image, actions, age) in enumerate(eval(sys.argv[2])):
    rows.append({"id": id, "rev": now + index, "app_name": app, "app_icon": "", "desktop_entry": app,
                 "summary": summary, "body": body, "image": art if image else "", "urgency": urgency,
                 "time": now - age * 1000, "actions": [{"id": a.lower(), "label": a} for a in actions],
                 "popup": True, "popup_at": now - age * 1000, "popup_until": now + 60000, "held": False,
                 "transient": False})
rows.reverse()
json.dump({"server": {"name": "org.freedesktop.Notifications", "owned": True}, "dnd": False,
           "count": len(rows), "items": rows}, open(sys.argv[1], "w"))
PY
    replay_serve "$fixtures"
}

layer_gone "$layer" || failed "a popup window with no notification"
popups '[
 ("1", "Steam", "Old download", "Half-Life 3 · 40 GB", "normal", False, [], 900),
 ("2", "Steam", "Update queued", "Counter-Strike 2 · 1.2 GB", "normal", False, [], 800),
 ("3", "Steam", "Download complete", "Cyberpunk 2077 is ready to play", "normal", False, [], 720),
 ("4", "kitty", "Claude Code", "Claude is waiting for your input", "normal", False, [], 540),
 ("5", "kitty", "Claude Code", "Claude needs your permission to use Bash", "normal", False, [], 360),
 ("6", "Spotify", "Resonance", "HOME", "normal", True, [], 180),
 ("7", "shell", "Critically low battery", "Please charge! Automatic suspend triggers at 3%", "critical", False, [], 60),
 ("8", "Discord", "Pilot_Ryu", "you around for the raid at 21? bring the good loadout", "normal", False, ["Reply", "Dismiss"], 1)]'
until_true 10 "the popup layer" layer_up "$layer" || failed "the popups did not show"
sleep 0.25
shot notify-strobe "$crop"
sleep 1.5
shot notify-stack "$crop"
theme_warnings || failed "the theme's files logged the lines above"

# The count button of the top group (Steam), found by its colour column in the crop: click it, unfold.
python3 -I "$repo/tools/harness/pointer.py" hold 960 600 1920 1200 >> "$logs/session.log" 2>&1 &
held=$!
if until_true 5 "a held virtual pointer" grep -q 'holding a pointer' "$logs/session.log"; then
    python3 -I "$repo/tools/harness/pointer.py" click "${NOTIFY_UNFOLD_X:-406}" "${NOTIFY_UNFOLD_Y:-646}" 1920 1200 >> "$logs/session.log" 2>&1
    sleep 1
    shot notify-unfolded "$crop"
    python3 -I "$repo/tools/harness/pointer.py" move 1500 300 1920 1200 >> "$logs/session.log" 2>&1
    kill "$held"
fi
theme_warnings || failed "the theme's files logged the lines above"

popups '[]'
until_true 10 "the popups gone" layer_gone "$layer" || failed "the window outlived its popups"
note "the popup window went with its popups"
cp "$out"/*.png "$shots/"
