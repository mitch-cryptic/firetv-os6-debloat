#!/usr/bin/env bash
# Offline build from pinned git objects. No APK or script in the parent project is used.
set -euo pipefail
umask 077
here=$(cd "$(dirname "$0")" && pwd)
src=${1:?Supply the path to a dumbtv clone}
out=${2:?Supply a private directory outside version control for the key and APK}
mkdir -p "$out"
out=$(cd "$out" && pwd)
if git -C "$out" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo 'Use a private output directory outside any Git checkout.' >&2
  exit 1
fi
pin=c958e1b78bdc64441fd2d5e14a5954e1b909818d
bt="${ANDROID_HOME:?Set ANDROID_HOME}/build-tools/${TOOLS_VERSION:-36.1.0}"
jar="$ANDROID_HOME/platforms/android-36/android.jar"
export PATH="${JAVA_HOME:?Set JAVA_HOME}/bin:$PATH"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git -C "$src" archive "$pin" launcher | tar -x -C "$tmp"
cd "$tmp"
git apply "$here/launcher.patch"
cd launcher
# Give this build a separate identity so the upstream APK and data survive.
python3 - <<'PY'
from pathlib import Path
for p in [Path('AndroidManifest.xml'), *Path('src').rglob('*.java')]:
    p.write_text(p.read_text().replace('tv.dumbtv.home','tv.dumbtv.quickhome'))
PY
mkdir gen classes
"$bt/aapt2" compile --dir res -o res.zip
"$bt/aapt2" link -I "$jar" --manifest AndroidManifest.xml res.zip --min-sdk-version 25 \
  --target-sdk-version 28 --version-code 4 --version-name 1.13-q4 --java gen -o base.apk
find src gen -name '*.java' > sources.txt
javac --release 8 -encoding UTF-8 -classpath "$jar" -d classes @sources.txt
find classes -name '*.class' > classes.txt
"$bt/d8" --release --min-api 25 --lib "$jar" --output . @classes.txt
zip -q -X base.apk classes.dex
"$bt/zipalign" -f -p 4 base.apk aligned.apk
if [[ ! -f "$out/local.p12" && ! -f "$out/local.pass" ]]; then
  openssl rand -hex 32 > "$out/local.pass"
  keytool -genkeypair -keystore "$out/local.p12" -alias quickhome -keyalg RSA -keysize 3072 \
    -validity 10000 -storepass:file "$out/local.pass" -dname 'CN=Local Quick Home'
fi
apk="$out/quick-home.apk"
"$bt/apksigner" sign --ks "$out/local.p12" --ks-pass "file:$out/local.pass" --out "$apk" aligned.apk
"$bt/apksigner" verify --min-sdk-version 25 --verbose --print-certs "$apk"
"$bt/aapt2" dump permissions "$apk"
"$bt/aapt" dump badging "$apk" | grep -E '^package:|^sdkVersion|^targetSdkVersion'
shasum -a 256 "$apk"
