#!/usr/bin/env bash
# Deliberately sends five short Home presses. Only runs from the app grid.
set -euo pipefail
: "${ANDROID_SERIAL:?Set ANDROID_SERIAL to the target ADB serial}"
adb -s "$ANDROID_SERIAL" shell -T sh -s <<'ANDROID'
set -eu
test "$(getprop ro.product.model)" = AFTMM
test "$(getprop ro.build.version.incremental)" = 0011644900484
grid() {
  dumpsys window windows | grep -m1 mCurrentFocus | grep -Eo 'tv\.dumbtv\.(quickhome|home)/tv\.dumbtv\.(quickhome|home)\.Home[ }]'
}
original=$(grid) || { echo 'Start on the dumbtv grid' >&2; exit 1; }
for i in 1 2 3 4 5; do
  test "$(grid)" = "$original" || { echo 'Grid no longer active' >&2; exit 1; }
  echo "Press $i $(date +%T)"
  input keyevent 3
  sleep 2.6
  logcat -b events -d -v time -s am_focused_activity:I am_activity_launch_time:I |
    grep -E 'com.amazon.tv.launcher/\.ui.HomeActivity_vNext,|tv\.dumbtv\.(quickhome|home)/\.Home,' | tail -4
done
test "$(grid)" = "$original"
ANDROID
