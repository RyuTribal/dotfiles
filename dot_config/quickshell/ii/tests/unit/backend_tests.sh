#!/usr/bin/env bash
# Runs the axon client's QML tests: bash tests/unit/backend_tests.sh
#
# The name must not start with run_: chezmoi runs a run_ file as a script on every apply instead of
# deploying it.
#
# tst_backend.qml needs nothing. tst_backend_connection.qml loads services/Backend.qml in place
# against the stand-in Quickshell modules in fakes/. tst_backend_behaviour.qml needs BackendTopic.qml
# and BackendList.qml to see a stand-in Backend singleton. They name it as a sibling, which Qt only
# resolves through a qmldir in their own directory: qs writes one for every directory it loads, and
# qmltestrunner does not. So this copies the two files and backend.js next to fakes/Backend.qml in a
# temporary module, ShellUnderTest, each run. tst_system_clients.qml loads SystemInfo.qml and
# DateTime.qml from the same module; DateTime's Config comes from fakes/qs/modules/common.
# tst_config_error_toast.qml loads ConfigErrorToast.qml from the same module, with the same Config.
# tst_favicon_cache.qml loads FaviconCache.qml from it too, over fakes/Quickshell/Io/Process.qml.
# tst_resource_usage.qml loads ResourceUsage.qml from the same module.
# tst_sweep_service.qml loads Sweep.qml from it as SweepService, a copy without its `pragma Singleton`
# line, so each test makes its own instance; sweep.js sits beside it. tst_sweep.qml needs nothing.
# tst_nerd_glyphs.qml loads NerdGlyphs.qml from it as NerdGlyphsService in the same way, over
# fakes/Quickshell/Io/Process.qml and StdioCollector.qml, with the real Fuzzy and Levendist of the
# functions module below.
# tst_notifications_service.qml loads Notifications.qml as NotificationsService the same way, beside
# notifications.js, over fakes/qs/GlobalStates.qml and the iconPath of fakes/Quickshell/Quickshell.qml.
# tst_notifications.qml tests notifications.js by its relative path and needs nothing.
# tst_claude_usage.qml loads ClaudeUsage.qml as ClaudeUsageService the same way, beside claude.js and fakes/Translation.qml.
# tst_power_service.qml loads Battery.qml, Power.qml and Idle.qml as BatteryService, PowerService and
# IdleService the same way, beside power.js. tst_power.qml tests power.js by its relative path and needs
# nothing.
# tst_audio_service.qml loads Audio.qml as AudioService the same way, beside audio.js, backend.js and the
# OsdDeadline.qml and osd.js it keeps the OSD with, with Config.options.osd.timeout from
# fakes/qs/modules/common. tst_audio.qml tests audio.js by its relative path and needs nothing.
# tst_brightness_service.qml loads Brightness.qml as BrightnessService the same way, beside
# BrightnessOutput.qml, brightness.js, OsdDeadline.qml and osd.js, with the stand-in Hypr singleton of
# fakes/brightness. tst_brightness.qml and tst_osd.qml test brightness.js and osd.js by their relative
# paths and need nothing.
# tst_hyprsunset_service.qml loads Hyprsunset.qml as HyprsunsetService the same way, beside backend.js.
# tst_mpris_controller.qml loads MprisController.qml as MprisControllerService the same way, beside
# backend.js. tst_network_service.qml loads Network.qml as NetworkService the same way, beside
# backend.js. tst_bluetooth_service.qml loads BluetoothStatus.qml as BluetoothStatusService the same
# way, beside backend.js.
# tst_clipboard_service.qml loads Clipboard.qml as ClipboardService the same way, beside clipboard.js and
# backend.js. tst_clipboard_views.qml and tst_search_matcher.qml run over their own import root,
# clipboard_root below; the views read the real Clipboard singleton.
# The calendar suites run over calendar_root, described where it is built.
# tst_config.qml tests the real modules/common/Config.qml, so it gets its own module, ConfigUnderTest:
# Config.qml sits there beside fakes/Directories.qml, over the stand-in FileView of fakes/Quickshell/Io.

set -euo pipefail

if [ -z "${AXON_QML_TESTS_PRIVATE_BUS:-}" ]; then
    if ! command -v dbus-run-session > /dev/null; then
        echo "backend_tests.sh: dbus-run-session is missing; not running the suites on the desktop's session bus" >&2
        exit 1
    fi
    if ! command -v setsid > /dev/null; then
        echo "backend_tests.sh: setsid is missing; not starting a private bus that could outlive the run" >&2
        exit 1
    fi
    bus_dir="$(mktemp -d)"
    bus_group=""
    end_private_bus() {
        if [ -n "$bus_group" ]; then
            kill -TERM -- "-$bus_group" 2> /dev/null || true
        fi
        rm -rf "$bus_dir"
    }
    trap end_private_bus EXIT
    trap 'exit 143' TERM
    trap 'exit 130' INT
    cat > "$bus_dir/session.conf" <<EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN"
 "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:dir=$bus_dir</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow receive_sender="*"/>
    <allow own="*"/>
    <allow user="*"/>
  </policy>
</busconfig>
EOF
    outer_bus="${DBUS_SESSION_BUS_ADDRESS:-unix:path=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/bus}"
    AXON_QML_TESTS_PRIVATE_BUS="$bus_dir" AXON_QML_TESTS_OUTER_BUS="$outer_bus" \
        setsid dbus-run-session --config-file="$bus_dir/session.conf" -- bash "$0" "$@" &
    bus_pid=$!
    bus_group=$bus_pid
    bus_status=0
    wait "$bus_pid" || bus_status=$?
    bus_group=""
    exit "$bus_status"
fi
case "${DBUS_SESSION_BUS_ADDRESS:-}" in
"unix:path=$AXON_QML_TESTS_PRIVATE_BUS/"*) ;;
*)
    echo "backend_tests.sh: the session bus is not the private one (${DBUS_SESSION_BUS_ADDRESS:-unset}); stopping" >&2
    exit 1
    ;;
esac
if [ "$DBUS_SESSION_BUS_ADDRESS" = "$AXON_QML_TESTS_OUTER_BUS" ]; then
    echo "backend_tests.sh: the private bus is the desktop's; stopping" >&2
    exit 1
fi

here="$(cd "$(dirname "$0")" && pwd)"
services="$here/../../services"
imports="$(mktemp -d)"
trap 'rm -rf "$imports"' EXIT

module="$imports/ShellUnderTest"
mkdir "$module"
cp "$services/BackendTopic.qml" "$services/BackendList.qml" "$services/SystemInfo.qml" "$services/DateTime.qml" \
    "$services/FaviconCache.qml" "$services/ResourceUsage.qml" "$services/backend.js" \
    "$services/sweep.js" "$services/claude.js" "$services/notifications.js" "$services/power.js" \
    "$services/audio.js" "$services/osd.js" "$services/OsdDeadline.qml" "$services/brightness.js" \
    "$services/BrightnessOutput.qml" "$services/clipboard.js" "$here/../../ConfigErrorToast.qml" "$module/"
cp "$here/fakes/Backend.qml" "$here/fakes/Translation.qml" "$here/fakes/brightness/Hypr.qml" "$module/"
grep -v '^pragma Singleton$' "$services/Sweep.qml" > "$module/SweepService.qml"
grep -v '^pragma Singleton$' "$services/Notifications.qml" > "$module/NotificationsService.qml"
grep -v '^pragma Singleton$' "$services/NerdGlyphs.qml" > "$module/NerdGlyphsService.qml"
grep -v '^pragma Singleton$' "$services/ClaudeUsage.qml" > "$module/ClaudeUsageService.qml"
grep -v '^pragma Singleton$' "$services/Battery.qml" > "$module/BatteryService.qml"
grep -v '^pragma Singleton$' "$services/Power.qml" > "$module/PowerService.qml"
grep -v '^pragma Singleton$' "$services/Idle.qml" > "$module/IdleService.qml"
grep -v '^pragma Singleton$' "$services/Audio.qml" > "$module/AudioService.qml"
grep -v '^pragma Singleton$' "$services/Brightness.qml" > "$module/BrightnessService.qml"
grep -v '^pragma Singleton$' "$services/Hyprsunset.qml" > "$module/HyprsunsetService.qml"
grep -v '^pragma Singleton$' "$services/MprisController.qml" > "$module/MprisControllerService.qml"
grep -v '^pragma Singleton$' "$services/Network.qml" > "$module/NetworkService.qml"
grep -v '^pragma Singleton$' "$services/BluetoothStatus.qml" > "$module/BluetoothStatusService.qml"
grep -v '^pragma Singleton$' "$services/Clipboard.qml" > "$module/ClipboardService.qml"
cat > "$module/qmldir" <<'EOF'
module ShellUnderTest
singleton Backend 1.0 Backend.qml
BackendTopic 1.0 BackendTopic.qml
BackendList 1.0 BackendList.qml
ConfigErrorToast 1.0 ConfigErrorToast.qml
singleton SystemInfo 1.0 SystemInfo.qml
singleton DateTime 1.0 DateTime.qml
singleton FaviconCache 1.0 FaviconCache.qml
singleton ResourceUsage 1.0 ResourceUsage.qml
SweepService 1.0 SweepService.qml
NotificationsService 1.0 NotificationsService.qml
NerdGlyphsService 1.0 NerdGlyphsService.qml
ClaudeUsageService 1.0 ClaudeUsageService.qml
BatteryService 1.0 BatteryService.qml
PowerService 1.0 PowerService.qml
IdleService 1.0 IdleService.qml
AudioService 1.0 AudioService.qml
OsdDeadline 1.0 OsdDeadline.qml
BrightnessOutput 1.0 BrightnessOutput.qml
BrightnessService 1.0 BrightnessService.qml
HyprsunsetService 1.0 HyprsunsetService.qml
MprisControllerService 1.0 MprisControllerService.qml
NetworkService 1.0 NetworkService.qml
BluetoothStatusService 1.0 BluetoothStatusService.qml
ClipboardService 1.0 ClipboardService.qml
singleton Hypr 1.0 Hypr.qml
singleton Translation 1.0 Translation.qml
EOF

