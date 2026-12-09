# The OSD, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>: the OsdMedia
# board's four states (volume, brightness, muted, the protection's plate) cropped as the board crops them
# (screen x 1456-1920, y 1040-1200), then the volume with axon stopped, stale. Each state is a new replay
# serving osd_at a few seconds ahead, so the OSD is up from the reconnect until then, and must go after.
# The override must load (no warning from this theme's files). The crops are copied to the folder the
# first argument names.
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
crop=464x160+1456+1040
layer=iris:osd

osd_state() { # <shot name> <python statements on audio> <python statements on brightness>
    fixtures_for_monitor "$fixtures"
    fixture_set "$fixtures" audio "$2"
    fixture_set "$fixtures" brightness "$3"
    replay_serve "$fixtures"
    until_true 10 "the OSD of $1" layer_up "$layer" || failed "no OSD for $1"
    sleep 0.8
    shot "osd-$1" "$crop"
    until_true 15 "the OSD of $1 gone" layer_gone "$layer" || failed "the OSD of $1 stayed"
}

osd_state volume 'data["osd_at"] = now + 3000; data["sink"]["volume_percent"] = 64' 'pass'
osd_state brightness 'pass' 'data["outputs"][0]["osd_at"] = now + 3000; data["outputs"][0]["percent"] = 80.0; data["outputs"][0]["raw"] = 31030'
osd_state muted 'data["osd_at"] = now + 3000; data["sink"]["volume_percent"] = 64; data["sink"]["muted"] = True' 'pass'
osd_state protection 'data["osd_at"] = now + 3000; data["sink"]["volume_percent"] = 64; data["protection"] = {"enabled": True, "last_trigger": {"reason": "max_step", "at": now + 3000}}' 'pass'
theme_warnings || failed "the theme's files logged the lines above"

fixtures_for_monitor "$fixtures"
fixture_set "$fixtures" audio 'data["osd_at"] = now + 15000; data["sink"]["volume_percent"] = 64'
replay_serve "$fixtures"
until_true 10 "the volume OSD" layer_up "$layer" || failed "no OSD before the stop"
replay_stop
sleep 3.5
shot osd-axon-down "$crop"
replay_start "$fixtures"
theme_warnings || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
