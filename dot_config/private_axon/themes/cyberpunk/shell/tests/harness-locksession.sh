# The cyberpunk lock and session screen, a driver for iris's tools/harness/run.sh --theme cyberpunk
# <this theme folder>, on the replay fixtures plus a power.session_busy answer with both warnings. Every
# password check runs against a scratch PAM stack of pam_deny: the dev copy's base Lock.qml, which the
# theme's lock is, is pointed at it before anything locks, and faillock's record of the user must not
# change. Nothing here unlocks with a password.
#  1. The session screen by IPC: crops with Lock selected and with Shutdown selected (Right, Down, as the
#     Session board), the warnings showing. Esc closes it.
#  2. iris:lock locks: `lock secure` prints true, and closing a magenta kitty window behind the lock
#     changes no pixel of it. Crops of the locked screen, while typing six characters, and after Enter (the
#     access-denied state). The theme's files log nothing.
# Crops go to the folder the first argument names.
source "$repo/tools/harness/replay-control.sh"
source "$repo/tools/harness/lock-witness.sh"
shots=${1:?the folder for the crops}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
ready() { [ "$(timeout 1 qs ipc -p "$tree/shell.qml" call shell ready 2> /dev/null)" = true ]; }
secure() { timeout 1 qs ipc -p "$tree/shell.qml" call lock secure 2> /dev/null; }
is_secure() { [ "$(secure)" = true ]; }
theme_warnings() { ! grep -n "themes/cyberpunk" "$logs/qs.log"; }
faillock_now() { faillock --user "$USER" 2>&1; }

until_true 10 "shell ready" ready || failed "the shell never said ready"
kill "$qs_pid"
until_true 5 "qs gone" bash -c '! kill -0 "$0" 2> /dev/null' "$qs_pid" || failed "qs did not stop"
mkdir -p "$dev/pam"
printf 'auth required pam_deny.so\naccount required pam_deny.so\npassword required pam_deny.so\nsession required pam_deny.so\n' > "$dev/pam/login"
sed -i "s#configDirectory: \"/etc/pam.d\"#configDirectory: \"$dev/pam\"#" "$tree/surfaces/lock/Lock.qml"
grep -q "configDirectory: \"$dev/pam\"" "$tree/surfaces/lock/Lock.qml" || failed "the dev copy's PAM directory was not replaced"
grep -q "Base.Lock {" "$tree/themes/cyberpunk/shell/Lock.qml" || failed "the theme's lock is not the base Lock"
note "PAM: the dev copy's base Lock.qml uses $dev/pam (pam_deny only)"
fixtures=$dev/fixtures
fixtures_for_monitor "$fixtures"
cp "$repo/tools/test/shapes/system.json" "$fixtures/"
echo '{"package_managers": ["pacman"], "downloads": true}' > "$fixtures/power.session_busy.json"
replay_serve "$fixtures"
qs -p "$tree/shell.qml" >> "$logs/qs.log" 2>&1 &
qs_pid=$!
until_true 10 "shell ready again" ready || failed "the shell did not come back"
sleep 2

# 1.
qs_ipc call session open
until_true 5 "the session screen" layer_up iris:session_screen || failed "IPC did not open the session screen"
sleep 1.2
shot session-lock 1920x1200+0+0
wtype -k Right
wtype -k Down
sleep 0.8
shot session 1920x1200+0+0
wtype -k Escape
until_true 3 "closed by Esc" layer_gone iris:session_screen || failed "Esc did not close the session screen"
note "session screen: opened by IPC, Shutdown selected with Right Down, closed by Esc"

# 2.
witness_up || failed "the magenta kitty window did not start"
hyprctl dispatch 'hl.dsp.global("iris:lock")' > /dev/null
until_true 5 "secure after iris:lock" is_secure || failed "iris:lock did not make the lock secure"
sleep 1.5
shot lock-empty 1920x1200+0+0
# The cyberpunk wallpaper has magenta pixels of its own, so the witness is closed and the screen must not
# change by a pixel.
kill $(pidof kitty) # the witness, in the harness's own pid namespace
until_true 5 "the magenta kitty window gone" bash -c '! hyprctl -j clients | jq -e "any(.[]; .class == \"kitty\")"' || failed "kitty did not close"
sleep 0.5
shot lock-no-witness 1920x1200+0+0
shown=$(magick compare -metric AE "$out/lock-empty.png" "$out/lock-no-witness.png" null: 2>&1 || true)
[ "${shown%% *}" = 0 ] || failed "the lock changed by $shown pixels when the window behind it closed"
note "locked: secure, closing the window behind the lock changed no pixel"
before=$(faillock_now)
wtype sixchr
sleep 0.5
shot lock 1920x1200+0+0
wtype -k Return
sleep 1.5
is_secure || failed "a wrong password released the lock"
shot lock-denied 1920x1200+0+0
[ "$before" = "$(faillock_now)" ] || failed "faillock's record changed"
note "wrong password against pam_deny: still secure, access denied shown, faillock unchanged"
theme_warnings || failed "the theme's files logged the lines above"
cp "$out"/*.png "$shots/"
