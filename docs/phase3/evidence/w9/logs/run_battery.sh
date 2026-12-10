#!/bin/bash
# W9 final battery runner — QA expansion + touch x16/17 screens + lam pair + full gate.
# Logs: ~/workspace/fg-handover/logs/w9/<name>.log ; progress: battery_progress.log
GODOT=~/workspace/tools/godot-4.3/Godot_v4.3-stable_linux.x86_64
REPO=~/workspace/fg-handover/work/friends-group
LOGS=~/workspace/fg-handover/logs/w9
SRV=http://127.0.0.1:8787
USERDIR="$HOME/.local/share/godot/app_userdata/قروب الأصدقاء"
PROG=$LOGS/battery_progress.log
cd "$REPO" || exit 1

say() { echo "[$(date +%H:%M:%S)] $*" >> "$PROG"; echo "$*"; }
tok() { curl -s -X POST $SRV/auth/test-login -H 'Content-Type: application/json' -d "{\"name\":\"$1\"}" | python3 -c "import sys,json;print(json.load(sys.stdin)['token'])"; }
wipe() { rm -f "$USERDIR/settings.cfg" "$USERDIR/session.cfg"; }

run() {
  local name=$1 scene=$2 tmo=$3; shift 3
  wipe
  say "RUN $name ($scene)"
  env "$@" timeout "$tmo" xvfb-run -a "$GODOT" --path client "$scene" > "$LOGS/$name.log" 2>&1
  say "DONE $name exit=$? :: $(grep -E 'SUMMARY' "$LOGS/$name.log" | tail -1)"
}

say "=== W9 BATTERY START ==="

# ---- server tests (flake protocol: until 99/99, max 4) ----
cd "$REPO/server" || exit 1
for i in 1 2 3 4; do
  say "RUN server-run$i"
  npm test > "$LOGS/server-run$i.log" 2>&1
  RES=$(grep -E "Tests +[0-9]+ (passed|failed)" "$LOGS/server-run$i.log" | tail -1)
  say "DONE server-run$i :: $RES"
  if grep -qE "Tests +99 passed" "$LOGS/server-run$i.log"; then say "SERVER 99/99 at run $i"; break; fi
done
cd "$REPO" || exit 1

# ---- import ----
"$GODOT" --headless --path client --import > "$LOGS/import.log" 2>&1
say "DONE import exit=$?"

# ---- A1 pre-gate (clean env) ----
T=$(tok w9-gate-pre); FG_SERVER=$SRV FG_TOKEN=$T run match_regression_pre qa/match_regression.tscn 300

# ---- expanded QA (dm/report W9 section inside) ----
rm -rf /tmp/w9qa
T=$(tok w9-qa); FG_SERVER=$SRV FG_TOKEN=$T run qa qa/qa.tscn 1000

# ---- core suites ----
T=$(tok w9-action); FG_SERVER=$SRV FG_TOKEN=$T run action_states qa/action_states.tscn 400
T=$(tok w9-rsound); FG_SERVER=$SRV FG_TOKEN=$T run result_sound qa/result_sound.tscn 400
T=$(tok w9-buttons); FG_SERVER=$SRV FG_TOKEN=$T run button_states qa/button_states.tscn 400
for SZ in 360x640 412x915 1080x1920; do
  run "components-$SZ" qa/components.tscn 400 FG_WIN=$SZ
done
T=$(tok w9-rtl-1080); FG_SERVER=$SRV FG_TOKEN=$T run label_probe-1080x1920 qa/label_probe.tscn 700 FG_WIN=1080x1920

# ---- touch x3 sizes, forced states, shots = the W9 after-shot set ----
for SZ in 360x640 412x915 1080x1920; do
  rm -rf /tmp/w9touch-$SZ
  T=$(tok "w9-touch-$SZ"); FG_SERVER=$SRV FG_TOKEN=$T FG_W9_DIR=/tmp/w9touch-$SZ run "touch-$SZ" qa/touch.tscn 1200 FG_WIN=$SZ FG_SHOTS="$LOGS/shots_touch_$SZ"
done

# ---- lam B1 pair: same account, 0 matches -> w7 profile3 stages 3 -> 3 matches ----
D7=/tmp/w9lam; rm -rf $D7; mkdir -p $D7
TL=$(tok w9-lam)
wipe; FG_SERVER=$SRV FG_TOKEN=$TL FG_TAG=0match FG_WIN=1080x1920 FG_SHOTS="$LOGS/shots_lam" timeout 400 xvfb-run -a "$GODOT" --path client qa/w9_shots.tscn > "$LOGS/w9shots_0match.log" 2>&1
say "DONE w9shots_0match :: $(grep -E 'W9SHOTS' "$LOGS/w9shots_0match.log" | tail -1)"
wipe; FG_SERVER=$SRV FG_TOKEN=$TL FG_MODE=profile3 FG_DIR=$D7 timeout 1200 xvfb-run -a "$GODOT" --path client qa/w7_probe.tscn > "$LOGS/w7_profile3_lam.log" 2>&1
say "DONE w7_profile3_lam :: $(grep -E 'SUMMARY' "$LOGS/w7_profile3_lam.log" | tail -1)"
wipe; FG_SERVER=$SRV FG_TOKEN=$TL FG_TAG=3match FG_WIN=1080x1920 FG_SHOTS="$LOGS/shots_lam" timeout 400 xvfb-run -a "$GODOT" --path client qa/w9_shots.tscn > "$LOGS/w9shots_3match.log" 2>&1
say "DONE w9shots_3match :: $(grep -E 'W9SHOTS' "$LOGS/w9shots_3match.log" | tail -1)"

# ---- final A1 gate on the final tree, clean env ----
T=$(tok w9-gate-final); FG_SERVER=$SRV FG_TOKEN=$T run match_regression qa/match_regression.tscn 300

wipe
say "=== W9 BATTERY END ==="
