# The cyberpunk sidebar, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>, on
# the fixtures with the nested monitor's name and invented frames shaped as the Sidebar board's: `notify`
# (engines/notify/src/topic.rs's NotifyData) with the board's groups, `system` (crates/core/src/hub/
# system.rs's SystemData) with a host name and a boot 4h 08m ago, three audio streams, a password request
# on the second Wi-Fi network and a pairing request on the stranger device. It checks that the override
# was loaded (the sidebar's layer is up and the log has no failed override), that the shell logged no
# warning tools/qs-warnings.allow does not list and none from this theme's files, then crops: the
# notifications, the audio tab (PageDown), the Wi-Fi and Bluetooth dialogs (a right click on their tiles),
# a group unfolded, and the sidebar while axon is down. The crops are copied to the folder the first
# argument names.
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
layer=iris:sidebar_right
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
pointer() { python3 -I "$repo/tools/harness/pointer.py" "$@" 1920 1200 >> "$logs/session.log" 2>&1; }
right_click() { python3 -I "$repo/tools/harness/pointer.py" drag "$1" "$2" "$1" "$2" 1920 1200 right >> "$logs/session.log" 2>&1; }
geometry() { hyprctl -j layers | jq -r --arg namespace "$1" '[.. | objects | select(.namespace? == $namespace)][0] | "\(.w)x\(.h)+\(.x)+\(.y)"'; }
theme_warnings() { ! grep -n "themes/cyberpunk" "$logs/qs.log"; }

until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
"$repo/tools/qs-warnings.sh" "$logs/qs.log" || failed "the shell logged the warnings above"

fixtures=$dev/fixtures
fixtures_for_monitor "$fixtures"
python3 -I - "$fixtures" <<'PY'
import json, pathlib, sys, time
fixtures, now = pathlib.Path(sys.argv[1]), int(time.time() * 1000)
minute = 60000
def row(id, app, summary, body, age, urgency="normal", actions=()):
    return {"id": id, "rev": now + int(id), "app_name": app, "app_icon": "", "desktop_entry": app.lower(),
            "summary": summary, "body": body, "image": "", "urgency": urgency, "time": now - age,
            "actions": [{"id": a.lower(), "label": a} for a in actions], "popup": False, "popup_at": None,
            "popup_until": None, "held": False, "transient": False}
items = [
    row("12", "Discord", "Pilot_Ryu", "you around for the raid at 21? bring the good loadout", 10 * 1000),
    row("11", "Discord", "Pilot_Ryu", "first pull is at 21:15, voice is open from 21:00", 30 * 1000),
    row("10", "Spotify", "Resonance", "HOME", 3 * minute),
    row("9", "Recorder", "Recording Stopped", "Stopped", 21 * minute),
    row("8", "Recorder", "Starting recording", "recording_2026-10-25_10.37.52.mp4", 24 * minute),
    row("7", "Steam", "Download complete", "Cyberpunk 2077 is ready to play", 60 * minute),
    row("6", "Steam", "Update queued", "Counter-Strike 2 · 1.2 GB", 70 * minute),
    row("5", "Shell", "Low battery", "Consider plugging in your device", 80 * minute, "critical"),
    row("4", "Shell", "Pomodoro", "Break: 5 minutes", 90 * minute),
    row("3", "Brave", "github.com", "All checks have passed on master", 100 * minute),
    row("2", "Brave", "github.com", "Review requested on pull request #48", 110 * minute),
]
(fixtures / "notify.json").write_text(json.dumps({"server": {"name": "org.freedesktop.Notifications", "owned": True},
                                                  "dnd": False, "count": len(items), "items": items}))
(fixtures / "system.json").write_text(json.dumps({"hostname": "erichthonius", "user": "user", "kernel": "7.2.9-arch1-1",
    "os": {"id": "arch", "name": "Arch Linux", "pretty_name": "Arch Linux"}, "boot_at": now - (4 * 60 + 8) * minute,
    "resumed_at": None, "clock_changed_at": None, "binaries": {}, "counters": {"spawns_total": 0, "writes_total": 0},
    "engines": []}))
audio = json.loads((fixtures / "audio.json").read_text())
def stream(id, app, media, icon, volume):
    return {"id": id, "rev": now + int(id), "app_name": app, "media_name": media, "icon_name": icon,
            "node_name": app, "volume_percent": volume, "muted": False}
audio["streams"] = [stream("41", "Spotify", "Resonance", "spotify", 72),
                    stream("42", "Brave", "Night drive · synthwave mix", "brave-browser", 45),
                    stream("43", "Discord", "", "discord", 100)]
audio["sink"]["volume_percent"] = 64
(fixtures / "audio.json").write_text(json.dumps(audio))
network = json.loads((fixtures / "network.json").read_text())
network["wifi"]["scanning"] = True
second = network["access_points"][1]
network["wifi"]["secret_request"] = {"id": "r1", "ap_id": second["id"], "ssid": second["ssid"], "reason": "new",
                                     "expires_at": now + 10 * minute}
(fixtures / "network.json").write_text(json.dumps(network))
bluetooth = json.loads((fixtures / "bluetooth.json").read_text())
stranger = bluetooth["devices"][1]
bluetooth["pairing"] = {"id": "p1", "device_id": stranger["id"], "device_name": stranger["name"], "kind": "confirm",
                        "passkey": "482913", "expires_at": now + 10 * minute}
bluetooth["adapter"]["discovering"] = True
(fixtures / "bluetooth.json").write_text(json.dumps(bluetooth))
PY
replay_serve "$fixtures"
sleep 2

qs_ipc call sidebarRight open
until_true 5 "the sidebar's layer" layer_up "$layer" || failed "no $layer layer: the override did not open"
grep -n "sidebar_right:" "$logs/qs.log" && failed "the log names a failed sidebar_right override"
sleep 1.5
area=$(geometry "$layer")
note "the sidebar's layer is $area"
shot sidebar-notifications "$area"

wtype -k Next
sleep 1
shot sidebar-audio "$area"
wtype -k Prior
sleep 0.5

# The tiles' centres: the window is 470 px at the right edge under the 40 px rail; the card is 5 px in,
# its content 16 px in, the toggles 20 px under the 40 px header, 64 px tiles 8 px apart, centred.
right_click 1505 153 || failed "the right click on the network tile did not run"
sleep 1
shot sidebar-wifi "$area"
wtype -k Escape
sleep 0.6
layer_up "$layer" || failed "Esc closed the sidebar instead of the dialog"

right_click 1577 153 || failed "the right click on the Bluetooth tile did not run"
sleep 1
shot sidebar-bluetooth "$area"
wtype -k Escape
sleep 0.6

# The Recorder group's unfold button, the third group's, where the notifications crop shows it.
pointer click 1865 581 || failed "the click on the Recorder group's unfold button did not run"
sleep 0.8
shot sidebar-unfolded "$area"

theme_warnings || failed "the theme's files logged the lines above"
replay_stop
sleep 4
shot sidebar-axon-down "$area"
replay_start "$fixtures"
sleep 6
shot sidebar-axon-back "$area"
qs_ipc call sidebarRight close
until_true 5 "closed" layer_gone "$layer" || failed "IPC did not close the sidebar"
theme_warnings || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