config_module="$imports/ConfigUnderTest"
mkdir "$config_module"
cp "$here/../../modules/common/Config.qml" "$here/fakes/Directories.qml" "$config_module/"
cat > "$config_module/qmldir" <<'EOF'
module ConfigUnderTest
singleton Config 1.0 Config.qml
singleton Directories 1.0 Directories.qml
EOF

# tst_spin_box.qml loads the real StyledSpinBox.qml and StyledTextInput.qml from SpinBoxUnderTest, beside
# fakes/spinbox/MaterialSymbol.qml, with the real ColorUtils.qml as qs.modules.common.functions and
# Appearance from fakes/qs/modules/common. The real Fuzzy.qml and Levendist.qml join ColorUtils there for
# NerdGlyphsService.
spinbox_module="$imports/SpinBoxUnderTest"
mkdir "$spinbox_module"
cp "$here/../../modules/common/widgets/StyledSpinBox.qml" "$here/../../modules/common/widgets/StyledTextInput.qml" \
    "$here/fakes/spinbox/MaterialSymbol.qml" "$spinbox_module/"
cat > "$spinbox_module/qmldir" <<'EOF'
module SpinBoxUnderTest
StyledSpinBox 1.0 StyledSpinBox.qml
StyledTextInput 1.0 StyledTextInput.qml
MaterialSymbol 1.0 MaterialSymbol.qml
EOF
functions_module="$imports/qs/modules/common/functions"
mkdir -p "$functions_module"
functions="$here/../../modules/common/functions"
cp "$functions/ColorUtils.qml" "$functions/Fuzzy.qml" "$functions/fuzzysort.js" "$functions/Levendist.qml" \
    "$functions/levendist.js" "$functions_module/"
cat > "$functions_module/qmldir" <<'EOF'
module qs.modules.common.functions
singleton ColorUtils 1.0 ColorUtils.qml
singleton Fuzzy 1.0 Fuzzy.qml
singleton Levendist 1.0 Levendist.qml
EOF

# tst_backend_spin_box.qml loads the real modules/settings/BackendSpinBox.qml as qs.modules.settings, beside
# the real FollowedWrites.qml it writes through, under the names it imports: the real ConfigSpinBox.qml and the widgets it is built from as
# qs.modules.common.widgets, beside fakes/spinbox/MaterialSymbol.qml, and the real AxonConfig.qml and
# BackendTopic.qml as qs.services, beside fakes/Backend.qml. Appearance comes from fakes/qs/modules/common
# and ColorUtils from the functions module above.
# tst_backend_slider.qml loads the real BackendSlider.qml and the real StyledSlider.qml it is built on from
# the same widgets module, beside the real StyledToolTip and StyledText. StyledSlider imports
# Quickshell.Widgets, which only the qs binary can load, so fakes/Quickshell/Widgets stands in for it (it
# uses none of its types); Appearance comes from fakes/qs/modules/common and qs.services from below.
widgets="$here/../../modules/common/widgets"
widgets_module="$imports/qs/modules/common/widgets"
mkdir "$widgets_module"
cp "$widgets/ConfigSpinBox.qml" "$widgets/StyledSpinBox.qml" "$widgets/StyledTextInput.qml" "$widgets/StyledText.qml" \
    "$widgets/OptionalMaterialSymbol.qml" "$widgets/StyledRectangularShadow.qml" "$widgets/StyledToolTip.qml" \
    "$widgets/StyledSlider.qml" "$widgets/BackendSlider.qml" "$here/fakes/spinbox/MaterialSymbol.qml" \
    "$here/fakes/knobs/ConfigSwitch.qml" "$here/fakes/knobs/ConfigSelectionArray.qml" \
    "$here/fakes/knobs/MaterialTextField.qml" "$here/fakes/progress/StyledProgressBar.qml" "$widgets_module/"
cat > "$widgets_module/qmldir" <<'EOF'
module qs.modules.common.widgets
ConfigSpinBox 1.0 ConfigSpinBox.qml
StyledSpinBox 1.0 StyledSpinBox.qml
StyledTextInput 1.0 StyledTextInput.qml
StyledText 1.0 StyledText.qml
OptionalMaterialSymbol 1.0 OptionalMaterialSymbol.qml
StyledRectangularShadow 1.0 StyledRectangularShadow.qml
StyledToolTip 1.0 StyledToolTip.qml
StyledSlider 1.0 StyledSlider.qml
BackendSlider 1.0 BackendSlider.qml
MaterialSymbol 1.0 MaterialSymbol.qml
ConfigSwitch 1.0 ConfigSwitch.qml
ConfigSelectionArray 1.0 ConfigSelectionArray.qml
MaterialTextField 1.0 MaterialTextField.qml
StyledProgressBar 1.0 StyledProgressBar.qml
EOF
services_module="$imports/qs/services"
mkdir "$services_module"
cp "$services/AxonConfig.qml" "$services/BackendTopic.qml" "$services/BackendList.qml" "$services/Sweep.qml" \
    "$services/Theme.qml" "$services/Wallpapers.qml" "$services/ClaudeUsage.qml" "$services/backend.js" \
    "$services/sweep.js" "$services/claude.js" "$here/fakes/Backend.qml" "$services_module/"
cat > "$services_module/qmldir" <<'EOF'
module qs.services
singleton Backend 1.0 Backend.qml
singleton AxonConfig 1.0 AxonConfig.qml
singleton ClaudeUsage 1.0 ClaudeUsage.qml
singleton Sweep 1.0 Sweep.qml
singleton Theme 1.0 Theme.qml
singleton Wallpapers 1.0 Wallpapers.qml
BackendTopic 1.0 BackendTopic.qml
BackendList 1.0 BackendList.qml
EOF
settings_module="$imports/qs/modules/settings"
mkdir "$settings_module"
cp "$here/../../modules/settings/BackendSpinBox.qml" "$here/../../modules/settings/ThemeKnobControl.qml" \
    "$here/../../modules/settings/FollowedWrites.qml" "$settings_module/"
cat > "$settings_module/qmldir" <<'EOF'
module qs.modules.settings
BackendSpinBox 1.0 BackendSpinBox.qml
FollowedWrites 1.0 FollowedWrites.qml
ThemeKnobControl 1.0 ThemeKnobControl.qml
EOF

# tst_sweep_panel.qml and tst_sweep_panel_toggle.qml load the real SweepPanel.qml from
# SweepPanelUnderTest. The panel finds the real services/Sweep.qml as the Sweep singleton of the
# qs.services module above, over the same stand-in Backend, and the Quickshell types it is built from in
# fakes/Quickshell.
panel_module="$imports/SweepPanelUnderTest"
mkdir "$panel_module"
cp "$here/../../SweepPanel.qml" "$panel_module/"
cat > "$panel_module/qmldir" <<'EOF'
module SweepPanelUnderTest
SweepPanel 1.0 SweepPanel.qml
EOF

# tst_claude_panel.qml loads the real modules/topMenu/ClaudePanel.qml as qs.modules.topMenu, where its
# "../../services/claude.js" import reaches claude.js in the qs.services module above. The panel reads
# the real services/ClaudeUsage.qml, the ClaudeUsage singleton there, over the stand-in Backend;
# Translation comes from fakes/qs and StyledProgressBar from fakes/progress, in the widgets module above.
# Its FittedText and RowLabel are the real files beside it.
top_menu_module="$imports/qs/modules/topMenu"
mkdir "$top_menu_module"
cp "$here/../../modules/topMenu/ClaudePanel.qml" "$here/../../modules/topMenu/FittedText.qml" \
    "$here/../../modules/topMenu/RowLabel.qml" "$top_menu_module/"
cat > "$top_menu_module/qmldir" <<'EOF'
module qs.modules.topMenu
ClaudePanel 1.0 ClaudePanel.qml
FittedText 1.0 FittedText.qml
RowLabel 1.0 RowLabel.qml
EOF

# tst_claude_indicator.qml loads the real modules/bar/ClaudeIndicator.qml as qs.modules.bar, beside the
# stand-in StyledPopup of fakes/bar, which lays the popup's content out in place. Its claude.js import
# reaches the qs.services module above, as ClaudePanel's does; the real StyledToolTip and StyledText come
# from the widgets module above, MaterialSymbol from fakes/spinbox, GlobalStates from fakes/qs.
bar_module="$imports/qs/modules/bar"
mkdir "$bar_module"
cp "$here/../../modules/bar/ClaudeIndicator.qml" "$here/fakes/bar/StyledPopup.qml" "$bar_module/"
cat > "$bar_module/qmldir" <<'EOF'
module qs.modules.bar
ClaudeIndicator 1.0 ClaudeIndicator.qml
StyledPopup 1.0 StyledPopup.qml
EOF

# tst_theme.qml loads the real services/Theme.qml as the Theme singleton of the qs.services module above,
# over the stand-in Backend, the stand-in FileView of fakes/Quickshell/Io and the Appearance and Directories
# of fakes/qs/modules/common, into which it writes the colours. For the hover colours it also loads the real
# modules/common/Appearance.qml from AppearanceUnderTest, beside fakes/appearance/Config.qml (the keys
# Appearance reads), with the stand-in ColorQuantizer of fakes/Quickshell and the real ColorUtils above.
appearance_module="$imports/AppearanceUnderTest"
mkdir "$appearance_module"
cp "$here/../../modules/common/Appearance.qml" "$here/fakes/appearance/Config.qml" "$appearance_module/"
cat > "$appearance_module/qmldir" <<'EOF'
module AppearanceUnderTest
singleton Appearance 1.0 Appearance.qml
singleton Config 1.0 Config.qml
EOF

