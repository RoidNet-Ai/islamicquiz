#!/usr/bin/env bash
# Runs on the CI runner inside an Android emulator: installs the debug build,
# walks the app, and captures real screenshots from the device.
set -uo pipefail

pkg=com.roidnet.islamicquiz
out=build/emulator-shots
mkdir -p "$out"

shot() { local f="$out/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
tap() { adb shell input tap "$1" "$2" || true; sleep "${3:-2}"; }

# --- screen assertions -------------------------------------------------------
# The taps below are blind, so a modal can silently replace every screen and the
# artifact still looks like a set of screenshots. Every capture now asserts the
# screen it expects first, dismisses the purchase sheet if it is in front, and
# fails the run naming the step when the screen is not there.
fail=0
W=1080; H=2400
devsize() {
  local sz
  sz=$(adb shell wm size | sed 's/.*: //' | tr 'x' ' ')
  [ -n "${sz:-}" ] && read -r W H <<EOF3
$sz
EOF3
  echo "device ${W}x${H}"
}
paywall_up() { [ -n "$(find_node 'Restore purchases|A special offer|Full version|Purchases are not available|الإصدار الكامل|شراء')" ]; }
clear_paywall() {
  local i=0 c
  while [ "$i" -lt 2 ] && paywall_up; do
    c=$(find_node 'Close|إغلاق|Dismiss|^×$')
    if [ -n "$c" ]; then echo "paywall in front; tapping close at $c"; adb shell input tap $c || true
    else echo "paywall in front; tapping close at $((W*95/100)),$((H*6/100))"; adb shell input tap $((W*95/100)) $((H*6/100)) || true; fi
    sleep 4; i=$((i+1))
  done
  if paywall_up; then echo "FAIL: purchase sheet still in front after $i close taps"; fail=1; return 1; fi
  return 0
}
expect() {  # pattern label
  local pat="$1" label="$2"
  if [ -n "$(find_node "$pat")" ]; then echo "ok: $label"; return 0; fi
  clear_paywall || true
  if [ -n "$(find_node "$pat")" ]; then echo "ok after dismiss: $label"; return 0; fi
  echo "FAIL: $label -- expected '$pat', screen is something else"; fail=1; return 1
}
shot_checked() {  # name pattern
  if expect "$2" "$1"; then shot "$1"; dump_ui "$1"; else echo "not saving $1"; fi
}

dump_ui() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml "$out/ui-$1.xml" >/dev/null 2>&1 || true
  cp /tmp/ui.xml "$out/ui-$1.xml" 2>/dev/null || true
}

