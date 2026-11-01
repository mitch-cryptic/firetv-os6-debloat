#!/usr/bin/env bash
# Disable the packages listed in packages.txt on a Fire TV over ADB.
#
# Usage:
#   bash scripts/debloat.sh --dry-run    # show what would happen
#   bash scripts/debloat.sh              # apply
#
# Env:
#   ADB=adb                 path to adb
#   ADB_SERIAL=...          target a specific device
#
# Protected packages are reported and skipped. Re-run scripts/restore.sh to undo.

set -uo pipefail

ADB="${ADB:-adb}"
if [ -n "${ADB_SERIAL:-}" ]; then
  ADB="$ADB -s $ADB_SERIAL"
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIST="$SCRIPT_DIR/../packages.txt"

DRY_RUN=0
for arg in "$@"; do
  case "$arg" in
    -n|--dry-run) DRY_RUN=1 ;;
    -h|--help) sed -n '2,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $arg (try --help)" >&2; exit 1 ;;
  esac
done

[ -f "$LIST" ] || { echo "missing package list: $LIST" >&2; exit 1; }

if [ "$($ADB get-state 2>/dev/null | tr -d '\r')" != "device" ]; then
  echo "No device. Run: adb connect <TV_IP>:5555" >&2
  exit 1
fi

installed="$($ADB shell pm list packages 2>/dev/null | sed 's/^package://' | tr -d '\r')"
disabled="$($ADB shell pm list packages -d 2>/dev/null | sed 's/^package://' | tr -d '\r')"

ok=0; already=0; protected=0; missing=0; failed=0

while IFS= read -r line || [ -n "$line" ]; do
  pkg="${line%%#*}"
  pkg="$(printf '%s' "$pkg" | tr -d '[:space:]')"
  [ -z "$pkg" ] && continue

  if ! printf '%s\n' "$installed" | grep -qx "$pkg"; then
    printf '  %-38s not installed, skipping\n' "$pkg"
    missing=$((missing + 1)); continue
  fi

  if printf '%s\n' "$disabled" | grep -qx "$pkg"; then
    printf '  %-38s already disabled\n' "$pkg"
    already=$((already + 1)); continue
  fi

  if [ "$DRY_RUN" = "1" ]; then
    printf '  %-38s would disable\n' "$pkg"
    ok=$((ok + 1)); continue
  fi

  out="$($ADB shell pm disable-user --user 0 "$pkg" 2>&1 | tr -d '\r')"
  case "$out" in
    *"new state: disabled"*)
      printf '  %-38s disabled\n' "$pkg"; ok=$((ok + 1)) ;;
    *"protected package"*)
      printf '  %-38s PROTECTED (cannot disable)\n' "$pkg"; protected=$((protected + 1)) ;;
    *"Unknown package"*)
      printf '  %-38s unknown package\n' "$pkg"; missing=$((missing + 1)) ;;
    *)
      printf '  %-38s FAILED: %s\n' "$pkg" "$out"; failed=$((failed + 1)) ;;
  esac
done < "$LIST"

if [ "$DRY_RUN" = "0" ]; then
  # Best-effort: starve the (protected) OTA packages of background execution.
  # This is NOT a guarantee — force-stop on them is blocked too.
  for p in com.amazon.device.software.ota com.amazon.device.software.ota.override; do
    $ADB shell cmd appops set "$p" RUN_IN_BACKGROUND ignore >/dev/null 2>&1
  done
  echo
  echo "OTA packages: background execution set to ignore (best effort, not a block)."
fi

echo
echo "summary: $ok disabled, $already already off, $protected protected, $missing missing, $failed failed"
[ "$DRY_RUN" = "1" ] && echo "(dry run — nothing changed)"
echo "undo any time with: bash scripts/restore.sh"
