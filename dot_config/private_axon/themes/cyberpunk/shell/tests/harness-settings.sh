# The settings window under the cyberpunk theme, a driver for iris's tools/harness/run.sh --theme cyberpunk
# <this theme folder> <this file> <shots folder>: the slot is iris's own window with this theme's pieces
# (SettingsWindow.qml), so this runs iris's driver (tools/harness/surfaces/settings_window.sh) with this
# theme's rail, checks that the files that draw it (SettingsWindow.qml, Skin.qml, controls/ and kit/)
# logged nothing to the shell's log, and copies the crops to the folder the first argument names as
# settings-*.png.
shots=${1:?the folder for the crops}
HARNESS_CROPS=$(mktemp -d "$out/crops.XXXX")
# The rail's page buttons in this theme's pieces (SettingsWindow.qml): under the 44 px title bar the rail
# starts 8 px in and 13 px down, the Config file button is 40 px tall, the tabs start 35 px under it and
# are 42 px tall each; a click 30 px in, on the icon, picks one.
page_button() { echo $((x + 8 + 30)) $((y + 44 + 13 + 40 + 35 + $1 * 42 + 21)); }
# shellcheck source=/dev/null
source "$repo/tools/harness/surfaces/settings_window.sh"
if grep -nE "themes/cyberpunk/shell/(SettingsWindow.qml|Skin.qml|controls/|kit/)" "$logs/qs.log"; then
    note "FAILED: the theme's files logged the lines above"
    exit 1
fi
for crop in "$HARNESS_CROPS"/iris-*.png; do
    base=$(basename "$crop" .png)
    base=${base#iris-}
    base=${base#page-[0-9]-}
    cp "$crop" "$shots/settings-$base.png"
done
