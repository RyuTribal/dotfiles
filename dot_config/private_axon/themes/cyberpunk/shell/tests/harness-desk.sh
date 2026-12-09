# The desk under the windows, a driver for iris's tools/harness/run.sh --theme cyberpunk <this theme
# folder>: the background override loaded (its window up, no failed-override report), the clock plate on
# the wallpaper, and the four cut screen corners; crops of the whole screen, the clock and each corner
# (the corners also at 6x) are copied to the folder the first argument names.
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"
until_true 10 "the background's layer" layer_up iris:background || failed "no iris:background layer"
until_true 10 "the corners' layer" layer_up iris:screen_corners || failed "no iris:screen_corners layer"
sleep 3
! grep -n "A theme surface failed\|themes/cyberpunk" "$logs/qs.log" || failed "the theme's files logged the lines above"
shot desk 1920x1200+0+0
shot desk-clock 760x420+580+390
shot desk-corner-tl 40x40+0+0
shot desk-corner-br 40x40+1880+1160
for corner in tl br; do magick "$out/desk-corner-$corner.png" -filter point -resize 600% "$out/desk-corner-$corner-6x.png"; done
cp "$out"/*.png "$shots/"
