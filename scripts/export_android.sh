#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' wecook/project.godot)
test -n "$version"
code=$(sed -n 's/^version\/code=//p' wecook/export_presets.cfg)
grep -Fxq "version/name=\"$version\"" wecook/export_presets.cfg
sdk=${ANDROID_HOME:-$HOME/Android/Sdk}
tools=$(find "$sdk/build-tools" -name apksigner -type f | sort -V | tail -1)
python3 scripts/sync_netlink.py
addon=${WEBRTC_NATIVE:-../netlink/addons/webrtc_native}
if [[ -d "$addon" ]]; then
    mkdir -p wecook/addons/webrtc_native
    rsync -ac "$addon/" wecook/addons/webrtc_native/
fi
test -f wecook/addons/webrtc_native/lib/libwebrtc_native.android.template_debug.arm64.so
mkdir -p dist build
apk="wecook-$version.apk"
godot --headless --path wecook --import
python3 scripts/export_resources.py --mode debug --export Android "$PWD/build/$apk"
"$tools" verify --verbose "build/$apk"
"${tools%/*}/aapt" dump badging "build/$apk" > build/android-badging.txt
grep -F "package: name='com.breeze.wecook' versionCode='$code' versionName='$version'" build/android-badging.txt
grep -F android.permission.INTERNET build/android-badging.txt
unzip -Z1 "build/$apk" > build/android-files.txt
grep -E '^lib/arm64-v8a/.*webrtc.*so$' build/android-files.txt
cp "build/$apk" dist/
cd dist
sha256sum "$apk" > "$apk.sha256"
sha256sum -c "$apk.sha256"
