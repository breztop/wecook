#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' wecook/project.godot)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
# The Android build also syncs NetLink, WebRTC and imports shared assets.
bash scripts/export_android.sh
dll=libwebrtc_native.windows.template_debug.x86_64.dll
test -s "wecook/addons/webrtc_native/lib/$dll" || { echo "Missing Windows WebRTC library: $dll" >&2; exit 1; }
stage=$(mktemp -d "$PWD/build/windows.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
mkdir "$stage/WeCook"
python3 scripts/export_resources.py --mode debug --export "Windows Desktop" "$stage/WeCook/WeCook.exe"
archive="wecook-$version-windows-x64.zip"
(
    cd "$stage"
    test -s WeCook/WeCook.exe && test -s WeCook/WeCook.pck || exit 1
    test -s "WeCook/$dll" || { echo "Windows export missing $dll" >&2; exit 1; }
    zip -qr "$archive" WeCook
    unzip -tq "$archive"
    sha256sum "$archive" > "$archive.sha256"
)
mv "$stage/$archive" "$stage/$archive.sha256" dist/
(cd dist && sha256sum -c "$archive.sha256")
