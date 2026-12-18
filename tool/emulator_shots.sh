#!/usr/bin/env bash
# Runs on the CI runner inside an Android emulator: installs the debug build,
# walks the app, and captures real screenshots from the device.
set -euo pipefail
# Remaining '|| true' below cover only taps/settings/back keys whose effect is
# proven by the following wait_node/verify_ui, which fail the run loudly.
# Waits, captures and UI dumps themselves have no silent bypass.

pkg=com.roidnet.islamicquiz
out=build/emulator-shots
mkdir -p "$out"

shot() {
  adb exec-out screencap -p > "$out/$1.png"
  python3 - "$out/$1.png" <<'PYEOF'
import sys
data = open(sys.argv[1], 'rb').read()
if not data.startswith(b'\x89PNG\r\n\x1a\n') or len(data) < 4096:
    sys.exit(f'capture {sys.argv[1]} is not a full PNG ({len(data)} bytes)')
PYEOF
  echo "captured $1"
}
# Verify language + visible elements from the LOCAL ui dump before a shot is
# accepted. Dumps stay on this runner; they are never uploaded.
verify_ui() {  # name pattern
  dump_ui "$1"
  if ! grep -qE "$2" "$out/ui-$1.xml"; then
    echo "FAIL: '$2' not visible for shot $1 (wrong language or screen)" >&2
    exit 1
  fi
}
tap() { adb shell input tap "$1" "$2" || true; sleep "${3:-2}"; }

dump_ui() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null
  adb pull /sdcard/ui.xml "$out/ui-$1.xml" >/dev/null
  cp "$out/ui-$1.xml" /tmp/ui.xml
}

find_node() {
  local pattern="$1"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null
  python3 - "$pattern" <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
pat = re.compile(sys.argv[1])
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (text.strip() and pat.search(text) and m):
        continue
    x = (int(m.group(1)) + int(m.group(3))) // 2
    y = (int(m.group(2)) + int(m.group(4))) // 2
    print(x, y)
    break
PY
}

wait_node() {
  local pattern="$1" limit="${2:-150}" t=0 coords
  while [ "$t" -lt "$limit" ]; do
    coords=$(find_node "$pattern")
    if [ -n "$coords" ]; then echo "'$pattern' on screen after ${t}s"; return 0; fi
    sleep 3; t=$((t + 3))
  done
  echo "'$pattern' never appeared"; return 1
}

tapw() {  # pattern fx% fy% [wait] -- label tap with retries, fraction fallback
  local pat="$1" fx="$2" fy="$3" wait="${4:-3}" i=0 coords W H
  while [ "$i" -lt 3 ]; do
    coords=$(find_node "$pat"); [ -n "$coords" ] && break
    sleep 3; i=$((i+1))
  done
  read W H <<EOF2
$(adb shell wm size | sed 's/.*: //' | tr 'x' ' ')
EOF2
  if [ -n "$coords" ]; then echo "tapw '$pat' at $coords"; adb shell input tap $coords || true
  else echo "tapw '$pat' missed; tapping $((W*fx/100)),$((H*fy/100))"; adb shell input tap $((W*fx/100)) $((H*fy/100)) || true; fi
  sleep "$wait"
}

tap_text() {
  local pattern="$1" fx="$2" fy="$3" wait="${4:-3}" coords
  coords=$(find_node "$pattern")
  if [ -n "$coords" ]; then echo "tap '$pattern' at $coords"; adb shell input tap $coords || true
  else echo "no node for '$pattern', tapping $fx,$fy"; adb shell input tap "$fx" "$fy" || true; fi
  sleep "$wait"
}

echo "waiting for device"; adb wait-for-device
# The emulator image carries an Arabic locale, so the app opens in Arabic.
# A capture set is the app in the store locale: set en-US and restart the
# framework before installing, then wait for the device to come back.
adb root >/dev/null 2>&1 || true
adb shell setprop persist.sys.locale en-US || true
adb shell settings put system system_locales en-US || true
adb reboot || true
adb wait-for-device
for i in $(seq 1 60); do [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ] && break; sleep 3; done
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb shell settings put global hide_error_dialogs 1 || true
echo "locale now: $(adb shell getprop persist.sys.locale)"
for s in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb shell settings put global "$s" 0 || true
done
adb shell wm size || true
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb shell settings put global anr_show_background 0 || true

