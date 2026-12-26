#!/usr/bin/env bash
# Package libapp.so + resources into a signed debug APK for Bastion (arm64-v8a).
# Requires: Android SDK build-tools 35 + platform 35, a JDK, and zip.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB="${1:-${HERE}/libapp.so}"
OUT="${2:-${HERE}/bastion.apk}"

find_sdk() {
  for cand in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" /tmp/android-tools /usr/local/lib/android/sdk "$HOME/Android/Sdk"; do
    if [ -n "$cand" ] && [ -d "$cand" ]; then
      echo "$cand"
      return 0
    fi
  done
  return 1
}
SDK="$(find_sdk || true)"
if [ -z "$SDK" ]; then
  echo "Android SDK not found (set ANDROID_HOME)" >&2
  exit 1
fi

BT="${ANDROID_BUILD_TOOLS:-}"
if [ -z "$BT" ]; then
  for d in "$SDK"/build-tools/*; do
    [ -d "$d" ] && BT="$d"
  done
  if [ -z "$BT" ]; then
    for d in /tmp/android-tools/bt35/*; do
      [ -d "$d" ] && BT="$d"
    done
  fi
fi
if [ -z "$BT" ] || [ ! -x "$BT/aapt2" ]; then
  echo "aapt2 not found (set ANDROID_BUILD_TOOLS to a build-tools directory)" >&2
  exit 1
fi
AAPT2="$BT/aapt2"
ZIPALIGN="$BT/zipalign"
APKSIGNER="$BT/apksigner"

PLATFORM_JAR="${ANDROID_PLATFORM_JAR:-}"
if [ -z "$PLATFORM_JAR" ]; then
  for j in "$SDK"/platforms/android-*/android.jar /tmp/android-tools/platform/android-*/android.jar; do
    [ -f "$j" ] && PLATFORM_JAR="$j"
  done
fi
if [ -z "$PLATFORM_JAR" ] || [ ! -f "$PLATFORM_JAR" ]; then
  echo "android.jar not found (set ANDROID_PLATFORM_JAR)" >&2
  exit 1
fi

JDK="${JAVA_HOME:-}"
if [ -z "$JDK" ]; then
  for d in /tmp/android-tools/jdk/*; do
    if [ -x "$d/bin/keytool" ]; then JDK="$d"; fi
  done
fi
if [ -n "$JDK" ]; then
  export JAVA_HOME="$JDK"
  export PATH="$JDK/bin:$PATH"
fi
command -v keytool >/dev/null 2>&1 || { echo "keytool not found (set JAVA_HOME)" >&2; exit 1; }

KEYSTORE="${ANDROID_DEBUG_KEYSTORE:-${HOME}/.android/debug.keystore}"
if [ ! -f "$KEYSTORE" ]; then
  mkdir -p "$(dirname "$KEYSTORE")"
  keytool -genkeypair -keystore "$KEYSTORE" -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [ ! -f "$LIB" ]; then
  echo "building libapp.so for android-arm64 ..." >&2
  ( cd "$HERE" && blood build bastion_android.android_main --emit cdylib --target android-arm64 -o "$LIB" )
fi

mkdir -p "$WORK/stage/lib/arm64-v8a"
cp "$LIB" "$WORK/stage/lib/arm64-v8a/libapp.so"

"$AAPT2" compile --dir "$HERE/res" -o "$WORK/res.zip"

AAPT_ASSETS=()
if [ -d "$HERE/assets" ]; then
  AAPT_ASSETS=(-A "$HERE/assets")
fi

"$AAPT2" link \
  -o "$WORK/unsigned.apk" \
  -I "$PLATFORM_JAR" \
  --manifest "$HERE/AndroidManifest.xml" \
  -R "$WORK/res.zip" \
  --auto-add-overlay \
  "${AAPT_ASSETS[@]}" \
  --min-sdk-version 28 \
  --target-sdk-version 35 \
  --version-code 1 \
  --version-name 0.3.0

( cd "$WORK/stage" && zip -q -0 -r "$WORK/unsigned.apk" lib )

"$ZIPALIGN" -f 4 "$WORK/unsigned.apk" "$WORK/aligned.apk"

"$APKSIGNER" sign \
  --ks "$KEYSTORE" \
  --ks-key-alias androiddebugkey \
  --ks-pass pass:android \
  --key-pass pass:android \
  --out "$OUT" \
  "$WORK/aligned.apk"

"$APKSIGNER" verify --print-certs "$OUT" >/dev/null
echo "built $OUT"
