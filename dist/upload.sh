#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-}" in
    "") bash scripts/export_both.sh ;;
    --build-only) exec bash scripts/export_both.sh ;;
    --skip-build) ;;
    *) echo "Usage: $0 [--skip-build or --build-only]" >&2; exit 2 ;;
esac

version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' wecook/project.godot)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
base=https://8.163.2.89/wecook
packages=("wecook-$version.apk" "wecook-$version-windows-x64.zip")
cd dist
files=()
digests=()
for package in "${packages[@]}"; do
    digest=$(sha256sum "$package" | cut -d' ' -f1)
    [[ $(cat "$package.sha256") == "$digest  $package" ]] || { echo "Checksum mismatch: $package" >&2; exit 1; }
    digests+=("$digest")
    files+=("$package" "$package.sha256")
done

stage=$(ssh zsc_gz 'cd ~/wecook-download && mktemp -d upload.XXXXXXXX')
[[ $stage =~ ^upload\.[a-zA-Z0-9]+$ ]]
scp ../scripts/download.html "${files[@]}" "zsc_gz:wecook-download/$stage/"
ssh zsc_gz "cd ~/wecook-download && python3 - $stage $version ${digests[*]}" < ../scripts/publish_download.py

printf 'Download: %s/\n' "$base"
printf '%s\n' "$base/${packages[0]}" "$base/${packages[1]}"