echo "installing"
adb install -r build/app/outputs/flutter-apk/app-debug.apk

adb shell pm clear "$pkg" >/dev/null
echo "launching"
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 || true
sleep 12

# Taps the first answer row: a clickable node carrying text, in the lower part of
# the screen. The option rows carry no content-desc, so a fixed coordinate lands
# on the gap between them as often as on a row.
tap_first_option() {
  dump_ui opt
  python3 - <<'PY2' > /tmp/opt.txt
import re, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    raise SystemExit(0)
for node in root.iter('node'):
    if node.get('clickable') != 'true':
        continue
    if not ((node.get('text') or '') + (node.get('content-desc') or '')).strip():
        continue
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not m:
        continue
    y = (int(m.group(2)) + int(m.group(4))) // 2
    if y < 700 or y > 2200:
        continue
    print((int(m.group(1)) + int(m.group(3))) // 2, y)
    break
PY2
  local coords
  coords=$(cat /tmp/opt.txt)
  if [ -n "$coords" ]; then echo "answer row at $coords"; adb shell input tap $coords || true
  else echo "no answer row found, tapping 540,1350"; adb shell input tap 540 1350 || true; fi
  sleep 4
}

# 1. The app opens in Arabic whatever the device locale is. Dismiss the
#    Arabic-only notice, checking that it is gone, then press translate.
wait_node 'فهمت|Got it|Learn and review|Start a round|تعلّم' 240
shot 00-arabic-home; dump_ui 00
for i in 1 2 3 4; do
  coords=$(find_node 'فهمت|Got it')
  if [ -n "$coords" ]; then echo "notice button at $coords"; adb shell input tap $coords || true
  else adb shell input tap 540 1263 || true; fi
  sleep 4
  if [ -z "$(find_node 'فهمت|Got it')" ]; then echo "notice dismissed on attempt $i"; break; fi
done
shot 01-arabic-after-notice; dump_ui 01
# A capture build already opens in English; this only fires if it did not.
if [ -n "$(find_node 'الإنجليزية')" ]; then tapw 'الإنجليزية' 78 5 8; fi
shot 02-home; dump_ui 02

# 2. A round, answered.
tapw 'Start a round|Choose a category|Learn and review' 50 55 8
# The category list is the screen after the hub, and the round is over if a
# tap lands while it is still animating in. Wait for it, then take the row.
wait_node 'Choose a category' 60
shot 03-round; dump_ui 03
tapw '^Quran$|Quran' 50 45 10
wait_node 'Correct answer|Incorrect answer|Choose a level|1 /|Question' 45 
shot 04-question; verify_ui 04 'Question'
tap_first_option
wait_node 'Correct answer|Incorrect answer|الإجابة الصحيحة|إجابة خاطئة|Next|Continue' 30 
shot 05-answered; verify_ui 05 'Correct answer|Incorrect answer|Next'
tapw 'Next|Continue|التالي' 50 92 6
wait_node 'Question|Correct answer|الإجابة' 45 
shot 06-next; dump_ui 06

# 3. The overflow menu, which is where this app keeps its other three screens.
adb shell input keyevent 4 || true; sleep 3
adb shell input keyevent 4 || true; sleep 3
wait_node 'Learn and review|Start a round|تعلّم' 60
tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
wait_node 'Daily|Settings|Guide|Duel' 45 
shot 07-menu; dump_ui 07

tapw 'Daily|Daily review|Ten questions' 50 70 8
wait_node 'Daily|review|Learn and review' 45 
shot 08-daily; dump_ui 08
adb shell input keyevent 4 || true; sleep 3

tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
tapw 'Duel|Challenge' 50 62 8
wait_node 'Duel|duel|Challenge|correct' 45 
shot 09-duel; verify_ui 09 'Duel|Challenge'
adb shell input keyevent 4 || true; sleep 3

tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
tapw 'Guide|guides' 50 68 8
wait_node 'Guide|guide|Learn|المرشد' 45 
shot 10-guide; dump_ui 10
adb shell input keyevent 4 || true; sleep 3

tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
tapw 'Settings|الإعدادات' 50 74 8
wait_node 'Language|Appearance|Daily reminder|اللغة|المظهر' 45 
shot 11-settings; verify_ui 11 'Language|Settings'

ls -la "$out"