find_node() {
  local pattern="$1"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
  python3 - "$pattern" <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(4)
pat = re.compile(sys.argv[1])
clipped = False
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (text.strip() and pat.search(text) and m):
        continue
    x1, y1, x2, y2 = (int(m.group(1)), int(m.group(2)), int(m.group(3)), int(m.group(4)))
    # The dump's window ends at the navigation bar's top edge and an immersive
    # app paints underneath it, so a label down there comes back clipped to
    # nothing. That is not the same as absent: exit 3 says "it is there but the
    # viewport ate it", and the walk scrolls by the inset before refusing.
    if x2 - x1 < 2 or y2 - y1 < 2:
        clipped = True
        continue
    print((x1 + x2) // 2, (y1 + y2) // 2)
    sys.exit(0)
sys.exit(3 if clipped else 4)
PY
}

inset_px() {  # the navigation bar's height in px, from this device's own density
  local dpi
  dpi=$(adb shell wm density 2>/dev/null | sed -n 's/.*: *//p' | tr -dc '0-9')
  [ -z "$dpi" ] && dpi=288
  echo $(( 48 * dpi / 160 ))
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
  local pat="$1" fx="$2" fy="$3" wait="${4:-3}" i=0 coords W H rc=0
  while [ "$i" -lt 3 ]; do
    coords=$(find_node "$pat"); rc=$?
    if [ "$rc" -eq 0 ] || [ "$rc" -eq 3 ]; then break; fi
    sleep 3; i=$((i+1))
  done
  read W H <<EOF2
$(adb shell wm size | sed 's/.*: //' | tr 'x' ' ')
EOF2
  if [ "$rc" -eq 3 ]; then
    ins=$(inset_px)
    echo "tapw '$pat': the label is in the dump but the viewport clipped it to nothing - scrolling $ins px (48 dp at this density) and reading again"
    adb shell input swipe $((W/2)) $((H*3/5)) $((W/2)) $((H*3/5 - ins)) 400 || true
    sleep 2
    coords=$(find_node "$pat"); rc=$?
  fi
  if [ -n "$coords" ]; then echo "tapw '$pat' at $coords"; adb shell input tap $coords || true
  else
    echo "tapw '$pat': no node matched - the screen is not the one this step expects"
    adb exec-out uiautomator dump /dev/tty 2>/dev/null | head -c 2000 || true
    for i in 1 2; do adb exec-out screencap -p > "/tmp/missed_${pat// /_}.png" 2>/dev/null; [ -s "/tmp/missed_${pat// /_}.png" ] && break; sleep 2; done
    [ -s "/tmp/missed_${pat// /_}.png" ] || { echo "::error::screencap wrote nothing for _}.png after two attempts"; exit 1; }
    echo "dumped the screen to /tmp/missed_${pat// /_}.png; stopping rather than tapping a guessed point"
    exit 1
  fi
  sleep "$wait"
  if paywall_up; then
    clear_paywall || true
    echo "re-tapping '$pat' after dismissing the purchase sheet"
    if [ -n "$coords" ]; then adb shell input tap $coords || true
    else echo "tapw '$pat': the node was on screen before the sheet and is not after it"; exit 1; fi
    sleep "$wait"
  fi
}

tap_text() {
  local pattern="$1" fx="$2" fy="$3" wait="${4:-3}" coords
  coords=$(find_node "$pattern")
  if [ -n "$coords" ]; then echo "tap '$pattern' at $coords"; adb shell input tap $coords || true
  else
    echo "tapbox '$pattern': no node matched - the screen is not the one this step expects"
    for i in 1 2; do adb exec-out screencap -p > "/tmp/missed_${pattern// /_}.png" 2>/dev/null; [ -s "/tmp/missed_${pattern// /_}.png" ] && break; sleep 2; done
    [ -s "/tmp/missed_${pattern// /_}.png" ] || { echo "::error::screencap wrote nothing for _}.png after two attempts"; exit 1; }
    echo "dumped the screen to /tmp/missed_${pattern// /_}.png; stopping rather than tapping a guessed point"
    exit 1
  fi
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
devsize
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb shell settings put global anr_show_background 0 || true

echo "installing"
adb install -r build/app/outputs/flutter-apk/app-debug.apk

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
shot_checked 00-arabic-home 'فهمت|Got it|Learn and review|Start a round|تعلّم'
for i in 1 2 3 4; do
  coords=$(find_node 'فهمت|Got it')
  if [ -n "$coords" ]; then echo "notice button at $coords"; adb shell input tap $coords || true
  else adb shell input tap 540 1263 || true; fi
  sleep 4
  if [ -z "$(find_node 'فهمت|Got it')" ]; then echo "notice dismissed on attempt $i"; break; fi
done
shot_checked 01-arabic-after-notice 'Learn and review|تعلّم وتذكّر|Start a round|ابدأ'
# A capture build already opens in English; this only fires if it did not.
if [ -n "$(find_node 'الإنجليزية')" ]; then tapw 'الإنجليزية' 78 5 8; fi
shot_checked 02-home 'Learn and review|Start a round|تعلّم'

# 2. A round, answered.
tapw 'Start a round|Choose a category|Learn and review' 50 55 8
# The category list is the screen after the hub, and the round is over if a
# tap lands while it is still animating in. Wait for it, then take the row.
wait_node 'Choose a category' 60
shot_checked 03-round 'Choose a category|اختر فئة|Quran|القرآن'
tapw '^Quran$|Quran' 50 45 10
wait_node 'Correct answer|Incorrect answer|Choose a level|1 /|Question' 45 || true
shot_checked 04-question 'Question|سؤال|1 /|1/'
tap_first_option
wait_node 'Correct answer|Incorrect answer|الإجابة الصحيحة|إجابة خاطئة|Next|Continue' 30 || true
shot_checked 05-answered 'Correct answer|Incorrect answer|الإجابة'
tapw 'Next|Continue|التالي' 50 92 6
wait_node 'Question|Correct answer|الإجابة' 45 || true
shot_checked 06-next 'Question|Correct answer|سؤال'

# 3. The overflow menu, which is where this app keeps its other three screens.
adb shell input keyevent 4 || true; sleep 3
adb shell input keyevent 4 || true; sleep 3
wait_node 'Learn and review|Start a round|تعلّم' 60 || true
tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
wait_node 'Daily|Settings|Guide|Duel' 45 || true
shot_checked 07-menu 'Daily|Settings|Guide|Duel|يومي|الإعدادات'

tapw 'Daily|Daily review|Ten questions' 50 70 8
wait_node 'Daily|review|Learn and review' 45 || true
shot_checked 08-daily 'Daily|review|Learn and review|مراجعة'
adb shell input keyevent 4 || true; sleep 3

tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
tapw 'Duel|Challenge' 50 62 8
wait_node 'Duel|duel|Challenge|correct' 45 || true
shot_checked 09-duel 'Duel|Challenge|مبارزة'
adb shell input keyevent 4 || true; sleep 3

tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
tapw 'Guide|guides' 50 68 8
wait_node 'Guide|guide|Learn|المرشد' 45 || true
shot_checked 10-guide 'Guide|guide|Learn|المرشد'
adb shell input keyevent 4 || true; sleep 3

tapw 'More options|Show menu|المزيد|خيارات' 92 5 6
tapw 'Settings|الإعدادات' 50 74 8
wait_node 'Language|Appearance|Daily reminder|اللغة|المظهر' 45 || true
shot_checked 11-settings 'Language|Appearance|Daily reminder|اللغة'

ls -la "$out"
if [ "$fail" -ne 0 ]; then echo "capture run failed: a step landed on the wrong screen"; exit 1; fi
echo "capture run ok"
