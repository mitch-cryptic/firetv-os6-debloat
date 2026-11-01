#!/usr/bin/env bash
# Apply the permissions Launcher Manager Mini v2 needs, then confirm state.
#
# Usage:
#   bash scripts/setup-launcher-manager.sh            # grants on an installed app
#   bash scripts/setup-launcher-manager.sh --install  # also install apks/lm-mini-v2.apk
#
# After this, finish configuration on the TV (D-pad, not touch):
#   1. Custom launcher            -> Projectivy Launcher
#   2. Enable/Disable Custom Launcher -> OK (status must read "Active")
#   3. OTHER OPTIONS -> Launch on Boot -> ON
#   4. TOKEN -> Generate Token (if it says NO_TOKEN)

set -uo pipefail

ADB="${ADB:-adb}"
if [ -n "${ADB_SERIAL:-}" ]; then
  ADB="$ADB -s $ADB_SERIAL"
fi

PKG="com.wolf.minilm"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APK="$SCRIPT_DIR/../apks/lm-mini-v2.apk"

if [ "$($ADB get-state 2>/dev/null | tr -d '\r')" != "device" ]; then
  echo "No device. Run: adb connect <TV_IP>:5555" >&2
  exit 1
fi

if [ "${1:-}" = "--install" ]; then
  [ -f "$APK" ] || { echo "missing APK: $APK" >&2; exit 1; }
  echo "installing $APK"
  $ADB install -r "$APK" || exit 1
fi

if ! $ADB shell pm list packages 2>/dev/null | tr -d '\r' | grep -qx "package:$PKG"; then
  echo "Launcher Manager Mini ($PKG) is not installed. Re-run with --install." >&2
  exit 1
fi

echo "granting permissions"
$ADB shell pm grant "$PKG" android.permission.READ_LOGS >/dev/null 2>&1
$ADB shell appops set "$PKG" SYSTEM_ALERT_WINDOW allow >/dev/null 2>&1
$ADB shell appops set "$PKG" GET_USAGE_STATS allow >/dev/null 2>&1
$ADB shell pm grant "$PKG" android.permission.PACKAGE_USAGE_STATS >/dev/null 2>&1
$ADB shell dumpsys deviceidle whitelist "+$PKG" >/dev/null 2>&1

echo "verifying"
echo "  READ_LOGS:          $($ADB shell dumpsys package $PKG | grep -m1 'android.permission.READ_LOGS: granted' | tr -d '\r' | sed 's/^ *//')"
echo "  SYSTEM_ALERT_WINDOW:$($ADB shell appops get $PKG SYSTEM_ALERT_WINDOW | tr -d '\r' | sed 's/^ *//')"
echo "  GET_USAGE_STATS:    $($ADB shell appops get $PKG GET_USAGE_STATS | tr -d '\r' | sed 's/^ *//')"
echo "  deviceidle:         $($ADB shell dumpsys deviceidle whitelist | grep -c "$PKG" | tr -d '\r') entry(s)"

echo
echo "opening Launcher Manager settings"
$ADB shell am start -n "$PKG/$PKG.ui.SettingsActivity" >/dev/null 2>&1

echo
echo "Now on the TV, with the remote (touch taps will NOT activate these cards):"
echo "  1. Custom launcher                -> Projectivy Launcher"
echo "  2. Enable/Disable Custom Launcher -> OK, status becomes Active"
echo "  3. OTHER OPTIONS -> Launch on Boot -> ON"
echo "  4. TOKEN -> Generate Token (if NO_TOKEN)"
echo
echo "Then run: bash scripts/verify.sh"
