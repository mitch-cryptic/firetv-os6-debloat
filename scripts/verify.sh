#!/usr/bin/env bash
# Verify the launcher redirect and report device state.
#
# Usage:
#   bash scripts/verify.sh
#
# Exits non-zero if the redirect does not land on Projectivy.

set -uo pipefail

ADB="${ADB:-adb}"
if [ -n "${ADB_SERIAL:-}" ]; then
  ADB="$ADB -s $ADB_SERIAL"
fi

PKG="com.wolf.minilm"
LAUNCHER="com.spocky.projengmenu/.ui.home.MainActivity"
fail=0

front() {
  $ADB shell dumpsys activity activities 2>/dev/null \
    | grep -m1 mResumedActivity \
    | sed 's/.*u0 //;s/ .*//' | tr -d '\r'
}

if [ "$($ADB get-state 2>/dev/null | tr -d '\r')" != "device" ]; then
  echo "No device. Run: adb connect <TV_IP>:5555" >&2
  exit 1
fi

echo "device:        $($ADB shell getprop ro.product.model | tr -d '\r') / $($ADB shell getprop ro.product.device | tr -d '\r')"
echo "fire os:       $($ADB shell getprop ro.build.version.name | tr -d '\r')"
echo "android/sdk:   $($ADB shell getprop ro.build.version.release | tr -d '\r') / $($ADB shell getprop ro.build.version.sdk | tr -d '\r')"
echo

echo "launcher manager installed: $($ADB shell pm list packages 2>/dev/null | grep -qx "package:$PKG" && echo yes || echo NO)"
echo "services:"
$ADB shell dumpsys activity services "$PKG" 2>/dev/null \
  | grep -oE "com\.wolf\.minilm/[^}]*" | sort -u | sed 's/^/  /' || echo "  none running"
echo

disabled=$($ADB shell pm list packages -d 2>/dev/null | wc -l | tr -d ' ')
echo "disabled packages: $disabled"
echo

echo "pressing HOME..."
$ADB shell input keyevent KEYCODE_HOME >/dev/null 2>&1
sleep 3
a=$(front)
echo "  t=3s: $a"
sleep 5
b=$(front)
echo "  t=8s: $b"
echo

case "$b" in
  com.spocky.projengmenu*) echo "PASS: Home lands on Projectivy";;
  *) echo "FAIL: Home is not landing on Projectivy (got: $b)"; fail=1;;
esac

if ! $ADB shell dumpsys activity services "$PKG" 2>/dev/null | grep -q LogcatService; then
  echo "WARN: LogcatService is not running — run scripts/setup-launcher-manager.sh"
  fail=1
fi

exit "$fail"
