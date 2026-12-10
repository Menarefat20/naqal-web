#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/app/src/main"
BUILD="$ROOT/build"
SDK="/usr/lib/android-sdk"
PLATFORM="$SDK/platforms/android-23"
BUILD_TOOLS="$SDK/build-tools/29.0.3"

rm -rf "$BUILD"
mkdir -p "$BUILD/gen" "$BUILD/classes" "$BUILD/dex"

"$BUILD_TOOLS/aapt" package -f \
  -M "$APP/AndroidManifest.xml" \
  -S "$APP/res" \
  -I "$PLATFORM/android.jar" \
  -F "$BUILD/unsigned.apk"

CP="$PLATFORM/android.jar"
find "$APP/java" -name '*.java' -print0 |
  xargs -0 javac -source 8 -target 8 -cp "$CP" -d "$BUILD/classes"

"$SDK/build-tools/debian/dx" --dex --output="$BUILD/dex/classes.dex" "$BUILD/classes"
"$BUILD_TOOLS/aapt" add "$BUILD/unsigned.apk" "$BUILD/dex/classes.dex"

KEYSTORE="$BUILD/wa9lni.keystore"
keytool -genkeypair -noprompt \
  -keystore "$KEYSTORE" \
  -alias wa9lni \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -storepass wa9lni123 -keypass wa9lni123 \
  -dname "CN=Menarefat20, OU=Mobile, O=Wa9lni, C=EG"

"$BUILD_TOOLS/zipalign" -f -p 4 "$BUILD/unsigned.apk" "$BUILD/aligned.apk"
apksigner sign --ks "$KEYSTORE" --ks-key-alias wa9lni \
  --ks-pass pass:wa9lni123 --key-pass pass:wa9lni123 \
  --out "$ROOT/app-release.apk" "$BUILD/aligned.apk"

apksigner verify --verbose "$ROOT/app-release.apk"
