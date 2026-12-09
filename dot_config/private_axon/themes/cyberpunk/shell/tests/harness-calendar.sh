# The calendar window, a driver for iris's tools/harness/run.sh, with or without --theme cyberpunk <this
# theme folder>, so the cozy window and this theme's (iris's window with this theme's pieces,
# CalendarWindow.qml) are shot in the same states. Modelled on tools/harness/surfaces/calendar_window.sh,
# which has no calendar.list fixture and so shows no events: this one serves a week of invented events
# around the session's today through a replay that answers calendar.list by its arguments (a range gets
# the rows in it, undated gets the undated items).
#  1. The shell is up, the calendar layer opens by IPC toggle and closes by Esc, and the theme's files
#     log nothing.
#  2. Crops of the window, each copied out as it is taken: week, the date picker (g), the new-event card
#     (c) with a typed title, month, agenda, the event viewer (a click on the agenda's third row, a feed's
#     event) and axon down (the replay stopped).
# The first argument is the folder the crops are copied to, as calendar-<view><suffix>.png, the second
# that suffix (none for the theme, -base for the cozy window). CAL_ROW_X and CAL_ROW_Y place the click
# on that row, in the window's own pixels (318 suits the theme, 327 the cozy window).
source "$repo/tools/harness/replay-control.sh"
shots=${1:?the folder for the crops}
suffix=${2:-}
failed() {
    note "FAILED: $*"
    cp "$out"/*.png "$shots/" 2> /dev/null
    exit 1
}
window_layer=iris:calendar_window
geometry() { hyprctl -j layers | jq -r --arg namespace "$1" '[.. | objects | select(.namespace? == $namespace)][0] | "\(.w)x\(.h)+\(.x)+\(.y)"'; }
origin() { hyprctl -j layers | jq -r --arg namespace "$1" '[.. | objects | select(.namespace? == $namespace)][0] | "\(.x) \(.y)"'; }
window_shot() { # <name>: the window's crop, copied to the shots folder at once
    local at
    until_true 3 "the calendar layer for $1" layer_up "$window_layer"
    at=$(geometry "$window_layer")
    [[ $at == *null* ]] && failed "no calendar layer for the $1 crop"
    shot "calendar-$1$suffix" "$at"
    cp "$out/calendar-$1$suffix.png" "$shots/"
}
theme_warnings() { ! grep -n "themes/cyberpunk" "$logs/qs.log"; }

until_true 10 "shell ready" bash -c '[ "$(qs ipc -p "$0" call shell ready 2> /dev/null)" = true ]' "$tree/shell.qml" || failed "the shell never said ready"

fixtures=$dev/fixtures-calendar
fixtures_for_monitor "$fixtures"
python3 -I - "$fixtures" <<'PY'
import datetime, json, pathlib, sys, time
fixtures = pathlib.Path(sys.argv[1])
today = datetime.date.today()
monday = today - datetime.timedelta(days=today.weekday())
now = int(time.time() * 1000)


def at(day, hour, minute=0):
    return int(datetime.datetime.combine(day, datetime.time(hour, minute)).timestamp() * 1000)


rows, serial = [], 300


def event(day, start, end, title, feed=None, all_day=False, reminder=False, repeats=False, location=None, done=False):
    global serial
    serial += 1
    if all_day:
        start_at, end_at = at(day, 0), at(day + datetime.timedelta(days=1), 0)
    else:
        start_at, end_at = at(day, *start), at(day, *end)
    rows.append({"id": f"{serial}:{start_at}", "rev": 1000 + serial, "event": str(serial), "source": "local" if feed is None else "feed",
                 "title": title, "start_at": start_at, "end_at": end_at, "all_day": all_day, "done_at": now if done else None,
                 "repeats": repeats, "reminder": reminder, "reminded": False, "feed": feed, "location": location})


week = [monday + datetime.timedelta(days=offset) for offset in range(7)]
for day in week[:5]:
    event(day, (9, 0), (9, 15), "Invented standup", "work", repeats=True, reminder=True)
event(week[0], (13, 0), (14, 30), "Invented design review", "work", location="Room 4")
event(week[1], (10, 0), (11, 0), "Invented dentist", reminder=True, location="Kungsgatan 12")
event(week[1], (18, 0), (20, 0), "Invented choir rehearsal", "club")
event(week[2], None, None, "Invented conference", "work", all_day=True)
event(week[2], (15, 0), (16, 0), "Invented one to one", "work")
event(week[3], (7, 30), (8, 30), "Invented gym", done=True)
event(week[3], (12, 0), (13, 0), "Invented lunch with Ana")
event(week[4], (16, 0), (17, 0), "Invented demo", "work", reminder=True)
event(week[5], (11, 0), (13, 0), "Invented climbing", "club")
event(week[6], (19, 0), (20, 0), "Invented call home", reminder=True)
event(week[5], None, None, "Invented garden day", all_day=True)
hour = datetime.datetime.now().hour
if 1 <= hour <= 21:
    event(today, (hour - 1, 0), (hour, 0), "Invented review notes", "work")
    event(today, (hour + 1, 0), (hour + 2, 0), "Invented planning", "work", reminder=True, location="Room 2")
for offset, title, feed in [(-9, "Invented quarterly", "work"), (-4, "Invented match", "club"), (10, "Invented offsite", "work"), (15, "Invented concert", "club"), (19, "Invented haircut", None)]:
    day = today + datetime.timedelta(days=offset)
    event(day, (14, 0), (15, 30), title, feed)
rows.sort(key=lambda row: row["start_at"])
undated = []
for index, (title, done) in enumerate([("Invented: renew the passport", False), ("Invented: fix the bike light", False), ("Invented: call the landlord", False), ("Invented: return the drill", True)]):
    undated.append({"id": f"u{index}:0", "rev": 2000 + index, "event": f"u{index}", "source": "local", "title": title, "start_at": None, "end_at": None,
                    "all_day": False, "done_at": now if done else None, "repeats": False, "reminder": False, "reminded": False, "feed": None, "location": None})

topic = json.loads((fixtures / "calendar.json").read_text())
topic["day"] = today.isoformat()
topic["today"] = [row for row in rows if row["start_at"] < at(today + datetime.timedelta(days=1), 0) and row["end_at"] > at(today, 0)]
topic["upcoming"] = [row for row in rows if row["start_at"] >= at(today + datetime.timedelta(days=1), 0)][:3]
topic["undated"] = {"rev": 200, "count": len(undated)}
topic["undated_head"] = {"open": 3, "first": [{"id": row["id"], "rev": row["rev"], "event": row["event"], "title": row["title"]} for row in undated[:1]]}
topic["occurrences"] = {"rev": 200, "count": len(rows)}
feed = topic["feeds"][0]
club = dict(feed, id="club", rev=feed["rev"] + 1, label="Invented club", slot=1, events=9)
choir = dict(feed, id="choir", rev=feed["rev"] + 2, label="Invented choir", slot=2, status="offline", fetched_at=now - 3 * 3600000, events=4)
topic["feeds"] = [dict(feed, label="Invented work", fetched_at=now - 600000, checked_at=now - 600000), club, choir]
(fixtures / "calendar.json").write_text(json.dumps(topic))
(fixtures / "calendar-rows.json").write_text(json.dumps({"dated": rows, "undated": undated}))
PY

# replay.py with calendar.list answered by its arguments and calendar.get by the row's id, from
# calendar-rows.json: a feed's row gets the shape fixture's meeting and notes, my own row plain notes.
cat > "$dev/calendar-replay.py" <<'PY'
import json, pathlib, sys
sys.path.insert(0, sys.argv[5])
import replay  # noqa: E402


class CalendarReplay(replay.Replay):
    def answer(self, frame):
        if frame.get("t") != "call" or frame.get("method") not in ("calendar.list", "calendar.get"):
            return super().answer(frame)
        rows = json.loads((self.fixtures / "calendar-rows.json").read_text())
        found = super().answer(frame)
        reply = found[0][0]
        if not reply.get("ok"):
            return found
        args = frame.get("args", {})
        if frame["method"] == "calendar.get":
            row = next((row for row in rows["dated"] + rows["undated"] if row["id"] == args.get("id")), None)
            if row is None:
                reply["ok"], reply["error"] = False, {"code": "not_found", "message": "no such event", "retryable": False, "details": {}}
                reply.pop("result", None)
                return found
            shape = json.loads(pathlib.Path(sys.argv[6]).read_text())
            own = row["source"] == "local"
            reply["result"] = dict(shape, **{key: row[key] for key in ("id", "event", "source", "feed", "title", "start_at", "end_at", "all_day", "done_at")},
                                   location=row["location"] or "", notes="" if own else shape["notes"], join=None if own else shape["join"],
                                   repeats_text=shape["repeats_text"] if row["repeats"] else "", rrule=shape["rrule"] if row["repeats"] else None,
                                   reminders=[10] if row["reminder"] else [], editable=own)
            return found
        if "done" in args:
            items = [row for row in rows["undated"] if (row["done_at"] is not None) == args["done"]]
        elif "from" in args:
            items = [row for row in rows["dated"] if row["start_at"] < args["to"] and row["end_at"] > args["from"]]
        else:
            items = []
        reply["result"] = {"rev": 200, "total": len(items), "offset": 0, "next": None, "items": items}
        return found


replay.Replay = CalendarReplay
replay.main(*sys.argv[1:5])
PY
replay_stop
python3 -I "$dev/calendar-replay.py" "$socket.new" "$fixtures" "$logs/calls.log" "$dev/describe/describe.json" "$repo/tools/harness/replay" "$repo/tools/test/shapes/calendar.get.json" >> "$logs/replay.log" 2>&1 &
calendar_replay=$!
until_true 10 "the calendar replay socket" test -S "$socket.new" || failed "the calendar replay did not start (replay.log)"
mv "$socket.new" "$socket"
note "replay serving the calendar's invented week"
sleep 6

qs_ipc call calendar toggle
until_true 5 "open by toggle" layer_up "$window_layer" || failed "calendar toggle did not open the window"
sleep 1.5
window_shot week
wtype g
sleep 1
window_shot date-picker
wtype -k Escape
sleep 0.5
wtype c
sleep 0.5
wtype "Invented draft"
sleep 0.5
window_shot new-event
wtype -k Escape
sleep 0.5
wtype m
sleep 1
window_shot month
wtype a
sleep 1
window_shot agenda
read -r left top <<< "$(origin "$window_layer")"
python3 -I "$repo/tools/harness/pointer.py" click $((left + ${CAL_ROW_X:-900})) $((top + ${CAL_ROW_Y:-318})) 1920 1200 >> "$logs/session.log" 2>&1
sleep 1
window_shot viewer
wtype -k Escape
sleep 0.5
layer_up "$window_layer" && wtype -k Escape
until_true 5 "closed by Esc" layer_gone "$window_layer" || failed "Esc did not close the window"
note "the window opens by IPC toggle and closes by Esc"

qs_ipc call calendar open
until_true 5 "open for the axon check" layer_up "$window_layer"
sleep 1
# replay_stop finds replay/replay.py by its command line, which this replay's is not: stopped by its pid.
kill "$calendar_replay"
until_true 5 "the calendar replay gone" bash -c '! kill -0 "$0" 2> /dev/null' "$calendar_replay" || failed "the calendar replay did not stop"
rm -f "$socket"
sleep 4
window_shot axon-down
qs_ipc call calendar close
until_true 5 "closed by IPC" layer_gone "$window_layer"
theme_warnings || failed "the theme's files logged the lines above"