# tst_wallpapers.qml loads the real services/Wallpapers.qml as the Wallpapers singleton of the qs.services
# module above, with GlobalStates from fakes/qs, the real modules/settings/ThemeKnobControl.qml from the
# qs.modules.settings module above, over the stand-in ConfigSwitch, ConfigSelectionArray and
# MaterialTextField of fakes/knobs, and the real modules/wallpaperSelector/WallpaperTile.qml from
# qs.modules.wallpaperSelector, with the real StyledRectangularShadow of the widgets module above. It
# imports services/theme.js by relative path.
selector_module="$imports/qs/modules/wallpaperSelector"
mkdir "$selector_module"
cp "$here/../../modules/wallpaperSelector/WallpaperTile.qml" "$selector_module/"
cat > "$selector_module/qmldir" <<'EOF'
module qs.modules.wallpaperSelector
WallpaperTile 1.0 WallpaperTile.qml
EOF

# tst_notification_list.qml loads the real NotificationListView.qml, StyledListView.qml and
# NotificationGroup.qml as qs.modules.common.widgets over the real services/Notifications.qml as
# qs.services, fed `notify` frames through the stand-in Backend. Those names clash with the modules
# above, so it runs over its own import root, which holds every module it needs. Its Appearance and
# Config are fakes/notifications' (the real animation durations), its ScriptModel the keyed one there,
# and the widgets that need Hyprland, Quickshell.Widgets or effects are the stand-ins there; DragManager,
# StyledScrollBar and StyledText are real.
list_root="$imports/notification-list"
mkdir -p "$list_root/Quickshell/Wayland" "$list_root/qs/modules/common/functions" "$list_root/qs/modules/common/widgets" \
    "$list_root/qs/services" "$list_root/qs/modules/notificationPopup"
cp "$here/fakes/Quickshell/Quickshell.qml" "$here/fakes/Quickshell/Singleton.qml" "$here/fakes/Quickshell/Scope.qml" \
    "$here/fakes/notifications/ScriptModel.qml" "$here/fakes/notifications/PanelWindow.qml" \
    "$here/fakes/notifications/PanelAnchors.qml" "$here/fakes/notifications/Region.qml" "$list_root/Quickshell/"
cat > "$list_root/Quickshell/qmldir" <<'EOF'
module Quickshell
singleton Quickshell 1.0 Quickshell.qml
Singleton 1.0 Singleton.qml
Scope 1.0 Scope.qml
ScriptModel 1.0 ScriptModel.qml
PanelWindow 1.0 PanelWindow.qml
PanelAnchors 1.0 PanelAnchors.qml
Region 1.0 Region.qml
EOF
cp "$here/fakes/notifications/WlrLayer.qml" "$list_root/Quickshell/Wayland/"
printf 'module Quickshell.Wayland\nWlrLayer 1.0 WlrLayer.qml\n' > "$list_root/Quickshell/Wayland/qmldir"
popup_qml="$here/../../modules/notificationPopup/NotificationPopup.qml"
popup_copy="$list_root/qs/modules/notificationPopup/NotificationPopup.qml"
grep -vE '^[[:space:]]*WlrLayershell\.' "$popup_qml" > "$popup_copy"
layershell_lines=$(($(wc -l < "$popup_qml") - $(wc -l < "$popup_copy")))
if [ "$layershell_lines" -ne 2 ]; then
    echo "NotificationPopup.qml: expected 2 WlrLayershell lines to leave out, found $layershell_lines" >&2
    exit 1
fi
cat > "$list_root/qs/modules/notificationPopup/qmldir" <<'EOF'
module qs.modules.notificationPopup
NotificationPopup 1.0 NotificationPopup.qml
EOF
cp "$here/fakes/qs/GlobalStates.qml" "$here/fakes/Translation.qml" "$list_root/qs/"
cat > "$list_root/qs/qmldir" <<'EOF'
module qs
singleton GlobalStates 1.0 GlobalStates.qml
singleton Translation 1.0 Translation.qml
EOF
cp "$here/fakes/notifications/Appearance.qml" "$here/fakes/notifications/Config.qml" "$list_root/qs/modules/common/"
cat > "$list_root/qs/modules/common/qmldir" <<'EOF'
module qs.modules.common
singleton Appearance 1.0 Appearance.qml
singleton Config 1.0 Config.qml
EOF
cp "$functions/ColorUtils.qml" "$list_root/qs/modules/common/functions/"
cat > "$list_root/qs/modules/common/functions/qmldir" <<'EOF'
module qs.modules.common.functions
singleton ColorUtils 1.0 ColorUtils.qml
EOF
cp "$services/Notifications.qml" "$services/notifications.js" "$services/backend.js" "$services/BackendTopic.qml" \
    "$here/fakes/Backend.qml" "$here/fakes/brightness/Hypr.qml" "$list_root/qs/services/"
cat > "$list_root/qs/services/qmldir" <<'EOF'
module qs.services
singleton Backend 1.0 Backend.qml
singleton Notifications 1.0 Notifications.qml
singleton Hypr 1.0 Hypr.qml
BackendTopic 1.0 BackendTopic.qml
EOF
cp "$widgets/NotificationListView.qml" "$widgets/StyledListView.qml" "$widgets/NotificationGroup.qml" \
    "$widgets/notification_utils.js" "$widgets/DragManager.qml" "$widgets/StyledScrollBar.qml" "$widgets/StyledText.qml" \
    "$here/fakes/notifications/NotificationItem.qml" "$here/fakes/notifications/NotificationAppIcon.qml" \
    "$here/fakes/notifications/NotificationGroupExpandButton.qml" "$here/fakes/notifications/StyledRectangularShadow.qml" \
    "$here/fakes/notifications/StyledToolTip.qml" "$list_root/qs/modules/common/widgets/"
cat > "$list_root/qs/modules/common/widgets/qmldir" <<'EOF'
module qs.modules.common.widgets
NotificationListView 1.0 NotificationListView.qml
StyledListView 1.0 StyledListView.qml
NotificationGroup 1.0 NotificationGroup.qml
DragManager 1.0 DragManager.qml
StyledScrollBar 1.0 StyledScrollBar.qml
StyledText 1.0 StyledText.qml
NotificationItem 1.0 NotificationItem.qml
NotificationAppIcon 1.0 NotificationAppIcon.qml
NotificationGroupExpandButton 1.0 NotificationGroupExpandButton.qml
StyledRectangularShadow 1.0 StyledRectangularShadow.qml
StyledToolTip 1.0 StyledToolTip.qml
EOF

# tst_network_views.qml loads the real WifiDialog.qml, WifiNetworkItem.qml and NetworkToggle.qml from
# NetworkViewsUnderTest over the real services/Network.qml as the Network singleton of qs.services,
# fed `network` frames through the stand-in Backend. The views import Network, Config, Appearance and
# the dialog widgets by name, so it runs over its own import root, as tst_notification_list.qml does.
# The widgets are the stand-ins of fakes/network, MaterialSymbol, MaterialTextField and StyledToolTip
# the ones of fakes/spinbox, fakes/knobs and fakes/notifications; QuickToggleButton stands beside the
# toggle, which finds it in its own directory. Quickshell is fakes/network's, whose execDetached only
# records; its ScriptModel is fakes/scriptmodel's, with the real model's update rules, under the dialog's
# RowModel, the real services/RowModel.qml. The modules the toggle imports and does not use hold only
# fakes/network/Unused.qml.
views_root="$imports/network-views"
mkdir -p "$views_root/Quickshell/Io" "$views_root/Quickshell/Hyprland" "$views_root/qs/modules/common/functions" \
    "$views_root/qs/modules/common/widgets" "$views_root/qs/modules/sidebarRight" "$views_root/qs/services" \
    "$views_root/NetworkViewsUnderTest"
cp "$here/fakes/network/Quickshell.qml" "$here/fakes/Quickshell/Singleton.qml" "$here/fakes/scriptmodel/ScriptModel.qml" \
    "$views_root/Quickshell/"
cat > "$views_root/Quickshell/qmldir" <<'EOF'
module Quickshell
singleton Quickshell 1.0 Quickshell.qml
Singleton 1.0 Singleton.qml
ScriptModel 1.0 ScriptModel.qml
EOF
for unused in Quickshell/Io Quickshell/Hyprland qs/modules/common/functions qs/modules/sidebarRight; do
    cp "$here/fakes/network/Unused.qml" "$views_root/$unused/"
    printf 'module %s\nUnused 1.0 Unused.qml\n' "$(echo "$unused" | tr / .)" > "$views_root/$unused/qmldir"
