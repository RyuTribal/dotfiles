# The system toasts, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme folder>: a
# good reload (a blank line added to shell.qml) shows the quiet toast, a broken one (a stray brace) the
# danger plate with Quickshell's error, and a config.json that is not an object the config plate. Crops of
# each, top centre, are copied to the folder the first argument names.
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
sleep 2
mkdir -p "$XDG_CONFIG_HOME/iris"
echo '[]' > "$XDG_CONFIG_HOME/iris/config.json"
until_true 10 "the config plate" layer_up iris:config_error_toast || failed "no iris:config_error_toast layer"
sleep 0.6
shot dialogs-config 900x200+510+0
echo '{}' > "$XDG_CONFIG_HOME/iris/config.json"
until_true 10 "the config plate gone" layer_gone iris:config_error_toast || failed "the config plate stayed after the fix"
printf '\n' >> "$tree/shell.qml"
until_true 10 "the toast after a good reload" layer_up iris:reload_popup || failed "no toast after a good reload"
# The quiet toast holds one second, so three crops across it.
for step in 1 2 3; do
    sleep 0.2
    shot "dialogs-reloaded-$step" 900x200+510+0
done
until_true 10 "the first toast gone" layer_gone iris:reload_popup || failed "the quiet toast stayed"
printf '}\n' >> "$tree/shell.qml"
until_true 10 "the failed reload in the log" grep -q 'Failed to load configuration' "$logs/qs.log" || failed "the broken reload was not logged"
until_true 10 "the toast after a failed reload" layer_up iris:reload_popup || failed "no toast after a failed reload"
sleep 0.6
shot dialogs-reload-failed 900x200+510+0
! grep -n "themes/cyberpunk" "$logs/qs.log" || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
