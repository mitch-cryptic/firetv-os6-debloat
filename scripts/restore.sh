#!/usr/bin/env bash
# Re-enable every package listed in packages.txt and reset the OTA appop.
#
# Usage:
#   bash scripts/restore.sh
#
# Only touches packages from packages.txt. Anything you disabled yourself is
# left alone.

set -uo pipefail

ADB="${ADB:-adb}"
if [ -n "${ADB_SERIAL:-}" ]; then
  ADB="$ADB -s $ADB_SERIAL"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIST="$SCRIPT_DIR/../packages.txt"

[ -f "$LIST" ] || { echo "missing package list: $LIST" >&2; exit 1; }

if [ "$($ADB get-state 2>/dev/null | tr -d '\r')" != "device" ]; then
  echo "No device. Run: adb connect <TV_IP>:5555" >&2
  exit 1
fi

installed="$($ADB shell pm list packages 2>/dev/null | sed 's/^package://' | tr -d '\r')"

ok=0; skipped=0

while IFS= read -r line || [ -n "$line" ]; do
  pkg="${line%%#*}"
  pkg="$(printf '%s' "$pkg" | tr -d '[:space:]')"
  [ -z "$pkg" ] && continue

  if ! printf '%s\n' "$installed" | grep -qx "$pkg"; then
    printf '  %-38s not installed\n' "$pkg"
    skipped=$((skipped + 1)); continue
  fi

  out="$($ADB shell pm enable --user 0 "$pkg" 2>&1 | tr -d '\r')"
  case "$out" in
    *"new state: enabled"*) printf '  %-38s enabled\n' "$pkg"; ok=$((ok + 1)) ;;
    *) printf '  %-38s %s\n' "$pkg" "$out"; skipped=$((skipped + 1)) ;;
  esac
done < "$LIST"

# Undo the OTA background-run block
for p in com.amazon.device.software.ota com.amazon.device.software.ota.override; do
  $ADB shell cmd appops set "$p" RUN_IN_BACKGROUND allow >/dev/null 2>&1
done
echo "  OTA background-run appop reset"

echo
echo "summary: $ok re-enabled, $skipped skipped"
echo "check with: adb shell pm list packages -d"