done
cp "$here/fakes/qs/GlobalStates.qml" "$here/fakes/Translation.qml" "$views_root/qs/"
cat > "$views_root/qs/qmldir" <<'EOF'
module qs
singleton GlobalStates 1.0 GlobalStates.qml
singleton Translation 1.0 Translation.qml
EOF
cp "$here/fakes/network/Appearance.qml" "$here/fakes/network/Config.qml" "$views_root/qs/modules/common/"
cat > "$views_root/qs/modules/common/qmldir" <<'EOF'
module qs.modules.common
singleton Appearance 1.0 Appearance.qml
singleton Config 1.0 Config.qml
EOF
cp "$here"/fakes/network/widgets/*.qml "$here/fakes/spinbox/MaterialSymbol.qml" "$here/fakes/knobs/MaterialTextField.qml" \
    "$here/fakes/notifications/StyledToolTip.qml" "$views_root/qs/modules/common/widgets/"
cat > "$views_root/qs/modules/common/widgets/qmldir" <<'EOF'
module qs.modules.common.widgets
WindowDialog 1.0 WindowDialog.qml
WindowDialogTitle 1.0 StyledText.qml
WindowDialogSeparator 1.0 Spacer.qml
WindowDialogButtonRow 1.0 Spacer.qml
StyledIndeterminateProgressBar 1.0 Spacer.qml
DialogListItem 1.0 DialogListItem.qml
DialogButton 1.0 DialogButton.qml
StyledText 1.0 StyledText.qml
MaterialSymbol 1.0 MaterialSymbol.qml
MaterialTextField 1.0 MaterialTextField.qml
StyledToolTip 1.0 StyledToolTip.qml
EOF
cp "$services/Network.qml" "$services/BackendTopic.qml" "$services/RowModel.qml" "$services/backend.js" \
    "$here/fakes/Backend.qml" "$views_root/qs/services/"
cat > "$views_root/qs/services/qmldir" <<'EOF'
module qs.services
singleton Backend 1.0 Backend.qml
singleton Network 1.0 Network.qml
BackendTopic 1.0 BackendTopic.qml
RowModel 1.0 RowModel.qml
EOF
network_views="$here/../../modules/sidebarRight"
cp "$network_views/wifiNetworks/WifiDialog.qml" "$network_views/wifiNetworks/WifiNetworkItem.qml" \
    "$network_views/quickToggles/NetworkToggle.qml" "$here/fakes/network/QuickToggleButton.qml" \
    "$views_root/NetworkViewsUnderTest/"
cat > "$views_root/NetworkViewsUnderTest/qmldir" <<'EOF'
module NetworkViewsUnderTest
WifiDialog 1.0 WifiDialog.qml
WifiNetworkItem 1.0 WifiNetworkItem.qml
NetworkToggle 1.0 NetworkToggle.qml
QuickToggleButton 1.0 QuickToggleButton.qml
EOF

# tst_bluetooth_views.qml loads the real BluetoothDialog.qml, BluetoothDeviceItem.qml and
# BluetoothToggle.qml from BluetoothViewsUnderTest over the real services/BluetoothStatus.qml as the
# BluetoothStatus singleton of qs.services, fed `bluetooth` frames through the stand-in Backend, over
# its own import root for the reason tst_network_views.qml has one. Appearance, Config, DialogButton,
# DialogListItem and StyledListView are the stand-ins of fakes/bluetooth; Icons is the real
# modules/common/Icons.qml; WindowDialog and the widgets standing in as a plain row or text are
# fakes/network's, MaterialSymbol, MaterialTextField and StyledToolTip the ones of fakes/spinbox,
# fakes/knobs and fakes/notifications. Quickshell and QuickToggleButton are fakes/network's, whose
# execDetached only records. ScriptModel is fakes/scriptmodel's, which keeps the real model's update
# rules (a moved row keeps the object the model held), and the dialog's RowModel is the real
# services/RowModel.qml over it. The modules the views import and do not use hold only
# fakes/network/Unused.qml.
bluetooth_root="$imports/bluetooth-views"
mkdir -p "$bluetooth_root/Quickshell" "$bluetooth_root/qs/modules/common/widgets" "$bluetooth_root/qs/services" \
    "$bluetooth_root/BluetoothViewsUnderTest"
cp "$here/fakes/network/Quickshell.qml" "$here/fakes/Quickshell/Singleton.qml" "$here/fakes/scriptmodel/ScriptModel.qml" \
    "$bluetooth_root/Quickshell/"
cat > "$bluetooth_root/Quickshell/qmldir" <<'EOF'
module Quickshell
singleton Quickshell 1.0 Quickshell.qml
Singleton 1.0 Singleton.qml
ScriptModel 1.0 ScriptModel.qml
EOF
for unused in Quickshell/Io Quickshell/Wayland Quickshell/Hyprland qs/modules/common/functions; do
    mkdir -p "$bluetooth_root/$unused"
    cp "$here/fakes/network/Unused.qml" "$bluetooth_root/$unused/"
    printf 'module %s\nUnused 1.0 Unused.qml\n' "$(echo "$unused" | tr / .)" > "$bluetooth_root/$unused/qmldir"
done
cp "$here/fakes/qs/GlobalStates.qml" "$here/fakes/Translation.qml" "$bluetooth_root/qs/"
cat > "$bluetooth_root/qs/qmldir" <<'EOF'
module qs
singleton GlobalStates 1.0 GlobalStates.qml
singleton Translation 1.0 Translation.qml
EOF
cp "$here/fakes/bluetooth/Appearance.qml" "$here/fakes/bluetooth/Config.qml" "$here/../../modules/common/Icons.qml" \
    "$bluetooth_root/qs/modules/common/"
cat > "$bluetooth_root/qs/modules/common/qmldir" <<'EOF'
module qs.modules.common
singleton Appearance 1.0 Appearance.qml
singleton Config 1.0 Config.qml
singleton Icons 1.0 Icons.qml
EOF
cp "$here/fakes/network/widgets/WindowDialog.qml" "$here/fakes/network/widgets/Spacer.qml" \
    "$here/fakes/network/widgets/StyledText.qml" "$here"/fakes/bluetooth/widgets/*.qml \
    "$here/fakes/spinbox/MaterialSymbol.qml" "$here/fakes/knobs/MaterialTextField.qml" \
    "$here/fakes/notifications/StyledToolTip.qml" "$bluetooth_root/qs/modules/common/widgets/"
cat > "$bluetooth_root/qs/modules/common/widgets/qmldir" <<'EOF'
module qs.modules.common.widgets
WindowDialog 1.0 WindowDialog.qml
WindowDialogTitle 1.0 StyledText.qml
WindowDialogSeparator 1.0 Spacer.qml
WindowDialogButtonRow 1.0 Spacer.qml
StyledIndeterminateProgressBar 1.0 Spacer.qml
StyledListView 1.0 StyledListView.qml
DialogListItem 1.0 DialogListItem.qml
DialogButton 1.0 DialogButton.qml
StyledText 1.0 StyledText.qml
MaterialSymbol 1.0 MaterialSymbol.qml
MaterialTextField 1.0 MaterialTextField.qml
StyledToolTip 1.0 StyledToolTip.qml
EOF
cp "$services/BluetoothStatus.qml" "$services/BackendTopic.qml" "$services/RowModel.qml" "$services/backend.js" \
    "$here/fakes/Backend.qml" "$bluetooth_root/qs/services/"
cat > "$bluetooth_root/qs/services/qmldir" <<'EOF'
module qs.services
singleton Backend 1.0 Backend.qml
singleton BluetoothStatus 1.0 BluetoothStatus.qml
BackendTopic 1.0 BackendTopic.qml
RowModel 1.0 RowModel.qml
EOF
bluetooth_views="$here/../../modules/sidebarRight"
cp "$bluetooth_views/bluetoothDevices/BluetoothDialog.qml" "$bluetooth_views/bluetoothDevices/BluetoothDeviceItem.qml" \
    "$bluetooth_views/quickToggles/BluetoothToggle.qml" "$here/fakes/network/QuickToggleButton.qml" \
    "$bluetooth_root/BluetoothViewsUnderTest/"
cat > "$bluetooth_root/BluetoothViewsUnderTest/qmldir" <<'EOF'
module BluetoothViewsUnderTest
BluetoothDialog 1.0 BluetoothDialog.qml
BluetoothDeviceItem 1.0 BluetoothDeviceItem.qml
BluetoothToggle 1.0 BluetoothToggle.qml
QuickToggleButton 1.0 QuickToggleButton.qml
EOF

tray_root="$imports/tray"
mkdir -p "$tray_root/Quickshell/Widgets" "$tray_root/qs/modules/common/functions" \
    "$tray_root/qs/modules/common/widgets" "$tray_root/qs/modules/bar" "$tray_root/qs/services" "$tray_root/TrayTestKit"
cp "$here/fakes/tray/Quickshell.qml" "$here/fakes/Quickshell/Singleton.qml" "$here/fakes/scriptmodel/ScriptModel.qml" \
    "$here/fakes/tray/PopupWindow.qml" "$here/fakes/tray/PopupAnchor.qml" "$here/fakes/tray/AnchorBox.qml" \
    "$here/fakes/tray/Edges.qml" "$tray_root/Quickshell/"
cat > "$tray_root/Quickshell/qmldir" <<'EOF'
module Quickshell
singleton Quickshell 1.0 Quickshell.qml
Singleton 1.0 Singleton.qml
ScriptModel 1.0 ScriptModel.qml
PopupWindow 1.0 PopupWindow.qml
PopupAnchor 1.0 PopupAnchor.qml
AnchorBox 1.0 AnchorBox.qml
Edges 1.0 Edges.qml
EOF
cp "$here/fakes/tray/IconImage.qml" "$tray_root/Quickshell/Widgets/"
cat > "$tray_root/Quickshell/Widgets/qmldir" <<'EOF'
module Quickshell.Widgets
IconImage 1.0 IconImage.qml
EOF
cp "$here/fakes/qs/GlobalStates.qml" "$here/fakes/Translation.qml" "$tray_root/qs/"
cat > "$tray_root/qs/qmldir" <<'EOF'
module qs
singleton GlobalStates 1.0 GlobalStates.qml
singleton Translation 1.0 Translation.qml
EOF
cp "$here/fakes/tray/Appearance.qml" "$here/fakes/tray/Config.qml" "$tray_root/qs/modules/common/"
cat > "$tray_root/qs/modules/common/qmldir" <<'EOF'
module qs.modules.common
singleton Appearance 1.0 Appearance.qml
singleton Config 1.0 Config.qml
EOF
cp "$functions/ColorUtils.qml" "$tray_root/qs/modules/common/functions/"
cat > "$tray_root/qs/modules/common/functions/qmldir" <<'EOF'
module qs.modules.common.functions
singleton ColorUtils 1.0 ColorUtils.qml
EOF
cp "$here/fakes/tray/widgets/RippleButton.qml" "$widgets/StyledToolTip.qml" \
    "$here/fakes/spinbox/MaterialSymbol.qml" "$here/fakes/network/widgets/StyledText.qml" \
    "$tray_root/qs/modules/common/widgets/"
cat > "$tray_root/qs/modules/common/widgets/qmldir" <<'EOF'
module qs.modules.common.widgets
RippleButton 1.0 RippleButton.qml
StyledToolTip 1.0 StyledToolTip.qml
MaterialSymbol 1.0 MaterialSymbol.qml
StyledText 1.0 StyledText.qml
EOF
cp "$here/../../modules/bar/SysTray.qml" "$here/../../modules/bar/SysTrayItem.qml" "$here/../../modules/bar/TrayMenu.qml" \
    "$here/fakes/tray/StyledPopup.qml" "$tray_root/qs/modules/bar/"
cat > "$tray_root/qs/modules/bar/qmldir" <<'EOF'
module qs.modules.bar
SysTray 1.0 SysTray.qml
SysTrayItem 1.0 SysTrayItem.qml
TrayMenu 1.0 TrayMenu.qml
StyledPopup 1.0 StyledPopup.qml
EOF
cp "$services/Tray.qml" "$services/BackendTopic.qml" "$services/RowModel.qml" "$services/backend.js" \
    "$here/fakes/Backend.qml" "$tray_root/qs/services/"
grep -v '^pragma Singleton$' "$services/Tray.qml" > "$tray_root/qs/services/TrayService.qml"
cat > "$tray_root/qs/services/qmldir" <<'EOF'
module qs.services
singleton Backend 1.0 Backend.qml
singleton Tray 1.0 Tray.qml
TrayService 1.0 TrayService.qml
BackendTopic 1.0 BackendTopic.qml
RowModel 1.0 RowModel.qml
EOF
cp "$here/fakes/tray/TrayWindow.qml" "$tray_root/TrayTestKit/"
cat > "$tray_root/TrayTestKit/qmldir" <<'EOF'
module TrayTestKit
TrayWindow 1.0 TrayWindow.qml
EOF

# tst_weather_service.qml and tst_weather_views.qml run over their own import root, as the tray's do.
# The service test makes its own instances of services/Weather.qml as WeatherService, a copy without
# its `pragma Singleton` line; the views read the real Weather singleton. Both are fed `weather`
# frames through the stand-in Backend. The views are the real weather views, the real WeatherTab over
# the real RippleButton, StyledToolTip, StyledIndeterminateProgressBar, the tabs' Appear and the calendar's StatusLine,
# BarGroup, and BarConfig with the real FollowedWrites and AxonConfig. Appearance and Config are
# fakes/weather's, and so are the settings page's frame and StyledText; MaterialSymbol, ConfigSwitch,
# ConfigSelectionArray and StyledPopup are the stand-ins of the other suites. tst_top_menu.qml loads
# the real TopMenuContent.qml beside WeatherTab, with fakes/topmenu's Media, Calendar and Stats tabs
# and strip.
weather_root="$imports/weather"
mkdir -p "$weather_root/Quickshell" "$weather_root/qs/modules/common/functions" "$weather_root/qs/modules/common/widgets" \
    "$weather_root/qs/modules/bar/weather" "$weather_root/qs/modules/topMenu" "$weather_root/qs/modules/calendar" \
    "$weather_root/qs/modules/settings" "$weather_root/qs/services"
cp "$here/fakes/Quickshell/Singleton.qml" "$weather_root/Quickshell/"
printf 'module Quickshell\nSingleton 1.0 Singleton.qml\n' > "$weather_root/Quickshell/qmldir"
cp "$here/fakes/qs/GlobalStates.qml" "$here/fakes/Translation.qml" "$weather_root/qs/"
cat > "$weather_root/qs/qmldir" <<'EOF'
module qs
singleton GlobalStates 1.0 GlobalStates.qml
singleton Translation 1.0 Translation.qml
EOF
cp "$here/fakes/weather/Appearance.qml" "$here/fakes/weather/Config.qml" "$weather_root/qs/modules/common/"
cat > "$weather_root/qs/modules/common/qmldir" <<'EOF'
module qs.modules.common
singleton Appearance 1.0 Appearance.qml
singleton Config 1.0 Config.qml
EOF
cp "$functions/ColorUtils.qml" "$weather_root/qs/modules/common/functions/"
cat > "$weather_root/qs/modules/common/functions/qmldir" <<'EOF'
module qs.modules.common.functions
singleton ColorUtils 1.0 ColorUtils.qml
EOF
cp "$widgets/RippleButton.qml" "$widgets/StyledToolTip.qml" "$widgets/StyledIndeterminateProgressBar.qml" \
    "$here/fakes/spinbox/MaterialSymbol.qml" "$here/fakes/weather/StyledText.qml" "$here/fakes/knobs/ConfigSwitch.qml" \
    "$here/fakes/knobs/ConfigSelectionArray.qml" "$here"/fakes/weather/settings/*.qml "$here/fakes/topmenu/PrimaryTabBar.qml" \
    "$weather_root/qs/modules/common/widgets/"
cat > "$weather_root/qs/modules/common/widgets/qmldir" <<'EOF'
module qs.modules.common.widgets
RippleButton 1.0 RippleButton.qml
StyledToolTip 1.0 StyledToolTip.qml
StyledIndeterminateProgressBar 1.0 StyledIndeterminateProgressBar.qml
PrimaryTabBar 1.0 PrimaryTabBar.qml
MaterialSymbol 1.0 MaterialSymbol.qml
StyledText 1.0 StyledText.qml
ConfigSwitch 1.0 ConfigSwitch.qml
ConfigSelectionArray 1.0 ConfigSelectionArray.qml
ConfigSpinBox 1.0 ConfigSpinBox.qml
ConfigRow 1.0 ConfigRow.qml
ContentPage 1.0 ContentPage.qml
ContentSection 1.0 ContentSection.qml
ContentSubsection 1.0 ContentSubsection.qml
EOF
cp "$here/../../modules/bar/BarGroup.qml" "$here/fakes/bar/StyledPopup.qml" "$weather_root/qs/modules/bar/"
cat > "$weather_root/qs/modules/bar/qmldir" <<'EOF'
module qs.modules.bar
BarGroup 1.0 BarGroup.qml
StyledPopup 1.0 StyledPopup.qml
EOF
weather_views="$here/../../modules/bar/weather"
cp "$weather_views/WeatherBar.qml" "$weather_views/WeatherCard.qml" "$weather_views/WeatherContent.qml" \
    "$weather_views/WeatherPopup.qml" "$weather_root/qs/modules/bar/weather/"
cat > "$weather_root/qs/modules/bar/weather/qmldir" <<'EOF'
module qs.modules.bar.weather
WeatherBar 1.0 WeatherBar.qml
WeatherCard 1.0 WeatherCard.qml
WeatherContent 1.0 WeatherContent.qml
WeatherPopup 1.0 WeatherPopup.qml
EOF
cp "$here/../../modules/topMenu/WeatherTab.qml" "$here/../../modules/topMenu/TopMenuContent.qml" \
    "$here/../../modules/topMenu/Appear.qml" "$here/fakes/topmenu/MediaTab.qml" "$here/fakes/topmenu/CalendarTab.qml" "$here/fakes/topmenu/StatsTab.qml" \
    "$weather_root/qs/modules/topMenu/"
cat > "$weather_root/qs/modules/topMenu/qmldir" <<'EOF'
module qs.modules.topMenu
TopMenuContent 1.0 TopMenuContent.qml
MediaTab 1.0 MediaTab.qml
CalendarTab 1.0 CalendarTab.qml
WeatherTab 1.0 WeatherTab.qml
StatsTab 1.0 StatsTab.qml
Appear 1.0 Appear.qml
EOF
cp "$here/../../modules/calendar/StatusLine.qml" "$weather_root/qs/modules/calendar/"
printf 'module qs.modules.calendar\nStatusLine 1.0 StatusLine.qml\n' > "$weather_root/qs/modules/calendar/qmldir"
cp "$here/../../modules/settings/BarConfig.qml" "$here/../../modules/settings/FollowedWrites.qml" \
    "$weather_root/qs/modules/settings/"
printf 'module qs.modules.settings\nBarConfig 1.0 BarConfig.qml\nFollowedWrites 1.0 FollowedWrites.qml\n' \
    > "$weather_root/qs/modules/settings/qmldir"
cp "$services/Weather.qml" "$services/weather.js" "$services/backend.js" "$services/BackendTopic.qml" \
    "$services/AxonConfig.qml" "$here/fakes/Backend.qml" "$weather_root/qs/services/"
grep -v '^pragma Singleton$' "$services/Weather.qml" > "$weather_root/qs/services/WeatherService.qml"
cat > "$weather_root/qs/services/qmldir" <<'EOF'
module qs.services
singleton Backend 1.0 Backend.qml
singleton Weather 1.0 Weather.qml
singleton AxonConfig 1.0 AxonConfig.qml
WeatherService 1.0 WeatherService.qml
BackendTopic 1.0 BackendTopic.qml
EOF

# tst_clipboard_views.qml loads the real SearchWidget.qml and SearchItem.qml as qs.modules.overview, and
# NotificationItem.qml and ClipboardImage.qml as qs.modules.common.widgets, over the real
# services/Clipboard.qml singleton fed `clipboard` frames through the stand-in Backend, with the real
# AppSearch, Emojis, AxonConfig, BackendTopic and BackendList. tst_search_matcher.qml loads the real
# ServicesConfig.qml and FollowedWrites.qml, and checks that AppSearch and Emojis follow the matcher in
# `config` frames. Those names clash with the modules above, so both run over this import root.
# Quickshell, DesktopEntries, Config, Appearance, Theme, NerdGlyphs, Notifications, FileView,
# StdioCollector, RippleButton, Favicon, StyledFlickable and MaterialTextArea are fakes/clipboard's;
# Calendar is the real services/Calendar.qml beside calendar.js, for the search's `@` rows and `/todo`;
# MaterialSymbol, StyledText, StyledToolTip, the settings page frame and ConfigSwitch are the stand-ins
# of the other suites, and GlobalStates is fakes/qs's. Quickshell's execDetached and clipboardText only
# record. Process is
# fakes/Quickshell/Io's, whose ProcessProbe lists every process a view starts. Quickshell.Hyprland holds
# only fakes/network/Unused.qml.
clipboard_root="$imports/clipboard"
mkdir -p "$clipboard_root/Quickshell/Io" "$clipboard_root/Quickshell/Widgets" "$clipboard_root/Quickshell/Hyprland" \
    "$clipboard_root/qs/modules/common/functions" "$clipboard_root/qs/modules/common/widgets" \
    "$clipboard_root/qs/modules/overview" "$clipboard_root/qs/modules/settings" "$clipboard_root/qs/services"
cp "$here/fakes/clipboard/Quickshell.qml" "$here/fakes/Quickshell/Singleton.qml" "$here/fakes/scriptmodel/ScriptModel.qml" \
    "$here/fakes/clipboard/DesktopEntries.qml" "$here/fakes/clipboard/DesktopEntry.qml" "$clipboard_root/Quickshell/"
cat > "$clipboard_root/Quickshell/qmldir" <<'EOF'
module Quickshell
singleton Quickshell 1.0 Quickshell.qml
Singleton 1.0 Singleton.qml
ScriptModel 1.0 ScriptModel.qml
singleton DesktopEntries 1.0 DesktopEntries.qml
DesktopEntry 1.0 DesktopEntry.qml
EOF
cp "$here/fakes/Quickshell/Io/Process.qml" "$here/fakes/Quickshell/Io/ProcessProbe.qml" \
    "$here/fakes/clipboard/StdioCollector.qml" "$here/fakes/Quickshell/Io/SplitParser.qml" \
    "$here/fakes/clipboard/FileView.qml" "$clipboard_root/Quickshell/Io/"
cat > "$clipboard_root/Quickshell/Io/qmldir" <<'EOF'
module Quickshell.Io
Process 1.0 Process.qml
StdioCollector 1.0 StdioCollector.qml
SplitParser 1.0 SplitParser.qml
FileView 1.0 FileView.qml
singleton ProcessProbe 1.0 ProcessProbe.qml
EOF
cp "$here/fakes/Quickshell/Widgets/IconImage.qml" "$clipboard_root/Quickshell/Widgets/"
printf 'module Quickshell.Widgets\nIconImage 1.0 IconImage.qml\n' > "$clipboard_root/Quickshell/Widgets/qmldir"
cp "$here/fakes/network/Unused.qml" "$clipboard_root/Quickshell/Hyprland/"
printf 'module Quickshell.Hyprland\nUnused 1.0 Unused.qml\n' > "$clipboard_root/Quickshell/Hyprland/qmldir"
cp "$here/fakes/qs/GlobalStates.qml" "$here/fakes/Translation.qml" "$clipboard_root/qs/"
cat > "$clipboard_root/qs/qmldir" <<'EOF'
module qs
singleton GlobalStates 1.0 GlobalStates.qml
singleton Translation 1.0 Translation.qml
EOF
cp "$here/fakes/clipboard/Appearance.qml" "$here/fakes/clipboard/Config.qml" "$here/fakes/qs/modules/common/Directories.qml" \
    "$clipboard_root/qs/modules/common/"
cat > "$clipboard_root/qs/modules/common/qmldir" <<'EOF'
module qs.modules.common
singleton Appearance 1.0 Appearance.qml
singleton Config 1.0 Config.qml
singleton Directories 1.0 Directories.qml
EOF
cp "$functions/StringUtils.qml" "$functions/ColorUtils.qml" "$functions/Fuzzy.qml" "$functions/fuzzysort.js" \
    "$functions/Levendist.qml" "$functions/levendist.js" "$clipboard_root/qs/modules/common/functions/"
cat > "$clipboard_root/qs/modules/common/functions/qmldir" <<'EOF'
module qs.modules.common.functions
singleton StringUtils 1.0 StringUtils.qml
singleton ColorUtils 1.0 ColorUtils.qml
singleton Fuzzy 1.0 Fuzzy.qml
singleton Levendist 1.0 Levendist.qml
EOF
cp "$widgets/ClipboardImage.qml" "$widgets/NotificationItem.qml" "$widgets/NotificationActionButton.qml" \
    "$widgets/DragManager.qml" "$widgets/PointingHandInteraction.qml" "$widgets/PointingHandLinkHover.qml" \
    "$here/fakes/spinbox/MaterialSymbol.qml" "$here/fakes/network/widgets/StyledText.qml" \
    "$here/fakes/notifications/StyledToolTip.qml" "$here/fakes/notifications/StyledRectangularShadow.qml" \
    "$here/fakes/notifications/NotificationAppIcon.qml" \
    "$here"/fakes/clipboard/widgets/*.qml "$here"/fakes/weather/settings/Content*.qml \
    "$here/fakes/weather/settings/ConfigRow.qml" "$here/fakes/knobs/ConfigSwitch.qml" "$clipboard_root/qs/modules/common/widgets/"
cat > "$clipboard_root/qs/modules/common/widgets/qmldir" <<'EOF'
module qs.modules.common.widgets
ClipboardImage 1.0 ClipboardImage.qml
NotificationItem 1.0 NotificationItem.qml
NotificationActionButton 1.0 NotificationActionButton.qml
DragManager 1.0 DragManager.qml
PointingHandInteraction 1.0 PointingHandInteraction.qml
PointingHandLinkHover 1.0 PointingHandLinkHover.qml
MaterialSymbol 1.0 MaterialSymbol.qml
StyledText 1.0 StyledText.qml
StyledToolTip 1.0 StyledToolTip.qml
StyledRectangularShadow 1.0 StyledRectangularShadow.qml
NotificationAppIcon 1.0 NotificationAppIcon.qml
RippleButton 1.0 RippleButton.qml
Favicon 1.0 Favicon.qml
StyledFlickable 1.0 StyledFlickable.qml
MaterialTextArea 1.0 MaterialTextArea.qml
ContentPage 1.0 ContentPage.qml
ContentSection 1.0 ContentSection.qml
ContentSubsection 1.0 ContentSubsection.qml
ConfigRow 1.0 ConfigRow.qml
ConfigSwitch 1.0 ConfigSwitch.qml
EOF
cp "$here/../../modules/overview/SearchWidget.qml" "$here/../../modules/overview/SearchItem.qml" \
    "$clipboard_root/qs/modules/overview/"
cat > "$clipboard_root/qs/modules/overview/qmldir" <<'EOF'
module qs.modules.overview
SearchWidget 1.0 SearchWidget.qml
SearchItem 1.0 SearchItem.qml
EOF
cp "$here/../../modules/settings/ServicesConfig.qml" "$here/../../modules/settings/FollowedWrites.qml" \
    "$here/fakes/clipboard/BackendSpinBox.qml" "$clipboard_root/qs/modules/settings/"
cat > "$clipboard_root/qs/modules/settings/qmldir" <<'EOF'
module qs.modules.settings
ServicesConfig 1.0 ServicesConfig.qml
FollowedWrites 1.0 FollowedWrites.qml
BackendSpinBox 1.0 BackendSpinBox.qml
EOF
cp "$services/Clipboard.qml" "$services/clipboard.js" "$services/AxonConfig.qml" "$services/AppSearch.qml" \
    "$services/Emojis.qml" "$services/BackendTopic.qml" "$services/BackendList.qml" "$services/backend.js" \
    "$services/theme.js" "$here/fakes/Backend.qml" "$here/fakes/clipboard/Theme.qml" "$here/fakes/clipboard/NerdGlyphs.qml" \
    "$here/fakes/clipboard/Notifications.qml" "$services/Calendar.qml" \
    "$services/calendar.js" "$clipboard_root/qs/services/"
cat > "$clipboard_root/qs/services/qmldir" <<'EOF'
module qs.services
singleton Backend 1.0 Backend.qml
singleton Clipboard 1.0 Clipboard.qml
singleton AxonConfig 1.0 AxonConfig.qml
singleton AppSearch 1.0 AppSearch.qml
singleton Emojis 1.0 Emojis.qml
singleton Theme 1.0 Theme.qml
singleton NerdGlyphs 1.0 NerdGlyphs.qml
singleton Calendar 1.0 Calendar.qml
singleton Notifications 1.0 Notifications.qml
BackendTopic 1.0 BackendTopic.qml
BackendList 1.0 BackendList.qml
EOF

# The calendar suites (tst_calendar_service and the six view suites) run over calendar_root: the real
# services/Calendar.qml singleton and its copy without `pragma Singleton` as CalendarService, beside
# calendar.js, backend.js, BackendTopic, BackendList, RowModel and the stand-in Backend; every file of
# modules/calendar/ and modules/topMenu/calendar/, and modules/topMenu/CalendarTab.qml and Appear.qml, copied by glob so a new view joins
# without an edit here, each qmldir written from the files present; the real RippleButton, StyledText
# and MaterialSymbol over fakes/calendar/Appearance.qml, whose animations take 0 ms; GlobalStates and
# Translation from fakes/qs and fakes/, and Quickshell's Singleton and ScriptModel from fakes/Quickshell
# and fakes/scriptmodel. A suite's own stand-ins go in fakes/calendar/ and are copied here by name.
# The window and its dialogs are built from the real widgets they name (dialogs, fields, tooltip, radio,
# segmented button, list, progress) over fakes/notifications' Config, which StyledListView reads. The
# window's Quickshell types are stand-ins inside the test's own window: Scope and LazyLoader of
# fakes/Quickshell, PanelWindow, HyprlandFocusGrab and Clipboard of fakes/calendar, IpcHandler of
# fakes/Quickshell/Io. WlrLayershell is an attached type of Quickshell's plugin, so CalendarWindow.qml
# is copied without its one WlrLayershell line, as NotificationPopup.qml is for its suite.
calendar_root="$imports/calendar"
mkdir -p "$calendar_root/Quickshell/Io" "$calendar_root/Quickshell/Hyprland" "$calendar_root/Quickshell/Wayland" \
    "$calendar_root/Quickshell/Widgets" "$calendar_root/qs/modules/common/functions" \
    "$calendar_root/qs/modules/common/widgets" "$calendar_root/qs/modules/calendar" \
    "$calendar_root/qs/modules/topMenu/calendar" "$calendar_root/qs/services"
cp "$here/fakes/Quickshell/Singleton.qml" "$here/fakes/scriptmodel/ScriptModel.qml" "$here/fakes/Quickshell/Quickshell.qml" \
    "$here/fakes/Quickshell/Scope.qml" "$here/fakes/Quickshell/LazyLoader.qml" "$here/fakes/calendar/PanelWindow.qml" \
    "$here/fakes/notifications/Region.qml" "$calendar_root/Quickshell/"
cat > "$calendar_root/Quickshell/qmldir" <<'EOF'
module Quickshell
singleton Quickshell 1.0 Quickshell.qml
Singleton 1.0 Singleton.qml
ScriptModel 1.0 ScriptModel.qml
Scope 1.0 Scope.qml
LazyLoader 1.0 LazyLoader.qml
PanelWindow 1.0 PanelWindow.qml
Region 1.0 Region.qml
EOF
cp "$here/fakes/Quickshell/Io/IpcHandler.qml" "$calendar_root/Quickshell/Io/"
printf 'module Quickshell.Io\nIpcHandler 1.0 IpcHandler.qml\n' > "$calendar_root/Quickshell/Io/qmldir"
cp "$here/fakes/calendar/HyprlandFocusGrab.qml" "$calendar_root/Quickshell/Hyprland/"
printf 'module Quickshell.Hyprland\nHyprlandFocusGrab 1.0 HyprlandFocusGrab.qml\n' > "$calendar_root/Quickshell/Hyprland/qmldir"
cp "$here/fakes/notifications/WlrLayer.qml" "$calendar_root/Quickshell/Wayland/"
printf 'module Quickshell.Wayland\nWlrLayer 1.0 WlrLayer.qml\n' > "$calendar_root/Quickshell/Wayland/qmldir"
cp "$here/fakes/Quickshell/Widgets/IconImage.qml" "$here/fakes/Quickshell/Widgets/qmldir" "$calendar_root/Quickshell/Widgets/"
cp "$here/fakes/qs/GlobalStates.qml" "$here/fakes/Translation.qml" "$calendar_root/qs/"
printf 'module qs\nsingleton GlobalStates 1.0 GlobalStates.qml\nsingleton Translation 1.0 Translation.qml\n' \
    > "$calendar_root/qs/qmldir"
cp "$here/fakes/calendar/Appearance.qml" "$here/fakes/notifications/Config.qml" "$calendar_root/qs/modules/common/"
printf 'module qs.modules.common\nsingleton Appearance 1.0 Appearance.qml\nsingleton Config 1.0 Config.qml\n' \
    > "$calendar_root/qs/modules/common/qmldir"
cp "$functions/ColorUtils.qml" "$calendar_root/qs/modules/common/functions/"
printf 'module qs.modules.common.functions\nsingleton ColorUtils 1.0 ColorUtils.qml\n' \
    > "$calendar_root/qs/modules/common/functions/qmldir"
for widget in RippleButton RippleButtonWithIcon StyledText MaterialSymbol MaterialTextField StyledToolTip \
    StyledListView StyledScrollBar WindowDialog WindowDialogTitle WindowDialogButtonRow StyledRadioButton \
    PointingHandInteraction GroupButton SelectionGroupButton StyledIndeterminateProgressBar; do
    cp "$widgets/$widget.qml" "$calendar_root/qs/modules/common/widgets/"
done
write_qmldir() {
    local dir=$1 module=$2 file name
    printf 'module %s\n' "$module" > "$dir/qmldir"
    for file in "$dir"/*.qml; do
        [ -e "$file" ] || continue
        name="$(basename "$file" .qml)"
        if grep -q '^pragma Singleton$' "$file"; then
            printf 'singleton %s 1.0 %s.qml\n' "$name" "$name" >> "$dir/qmldir"
        else
            printf '%s 1.0 %s.qml\n' "$name" "$name" >> "$dir/qmldir"
        fi
    done
}
write_qmldir "$calendar_root/qs/modules/common/widgets" qs.modules.common.widgets
calendar_views="$here/../../modules/calendar"
for file in "$calendar_views"/*.qml "$calendar_views"/*.js; do
    [ -e "$file" ] && cp "$file" "$calendar_root/qs/modules/calendar/"
done
if [ -e "$calendar_views/CalendarWindow.qml" ]; then
    grep -vE '^[[:space:]]*WlrLayershell\.' "$calendar_views/CalendarWindow.qml" \
        > "$calendar_root/qs/modules/calendar/CalendarWindow.qml"
    layershell_lines=$(($(wc -l < "$calendar_views/CalendarWindow.qml") - $(wc -l < "$calendar_root/qs/modules/calendar/CalendarWindow.qml")))
    if [ "$layershell_lines" -ne 1 ]; then
        echo "CalendarWindow.qml: expected 1 WlrLayershell line to leave out, found $layershell_lines" >&2
        exit 1
    fi
fi
write_qmldir "$calendar_root/qs/modules/calendar" qs.modules.calendar
for file in "$here/../../modules/topMenu/calendar"/*.qml; do
    [ -e "$file" ] && cp "$file" "$calendar_root/qs/modules/topMenu/calendar/"
done
write_qmldir "$calendar_root/qs/modules/topMenu/calendar" qs.modules.topMenu.calendar
cp "$here/../../modules/topMenu/CalendarTab.qml" "$here/../../modules/topMenu/Appear.qml" "$calendar_root/qs/modules/topMenu/"
# The real TopMenuContent.qml around the real CalendarTab, so tst_calendar_tab.qml can turn the month and
# switch the tab together; fakes/topmenu stands in for the other tabs and the strip.
cp "$here/../../modules/topMenu/TopMenuContent.qml" "$here/fakes/topmenu/MediaTab.qml" "$here/fakes/topmenu/WeatherTab.qml" \
    "$here/fakes/topmenu/StatsTab.qml" "$calendar_root/qs/modules/topMenu/"
write_qmldir "$calendar_root/qs/modules/topMenu" qs.modules.topMenu
cp "$here/fakes/topmenu/PrimaryTabBar.qml" "$calendar_root/qs/modules/common/widgets/"
write_qmldir "$calendar_root/qs/modules/common/widgets" qs.modules.common.widgets
cp "$services/Calendar.qml" "$services/calendar.js" "$services/backend.js" "$services/BackendTopic.qml" \
    "$services/BackendList.qml" "$services/RowModel.qml" "$services/AxonConfig.qml" "$here/fakes/Backend.qml" \
    "$here/fakes/calendar/Clipboard.qml" "$calendar_root/qs/services/"
grep -v '^pragma Singleton$' "$services/Calendar.qml" > "$calendar_root/qs/services/CalendarService.qml"
write_qmldir "$calendar_root/qs/services" qs.services
# The tab and the clock tooltip (tst_calendar_tab, tst_clock_tooltip): the real MaterialTextField,
# SelectionGroupButton over GroupButton and StyledIndeterminateProgressBar; the real
# ClockWidgetTooltip.qml as qs.modules.bar over fakes/bar's StyledPopup, and DateTime from fakes/calendar.
mkdir -p "$calendar_root/qs/modules/bar"
cp "$widgets/MaterialTextField.qml" "$widgets/SelectionGroupButton.qml" "$widgets/GroupButton.qml" \
    "$widgets/StyledIndeterminateProgressBar.qml" "$calendar_root/qs/modules/common/widgets/"
write_qmldir "$calendar_root/qs/modules/common/widgets" qs.modules.common.widgets
cp "$here/../../modules/bar/ClockWidgetTooltip.qml" "$here/fakes/bar/StyledPopup.qml" "$calendar_root/qs/modules/bar/"
write_qmldir "$calendar_root/qs/modules/bar" qs.modules.bar
cp "$here/fakes/calendar/DateTime.qml" "$calendar_root/qs/services/"
write_qmldir "$calendar_root/qs/services" qs.services

# ClaudeUsage.qml starts no process and reads no file; only grep's status 1 (no match) passes.
status=0
grep -nE 'Process|FileView|bunx|ccusage|stat ' "$services/ClaudeUsage.qml" || status=$?
if [ "$status" -ne 1 ]; then
    echo "ClaudeUsage.qml: Process/FileView/bunx/ccusage/stat found, or the file is unreadable (grep status $status)" >&2
    exit 1
fi

# Notifications.qml is a thin client of axon: it runs no server, starts no process, reads no file and
# declares no inline component; only grep's status 1 (no match) passes.
status=0
grep -nE 'NotificationServer|Services\.Notifications|canberra|FileView|Process|execDetached|component ' "$services/Notifications.qml" || status=$?
if [ "$status" -ne 1 ]; then
    echo "Notifications.qml: an old-path name was found, or the file is unreadable (grep status $status)" >&2
    exit 1
fi

# Network.qml is a thin client of axon: no nmcli, no process, no shell, no row type; only grep's
# status 1 (no match) passes. A failure here still runs the suites below, then fails the run.
network_guard=0
grep -nE 'nmcli|Process|SplitParser|StdioCollector|bash|WifiAccessPoint' "$services/Network.qml" || network_guard=$?
if [ "$network_guard" -ne 1 ]; then
    echo "Network.qml: an old-path name was found, or the file is unreadable (grep status $network_guard)" >&2
fi

# Bluetooth comes from axon: no file under services/ or modules/ imports Quickshell's Bluetooth module
# or types a property as its device; only grep's status 1 (no match) passes. A failure here still runs
# the suites below, then fails the run.
bluetooth_guard=0
grep -rnE 'Quickshell\.Bluetooth|BluetoothDevice ' "$services" "$here/../../modules" || bluetooth_guard=$?
if [ "$bluetooth_guard" -ne 1 ]; then
    echo "services/ or modules/: an import of Quickshell's Bluetooth module or its device type was found, or a file is unreadable (grep status $bluetooth_guard)" >&2
fi

tray_guard=0
grep -rnE 'Quickshell\.Services\.SystemTray|SystemTrayItem|QsMenuAnchor|SystemTray\.' "$services" "$here/../../modules" ||
    tray_guard=$?
if [ "$tray_guard" -ne 1 ]; then
    echo "services/ or modules/: Quickshell's tray module, item type, native menu or tray singleton was found, or a file is unreadable (grep status $tray_guard)" >&2
fi

# Weather comes from axon: no file under services/ or modules/ fetches from wttr, asks QtPositioning
# for a place, polls with getData or reads the old bar.weather keys or icon table. `bar.weather` alone
# would match the module import qs.modules.bar.weather. A planted old line must be found first, so a
# pattern that matches nothing cannot pass. A failure here still runs the suites below, then fails
# the run.
old_weather_path='wttr|QtPositioning|PositionSource|getData|WeatherIcons|options\.bar\.weather|wCode'
planted="$imports/planted-weather.qml"
echo '    active: Config.options.bar.weather.enable' > "$planted"
weather_guard=0
if ! grep -qE "$old_weather_path" "$planted"; then
    echo "backend_tests.sh: the weather guard misses a planted old line; its pattern is broken" >&2
    weather_guard=2
else
    grep -rnE "$old_weather_path" "$services" "$here/../../modules" || weather_guard=$?
    if [ "$weather_guard" -ne 1 ]; then
        echo "services/ or modules/: an old weather path (wttr, QtPositioning, getData, WeatherIcons, bar.weather keys) was found, or a file is unreadable (grep status $weather_guard)" >&2
    fi
fi

# The clipboard comes from axon: D19's G5 greps, over all of ii outside tests/ as G5 runs them live.
# No file mentions cliphist, superpaste, the decode dir, search.sloppy or the race delay, and no file
# sets Quickshell.clipboardText. Each pattern must find a planted old line first, so a pattern that
# matches nothing cannot pass. A failure here still runs the suites below, then fails the run.
ii="$here/../.."
old_clipboard_path='Cliphist|cliphist|superpaste|cleanCliphistEntry|cliphistDecode|search\.sloppy|arbitraryRaceConditionDelay'
clipboard_text='Quickshell\.clipboardText'
planted="$imports/planted-clipboard.qml"
printf '        Cliphist.refresh()\n        Quickshell.clipboardText = content;\n' > "$planted"
clipboard_guard=1
if ! grep -qE "$old_clipboard_path" "$planted" || ! grep -qE "$clipboard_text" "$planted"; then
    echo "backend_tests.sh: the clipboard guard misses a planted old line; a pattern is broken" >&2
    clipboard_guard=2
else
    old_status=0
    grep -rnE --exclude-dir=tests "$old_clipboard_path" "$ii" || old_status=$?
    setter_status=0
    grep -rnE --exclude-dir=tests "$clipboard_text" "$ii" || setter_status=$?
    if [ "$old_status" -ne 1 ] || [ "$setter_status" -ne 1 ]; then
        echo "ii: an old clipboard path (cliphist, Superpaste, the decode dir, search.sloppy, the race delay) or a Quickshell.clipboardText was found, or a file is unreadable (grep status $old_status, $setter_status)" >&2
        clipboard_guard=2
    fi
fi

# The todo service and the old calendar widget are gone (cutover 16): D22's G5 pattern over every file
# under services/ and modules/. The same pattern is G5's in the cutover's g5-patterns.txt. It must find
# a planted Todo.addTask line and must not match the `/todo` action SearchWidget.qml keeps, so a broken
# pattern cannot pass. A failure here still runs the suites below, then fails the run.
g5_pattern='\bTodo\b|todoPath|TodoWidget|TaskList|TodoTab|todoTab|TodoItemActionButton|CalendarWidget|CalendarDayButton|todo\.json|"calendar", "todo"'
planted="$imports/planted-todo.qml"
printf '        Todo.addTask(args);\n' > "$planted"
spared="$imports/spared-todo.qml"
printf '            action: "todo",\n' > "$spared"
spared_status=0
grep -qE "$g5_pattern" "$spared" || spared_status=$?
todo_guard=0
if ! grep -qE "$g5_pattern" "$planted" || [ "$spared_status" -ne 1 ]; then
    echo "backend_tests.sh: the todo guard misses the planted Todo.addTask line or matches the /todo action; its pattern is broken" >&2
    todo_guard=2
else
    grep -rnE "$g5_pattern" "$services" "$here/../../modules" || todo_guard=$?
    if [ "$todo_guard" -ne 1 ]; then
        echo "services/ or modules/: a name of the old todo service or calendar widget was found, or a file is unreadable (grep status $todo_guard)" >&2
    fi
fi

# The timer is gone (cutover 17): no file under services/, modules/ or the shell's own root names the
# pomodoro, the stopwatch, their service and tab, the Persistent states file they kept, or a "timer" tab.
# It must find a planted TimerService line and must not match a plain QML Timer, so a broken pattern
# cannot pass. A failure here still runs the suites below, then fails the run.
timer_pattern='TimerService|TimerTab|[Pp]omodoro|[Ss]topwatch|\bPersistent\b|"timer"'
planted="$imports/planted-timer.qml"
printf '        TimerService.togglePomodoro();\n' > "$planted"
spared="$imports/spared-timer.qml"
printf '    Timer {\n        id: reloadTimer\n' > "$spared"
spared_status=0
grep -qE "$timer_pattern" "$spared" || spared_status=$?
timer_guard=0
if ! grep -qE "$timer_pattern" "$planted" || [ "$spared_status" -ne 1 ]; then
    echo "backend_tests.sh: the timer guard misses the planted TimerService line or matches a plain Timer; its pattern is broken" >&2
    timer_guard=2
else
    grep -rnE --exclude-dir=tests "$timer_pattern" "$services" "$here/../../modules" "$here/../../"*.qml || timer_guard=$?
    if [ "$timer_guard" -ne 1 ]; then
        echo "services/, modules/ or the shell root: a name of the old timer was found, or a file is unreadable (grep status $timer_guard)" >&2
    fi
fi

# The calendar facade never logs: a call's args can hold a feed's private link (subscribe), so neither
# Calendar.qml nor calendar.js calls console at all; only grep's status 1 (no match) passes.
calendar_console=0
grep -nE 'console\.' "$services/Calendar.qml" "$services/calendar.js" || calendar_console=$?
if [ "$calendar_console" -ne 1 ]; then
    echo "Calendar.qml or calendar.js: a console call was found, or a file is unreadable (grep status $calendar_console)" >&2
fi

status=0
for test in tst_backend.qml tst_backend_connection.qml tst_backend_behaviour.qml \
    tst_system_clients.qml tst_config_error_toast.qml tst_config.qml tst_spin_box.qml \
    tst_backend_spin_box.qml tst_favicon_cache.qml tst_resource_usage.qml tst_sweep.qml \
    tst_sweep_service.qml tst_sweep_panel.qml tst_sweep_panel_toggle.qml tst_nerd_glyphs.qml \
    tst_theme.qml tst_wallpapers.qml tst_claude.qml tst_claude_usage.qml tst_claude_panel.qml \
    tst_claude_indicator.qml tst_notifications.qml tst_notifications_service.qml tst_power.qml \
    tst_power_service.qml tst_audio.qml tst_audio_service.qml tst_backend_slider.qml tst_osd.qml \
    tst_brightness.qml tst_brightness_service.qml tst_hyprsunset_service.qml \
    tst_mpris_controller.qml tst_network_service.qml tst_bluetooth_service.qml tst_clipboard_service.qml; do
    QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$here/fakes" -import "$imports" \
        -input "$here/$test" || status=1
done
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$list_root" \
    -input "$here/tst_notification_list.qml" || status=1
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$list_root" \
    -input "$here/tst_notification_popup.qml" || status=1
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$views_root" \
    -input "$here/tst_network_views.qml" || status=1
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$bluetooth_root" \
    -input "$here/tst_bluetooth_views.qml" || status=1
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$tray_root" \
    -input "$here/tst_tray_service.qml" || status=1
QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$tray_root" \
    -input "$here/tst_tray_views.qml" || status=1
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$weather_root" \
    -input "$here/tst_weather_service.qml" || status=1
QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$weather_root" \
    -input "$here/tst_weather_views.qml" || status=1
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$weather_root" \
    -input "$here/tst_top_menu.qml" || status=1
QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$clipboard_root" \
    -input "$here/tst_clipboard_views.qml" || status=1
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$clipboard_root" \
    -input "$here/tst_search_matcher.qml" || status=1
# The calendar suites type a planted link and planted titles: the link must be in no line of their logs,
# at any level, so each log is kept and the link counted.
for test in tst_calendar_service.qml tst_calendar_window.qml tst_calendar_tab.qml tst_calendar_dialogs.qml \
    tst_date_picker.qml tst_clock_tooltip.qml; do
    calendar_log="$imports/$test.log"
    suite_status=0
    TZ=Europe/Stockholm QML_XHR_ALLOW_FILE_READ=1 QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner \
        -import "$calendar_root" -input "$here/$test" > "$calendar_log" 2>&1 || suite_status=$?
    cat "$calendar_log"
    if [ "$suite_status" -ne 0 ]; then
        status=1
    fi
    link_lines=$(grep -c -F 'axon-c16-secret-link' "$calendar_log" || true)
    if [ "$link_lines" -ne 0 ]; then
        echo "$test: the planted feed link is in $link_lines lines of its log" >&2
        status=1
    fi
done
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -import "$clipboard_root" \
    -input "$here/tst_search_calendar.qml" || status=1
if [ "$network_guard" -ne 1 ] || [ "$bluetooth_guard" -ne 1 ] || [ "$tray_guard" -ne 1 ] || [ "$weather_guard" -ne 1 ] ||
    [ "$clipboard_guard" -ne 1 ] || [ "$todo_guard" -ne 1 ] || [ "$timer_guard" -ne 1 ] || [ "$calendar_console" -ne 1 ]; then
    status=1
fi
exit "$status"
